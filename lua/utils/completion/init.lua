-- /qompassai/Diver/lua/utils/completion/init.lua
-- Qompass AI Diver Completion Engine Shell (Phase 1)
--
-- A pure-Lua, in-process completion engine: LSP source only, with
-- client-side caching and local refiltering under the revised rule
-- (cache.lua). It ships DARK: nothing here runs unless
-- vim.g.diver_completion_engine is set (config/core/lsp.lua consults
-- the same flag before handing a buffer over). The ruled baseline --
-- vim.lsp.completion with native fallback -- remains the fallback
-- chain: a fetch that fails with an empty cache falls back to
-- vim.lsp.completion.get(), and with the flag off the engine changes
-- no option, no autocmd and no behaviour. Buffer words, paths and
-- snippets as sources, and frecency ranking, are later phases.
--
-- Mid-session kill switch: clearing the flag stops new attaches and
-- makes completefunc refuse (-3); buffers already attached keep the
-- engine's wiring until their next LspAttach restores the baseline.
---@module 'utils.completion'

local cache = require('utils.completion.cache')
local context = require('utils.completion.context')
local lsp_source = require('utils.completion.sources.lsp')
local matcher = require('utils.completion.matcher')

local M = {}

---@class DiverCompletionBufferState
---@field clients table<integer, boolean>
---@field inflight table<integer, boolean>
---@field last table<integer, { query: string, ranked: table[] }>
---@field serve_ctx DiverCompletionContext|nil context of the latest serve
---@field stats { fetches: integer, refilters: integer }

---@type table<integer, DiverCompletionBufferState>
local buffers = {}

--- The context captured by completefunc's findstart phase.
---@type DiverCompletionContext|nil
local pending_ctx = nil

-- Forward declarations: serve/start_fetch/finish_fetch are mutually
-- recursive (serve starts fetches, fetch completion re-serves), so
-- the locals are declared here and assigned below, in this order.
local finish_fetch
local serve
local start_fetch

---@param bufnr integer
---@return DiverCompletionBufferState
local function buffer_state(bufnr)
    local state = buffers[bufnr]
    if state == nil then
        state = {
            clients = {},
            inflight = {},
            last = {},
            serve_ctx = nil,
            stats = { fetches = 0, refilters = 0 },
        }
        buffers[bufnr] = state
    end
    return state
end

---@param bufnr integer
---@param ctx DiverCompletionContext
---@return boolean true when the buffer still shows `ctx`'s context
local function ctx_still_valid(bufnr, ctx)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return false
    end
    local now = context.snapshot(bufnr, nil)
    return now.line_nr == ctx.line_nr and now.word_start == ctx.word_start and now.line_prefix == ctx.line_prefix
end

---@return number milliseconds (vim.uv.hrtime based)
local function now_ms()
    return vim.uv.hrtime() / 1e6
end

--- Is the engine switched on? Read live from vim.g so the flag is a
--- kill switch, not a load-time decision.
---@return boolean
function M.enabled()
    local value = vim.g.diver_completion_engine
    return value == true or value == 1
end

--- Serve `ctx` from the cache where the revised rule allows it.
--- Returns the complete-items to show (possibly from a subset of
--- clients), and whether any client still needs a fetch. A fetch
--- started here re-serves through finish_fetch when it settles.
---@param ctx DiverCompletionContext
---@return table[]|nil items nil when nothing could be served yet
---@return boolean pending true when at least one fetch is in flight
serve = function(ctx)
    local state = buffer_state(ctx.bufnr)
    state.serve_ctx = ctx
    local merged = {}
    local pending = false
    local served_any = false
    local client_ids = {}
    for client_id in pairs(state.clients) do
        client_ids[#client_ids + 1] = client_id
    end
    table.sort(client_ids)
    for _, client_id in ipairs(client_ids) do
        local entry = cache.get(ctx.bufnr, client_id)
        local action = cache.decide(entry, ctx, now_ms())
        if action == 'refilter' and entry ~= nil then
            served_any = true
            local last = state.last[client_id]
            local ranked
            if
                last ~= nil
                and last.query ~= ''
                and #ctx.query > #last.query
                and ctx.query:sub(1, #last.query) == last.query
            then
                ranked = matcher.refilter(last.ranked, ctx.query)
            else
                ranked = matcher.filter(entry.entries, ctx.query)
            end
            state.last[client_id] = { query = ctx.query, ranked = ranked }
            cache.served(entry, ctx.query)
            for _, e in ipairs(ranked) do
                merged[#merged + 1] = lsp_source.to_complete(e)
            end
        else
            pending = true
            if not state.inflight[client_id] then
                start_fetch(ctx, client_id)
            end
        end
    end
    if served_any and not pending then
        state.stats.refilters = state.stats.refilters + 1
    end
    if not served_any then
        return nil, pending
    end
    return merged, pending
end

--- Start the fetch for one client at `ctx`. The response is cached
--- under the FETCH context (the entry describes the document state
--- it was fetched against); the re-serve afterwards works from a
--- fresh snapshot, so a response that lands late can only ever fill
--- its own context's cache slot.
---@param ctx DiverCompletionContext
---@param client_id integer
start_fetch = function(ctx, client_id)
    local state = buffer_state(ctx.bufnr)
    local client = vim.lsp.get_client_by_id(client_id)
    if client == nil then
        return
    end
    state.inflight[client_id] = true
    state.stats.fetches = state.stats.fetches + 1
    lsp_source.fetch_client(client, ctx.bufnr, ctx, function(entries, err, incomplete, meta)
        local st = buffers[ctx.bufnr]
        if st == nil then
            return
        end
        st.inflight[client_id] = nil
        if entries ~= nil and ctx_still_valid(ctx.bufnr, ctx) then
            cache.put(ctx.bufnr, {
                all_commit = meta ~= nil and meta.all_commit or nil,
                client_id = client_id,
                entries = entries,
                fetched_ms = now_ms(),
                incomplete = incomplete == true,
                item_defaults_commit = meta ~= nil and meta.item_defaults_commit or nil,
                line_nr = ctx.line_nr,
                line_prefix = ctx.line_prefix,
                query = ctx.query,
                tick = ctx.tick,
                word_start = ctx.word_start,
            })
            st.last[client_id] = nil
        end
        finish_fetch(ctx.bufnr, err)
    end)
end

--- After a fetch settles: re-serve at the current context and show
--- the result, or fall back to the baseline when the fetch failed
--- with nothing served (the ruled fallback chain).
---@param bufnr integer
---@param err string|nil error of the fetch that just settled
finish_fetch = function(bufnr, err)
    if vim.api.nvim_get_current_buf() ~= bufnr or vim.fn.mode() ~= 'i' then
        return
    end
    local ctx = context.snapshot(bufnr, nil)
    local items = serve(ctx)
    if items ~= nil and #items > 0 then
        vim.fn.complete(ctx.word_start + 1, items)
    elseif err ~= nil then
        vim.lsp.completion.get()
    end
end

--- Refresh the menu for `bufnr` after an edit: re-serve at the fresh
--- context and show whatever the cache can answer now.
---@param bufnr integer
---@param trigger_char string|nil
local function refresh(bufnr, trigger_char)
    if not M.enabled() then
        return
    end
    if vim.api.nvim_get_current_buf() ~= bufnr or vim.fn.mode() ~= 'i' then
        return
    end
    local ctx = context.snapshot(bufnr, trigger_char)
    local items = serve(ctx)
    if items ~= nil and #items > 0 then
        vim.fn.complete(ctx.word_start + 1, items)
    end
end

--- completefunc seam (also the manual <C-x><C-u> path). findstart
--- returns the byte column the completed word starts at; the base
--- phase serves from cache or starts the fetch that re-serves.
---@param findstart integer
---@param base string
---@return integer|table[]
function M.completefunc(findstart, base)
    local bufnr = vim.api.nvim_get_current_buf()
    if findstart == 1 then
        if not M.enabled() or buffers[bufnr] == nil then
            return -3
        end
        pending_ctx = context.snapshot(bufnr, nil)
        return pending_ctx.word_start
    end
    local ctx = pending_ctx or context.snapshot(bufnr, nil)
    pending_ctx = nil
    ctx = vim.tbl_extend('force', ctx, { bufnr = bufnr, query = base })
    local ok, items = pcall(serve, ctx)
    if not ok then
        vim.notify('diver completion: serve failed: ' .. tostring(items), vim.log.levels.WARN)
        vim.lsp.completion.get()
        return {}
    end
    return items or {}
end

--- Hand `bufnr`'s completion for `client` to the engine. Called by
--- config/core/lsp.lua only when the flag is on; disables the
--- baseline popup for this client/buffer and wires the buffer once.
---@param client table vim.lsp client
---@param bufnr integer
---@return boolean attached
function M.attach(client, bufnr)
    if not M.enabled() then
        return false
    end
    if not client:supports_method('textDocument/completion', bufnr) then
        return false
    end
    M.setup()
    vim.lsp.completion.enable(false, client.id, bufnr)
    local state = buffer_state(bufnr)
    local first = next(state.clients) == nil
    state.clients[client.id] = true
    if not first then
        return true
    end
    vim.bo[bufnr].completefunc = 'v:lua.DiverCompletion.completefunc'
    local group = vim.api.nvim_create_augroup('DiverCompletion' .. bufnr, { clear = true })
    vim.api.nvim_create_autocmd('TextChangedI', {
        buffer = bufnr,
        callback = function()
            local ctx = context.snapshot(bufnr, nil)
            if vim.fn.pumvisible() == 1 then
                refresh(bufnr, nil)
                return
            end
            local before = ctx.line_prefix:sub(-1)
            if before ~= '' and lsp_source.trigger_characters(bufnr)[before] then
                refresh(bufnr, before)
            end
        end,
        group = group,
    })
    vim.api.nvim_create_autocmd('CompleteDone', {
        buffer = bufnr,
        callback = function()
            local completed = vim.v.completed_item
            if completed == nil or completed.user_data == nil then
                return
            end
            local entry = completed.user_data.diver_completion
            local st = buffers[bufnr]
            if entry == nil or st == nil or st.serve_ctx == nil then
                return
            end
            local cached = cache.get(bufnr, entry.client_id)
            lsp_source.apply_done(bufnr, entry, {
                fetch_query = cached ~= nil and cached.fetch_query or '',
                row = st.serve_ctx.line_nr,
                word = completed.word,
                word_start = st.serve_ctx.word_start,
            })
        end,
        group = group,
    })
    vim.api.nvim_create_autocmd('InsertLeave', {
        buffer = bufnr,
        callback = function()
            local st = buffers[bufnr]
            if st ~= nil then
                st.inflight = {}
            end
        end,
        group = group,
    })
    vim.api.nvim_create_autocmd('LspDetach', {
        buffer = bufnr,
        callback = function(ev)
            local st = buffers[bufnr]
            if st == nil then
                return
            end
            local detached = ev.data ~= nil and ev.data.client_id or nil
            if detached ~= nil then
                st.clients[detached] = nil
                st.inflight[detached] = nil
                st.last[detached] = nil
                cache.clear(bufnr, detached)
            end
            if next(st.clients) == nil then
                M.detach(bufnr)
            end
        end,
        group = group,
    })
    vim.api.nvim_create_autocmd('BufWipeout', {
        buffer = bufnr,
        callback = function()
            buffers[bufnr] = nil
            cache.clear(bufnr)
        end,
        group = group,
    })
    return true
end

--- Release a buffer: drop its state and cache, unwire completefunc.
--- Baseline wiring is NOT restored here; the config's next LspAttach
--- re-runs its own configure path (detach happens when the last
--- client goes away or the buffer dies).
---@param bufnr integer
function M.detach(bufnr)
    if buffers[bufnr] == nil then
        return
    end
    buffers[bufnr] = nil
    cache.clear(bufnr)
    if vim.api.nvim_buf_is_valid(bufnr) then
        vim.bo[bufnr].completefunc = ''
        pcall(vim.api.nvim_del_augroup_by_name, 'DiverCompletion' .. bufnr)
    end
end

--- Stats for a buffer, for gates and debugging.
---@param bufnr integer
---@return table|nil
function M.stats(bufnr)
    local state = buffers[bufnr]
    if state == nil then
        return nil
    end
    return state.stats
end

--- Setup. With no argument the engine arms only when the vim.g flag
--- is set; setup({ enable = true|false }) writes the flag so there is
--- a single source of truth. Exposes the module as
--- _G.DiverCompletion (intentional module exposure: completefunc
--- needs a v:lua path). Returns whether the engine is armed.
---@param opts table|nil
---@return boolean armed
function M.setup(opts)
    if opts ~= nil and opts.enable ~= nil then
        vim.g.diver_completion_engine = opts.enable
    end
    if not M.enabled() then
        return false
    end
    -- selene: allow(global_usage)
    _G.DiverCompletion = M
    return true
end

return M
