-- /qompassai/Diver/tests/completion/live_test.lua
-- Qompass AI Diver Completion Engine -- Phase 1 live test (headless).
--
-- Run from the repo root:
--   nvim --headless -u NONE -c "luafile tests/completion/live_test.lua"
-- The script schedules its body on the main loop and exits through
-- os.exit with the gate's code.
--
-- Layer 1 (deterministic, hard gate): apply_done follow-through on
-- fabricated accept states built from the banked fixture items --
-- a plain insertText item (lua_ls), a textEdit item (rust-analyzer
-- unwrap_or), and a snippet item whose additionalTextEdits delete
-- the receiver (rust-analyzer ref). Expected lines are computed by
-- hand from the fixture data, not by the code under test.
--
-- Layer 2 (live integration, hard gate): real lua_ls,
-- rust-analyzer and typescript-language-server at the fixture
-- sites, driven through the engine's
-- completefunc seam in-process: the first serve must fetch through
-- the real client, land in the cache, and serve the anchor; every
-- extension keystroke after that must be a refilter (no new fetch);
-- the served word set must equal the raw response to the engine's
-- own request (same position, triggerKind 1), filtered by an
-- independent subsequence predicate written in this test -- not the
-- trigger-character response, which is a different request the
-- server answers with a different (unnarrowed) set. Served
-- candidates' commit_chars are checked against the same raw
-- response, independently flattened (Option B gate 6): real
-- values from ts_ls, nil from the two servers that send none.
--
-- What this test does NOT do, by established evidence: drive the
-- real popup with synthetic keystrokes. In this headless build,
-- queued input (nvim_input, feedkeys without 'x') is never drained
-- into insert mode -- not from a -l script, not from a scheduled
-- main-loop callback (probe: nvim_input('a') + vim.wait leaves
-- mode=n, cursor unmoved) -- and feedkeys 'x' executes a key burst
-- but exits insert mode when the burst ends, so a popup cannot
-- survive an async server wait. UI-level parity therefore rests on
-- layer 1 (the follow-through, which is where engine and baseline
-- can actually diverge) plus layer 2's served-set equality. The
-- fabrication states sit in normal mode under virtualedit=onemore
-- (the accept-time cursor column is set exactly); the snippet
-- fabrication, which needs a live insert mode for vim.snippet,
-- runs inside a single feedkeys burst via <Cmd>.

local root = vim.fn.getcwd()
package.path = package.path .. ';' .. root .. '/lua/?.lua;' .. root .. '/lua/?/init.lua'

local cache = require('utils.completion.cache')
local completion = require('utils.completion')
local context = require('utils.completion.context')
local lsp_source = require('utils.completion.sources.lsp')

vim.opt.completeopt = { 'menu', 'menuone', 'noselect', 'fuzzy' }
vim.opt.virtualedit = 'onemore'
-- The test opens real project files read-only in memory; swap
-- files would be litter (and a killed run's swap once aborted a
-- later run with E325).
vim.opt.swapfile = false

local failures = 0

---@param ok boolean
---@param msg string
local function check(ok, msg)
    if ok then
        print('PASS ' .. msg)
    else
        failures = failures + 1
        print('FAIL ' .. msg)
    end
end

---@param path string
---@return table
local function read_json(path)
    return vim.fn.json_decode(table.concat(vim.fn.readfile(path), '\n'))
end

--- The gate's own flattening predicate (independent of the code
--- under test, as in commit_gate.lua section B): first codepoint
--- of each entry, via strcharpart.
---@param chars table|nil
---@return string|nil
local function flatten_independent(chars)
    if chars == nil then
        return nil
    end
    local parts = {}
    for i, ch in ipairs(chars) do
        parts[i] = vim.fn.strcharpart(ch, 0, 1)
    end
    return table.concat(parts)
end

---@param entries table[]
---@param word string
---@return table|nil
local function entry_by_word(entries, word)
    for _, e in ipairs(entries) do
        if e.word == word then
            return e
        end
    end
    return nil
end

--- Start a client for `bufnr` and wait until it is initialized.
---@param config table vim.lsp.start config
---@param bufnr integer
---@return integer|nil client_id
local function start_client(config, bufnr)
    local client_id = vim.lsp.start(config, { bufnr = bufnr })
    if client_id == nil then
        return nil
    end
    local ready = vim.wait(15000, function()
        local client = vim.lsp.get_client_by_id(client_id)
        return client ~= nil and client.initialized == true
    end, 100)
    if not ready then
        return nil
    end
    return client_id
end

--- The pending layer-1 snippet fabrication, run from inside a
--- feedkeys burst through the _G bridge below (a <Cmd> mapping
--- needs a global path).
---@type function|nil
local pending_apply = nil
---@type boolean|nil
local pending_result = nil

-- selene: allow(global_usage)
_G.DiverLiveTest = {
    run = function()
        if pending_apply ~= nil then
            pending_result = pending_apply()
        end
    end,
}

local function main()
    -- A lua_ls client stands in for layer 1: apply_done only needs
    -- SOME live client for its offset encoding and resolve
    -- capability; the rust fixture ranges are ASCII, where utf-16
    -- conversion is the identity, so the follow-through arithmetic
    -- is exercised exactly.
    local scratch = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(scratch)
    local lua_cfg = dofile(root .. '/lsp/lua_ls.lua')
    local lua_client_id = start_client({
        cmd = lua_cfg.cmd,
        name = 'lua_ls',
        root_dir = root,
        settings = lua_cfg.settings,
    }, scratch)
    check(lua_client_id ~= nil, 'live: lua_ls client started')

    local lua_fixture = read_json(root .. '/tests/completion/fixtures/lua_ls.json')
    local rust_fixture = read_json(root .. '/tests/completion/fixtures/rust.json')

    if lua_client_id ~= nil then
        local lua_entries = lsp_source.normalize(lua_client_id, lua_fixture.items)
        local rust_entries = lsp_source.normalize(lua_client_id, rust_fixture.items)
        local site_line = rust_fixture.site.line_text

        -- Fabrication A: plain insertText item (lua_ls anchor).
        -- Accept state: core inserted the full word; the cursor sits
        -- just past it (virtualedit=onemore makes the column exact).
        do
            local entry = entry_by_word(lua_entries, lua_fixture.anchor)
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            local accept_line = 'local x = vim.api.' .. lua_fixture.anchor
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, { accept_line })
            vim.api.nvim_win_set_cursor(0, { 1, #accept_line })
            local applied = entry ~= nil and lsp_source.apply_done(buf, entry, {
                fetch_query = '',
                row = 1,
                word = lua_fixture.anchor,
                word_start = 18,
            })
            check(applied == true, 'layer1 A: apply_done accepted the plain item')
            local line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
            check(line == accept_line, 'layer1 A: line after follow-through == ' .. accept_line)
            vim.wait(700, function()
                return false
            end, 100)
            line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
            check(line == accept_line, 'layer1 A: line stable after resolve round-trip')
        end

        -- Fabrication B: textEdit item (rust unwrap_or) at its row.
        do
            local entry = entry_by_word(rust_entries, rust_fixture.anchor)
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            local lines = {}
            for i = 1, 164 do
                lines[i] = ''
            end
            lines[164] = site_line
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.api.nvim_win_set_cursor(0, { 164, 43 + #rust_fixture.anchor })
            local applied = entry ~= nil and lsp_source.apply_done(buf, entry, {
                fetch_query = '',
                row = 164,
                word = rust_fixture.anchor,
                word_start = 43,
            })
            check(applied == true, 'layer1 B: apply_done accepted the textEdit item')
            local line = vim.api.nvim_buf_get_lines(buf, 163, 164, false)[1]
            check(line == site_line, 'layer1 B: line restored to the site line exactly')
        end

        -- Fabrication C: snippet item (rust ref) -- the main edit's
        -- snippet body replaces the receiver the additionalTextEdits
        -- delete (chars 16..43 of the site line). Needs a live
        -- insert mode for vim.snippet.expand, so it runs inside one
        -- feedkeys burst: 'a' enters insert at the accept column,
        -- <Cmd> invokes the follow-through without leaving insert.
        do
            local entry = entry_by_word(rust_entries, 'ref')
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            local lines = {}
            for i = 1, 164 do
                lines[i] = ''
            end
            -- Accept state: core inserted the item's word ('ref')
            -- where the user had typed it, right after the dot.
            lines[164] = site_line:sub(1, 43) .. 'ref' .. site_line:sub(43 + #rust_fixture.anchor + 1)
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.api.nvim_win_set_cursor(0, { 164, 45 })
            pending_result = nil
            pending_apply = function()
                if entry == nil then
                    return false
                end
                return lsp_source.apply_done(buf, entry, {
                    fetch_query = '',
                    row = 164,
                    word = 'ref',
                    word_start = 43,
                })
            end
            local keys = vim.api.nvim_replace_termcodes('a<Cmd>lua DiverLiveTest.run()<CR>', true, false, true)
            vim.api.nvim_feedkeys(keys, 'nx', false)
            pending_apply = nil
            check(pending_result == true, 'layer1 C: apply_done accepted the snippet item')
            local line = vim.api.nvim_buf_get_lines(buf, 163, 164, false)[1]
            local expected = '    let value = &object.get(field).cloned()'
                .. site_line:sub(43 + #rust_fixture.anchor + 1)
            check(line == expected, 'layer1 C: receiver deleted, snippet body landed')
            if line ~= expected then
                print('  layer1 C line:     ' .. tostring(line))
                print('  layer1 C expected: ' .. expected)
            end
        end
    end

    --- Layer 2 for one server: raw-LSP control, then the engine's
    --- completefunc seam against the live client.
    ---@param label string
    ---@param fixture table
    ---@param client_id integer
    ---@param prefix string the typed prefix the serve starts from
    ---@param timeout_ms integer
    local function layer2(label, fixture, client_id, prefix, timeout_ms)
        local site = fixture.site
        local buf = vim.fn.bufadd(fixture.file)
        vim.fn.bufload(buf)
        vim.api.nvim_set_current_buf(buf)
        if not vim.lsp.buf_is_attached(buf, client_id) then
            vim.lsp.buf_attach_client(buf, client_id)
        end
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        if lines[site.line_1based] ~= site.line_text then
            check(false, 'live ' .. label .. ': site line drifted in ' .. fixture.file)
            return
        end
        -- Engine state first: the typed state (anchor replaced by
        -- the prefix) is prepared before any request, so the control
        -- below and the engine issue the SAME request -- same buffer
        -- text, same position, triggerKind 1 (invoked; the engine's
        -- completefunc fetch carries no trigger character). An
        -- earlier draft of this test fetched the control at the '.'
        -- trigger with the untyped line: a different request, which
        -- lua_ls answers with its unnarrowed 101-item set while the
        -- engine's prefix-position request is answered narrowed
        -- (Phase 0 section 4) -- the set equality could never hold.
        local typed_line = site.line_text:sub(1, site.word_col_0based)
            .. prefix
            .. site.line_text:sub(site.word_col_0based + #fixture.anchor + 1)
        lines[site.line_1based] = typed_line
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.api.nvim_win_set_cursor(0, { site.line_1based, site.word_col_0based + #prefix })
        -- Control: the raw server answers the engine's own request;
        -- the expected served set is that response filtered by an
        -- independent subsequence predicate (the engine's matcher is
        -- not used to build the expectation).
        local client = vim.lsp.get_client_by_id(client_id)
        local params = {
            context = { triggerKind = 1 },
            position = { character = site.word_col_0based + #prefix, line = site.line_1based - 1 },
            textDocument = vim.lsp.util.make_text_document_params(buf),
        }
        local function is_subsequence(query, text)
            local q = query:lower()
            local t = text:lower()
            local from = 1
            for i = 1, #q do
                local pos = t:find(q:sub(i, i), from, true)
                if pos == nil then
                    return false
                end
                from = pos + 1
            end
            return true
        end
        local raw_words = {}
        local raw_commit = {}
        local anchor_word = fixture.anchor
        local got_response = false
        local deadline = vim.uv.hrtime() / 1e6 + timeout_ms
        while vim.uv.hrtime() / 1e6 < deadline and not got_response do
            local resp = vim.lsp.buf_request_sync(buf, 'textDocument/completion', params, timeout_ms)
            if resp ~= nil and resp[client_id] ~= nil and resp[client_id].result ~= nil then
                local result = resp[client_id].result
                local items = result.items or result
                got_response = #items > 0
                for _, e in ipairs(lsp_source.normalize(client_id, items)) do
                    raw_commit[e.word] = flatten_independent(e.item.commitCharacters)
                    if e.item.label == fixture.anchor then
                        anchor_word = e.word
                    end
                    if is_subsequence(prefix, e.text) then
                        raw_words[e.word] = true
                    end
                end
            end
            if not got_response then
                vim.wait(1000, function()
                    return false
                end, 200)
            end
        end
        local raw_count = 0
        for _ in pairs(raw_words) do
            raw_count = raw_count + 1
        end
        check(raw_words[anchor_word] == true, 'live ' .. label
            .. ': raw LSP control (same request, independently filtered) serves the anchor ('
            .. raw_count .. ' words)')
        if raw_words[anchor_word] ~= true then
            return
        end
        vim.g.diver_completion_engine = true
        local attached = client ~= nil and completion.attach(client, buf)
        check(attached == true, 'live ' .. label .. ': engine attached')
        if not attached then
            vim.g.diver_completion_engine = nil
            return
        end
        local startcol = completion.completefunc(1, '')
        check(startcol == site.word_col_0based, 'live ' .. label .. ': findstart == site word col')
        -- First serve starts the fetch; poll serves until the
        -- anchor lands (the fetch is async by design).
        local served = nil
        deadline = vim.uv.hrtime() / 1e6 + timeout_ms
        while vim.uv.hrtime() / 1e6 < deadline do
            local items = completion.completefunc(0, prefix)
            if type(items) == 'table' and entry_by_word(items, anchor_word) ~= nil then
                served = items
                break
            end
            vim.wait(500, function()
                return false
            end, 100)
        end
        check(served ~= nil, 'live ' .. label .. ': engine serve lands the anchor after the live fetch')
        if served ~= nil then
            local served_words = {}
            for _, item in ipairs(served) do
                served_words[item.word] = true
            end
            local same = true
            for w in pairs(raw_words) do
                if not served_words[w] then
                    same = false
                end
            end
            for w in pairs(served_words) do
                if not raw_words[w] then
                    same = false
                end
            end
            check(same, 'live ' .. label
                .. ': engine served word set == raw response to the same request, independently filtered')
            -- Commit-character parity against the same raw response:
            -- every served candidate's commit_chars equals the
            -- independent flattening of its raw item's field (real
            -- values for ts_ls, nil for the servers that send none).
            local commit_same = true
            for _, item in ipairs(served) do
                if item.commit_chars ~= raw_commit[item.word] then
                    commit_same = false
                end
            end
            check(commit_same, 'live ' .. label
                .. ': served commit_chars == raw items, independently flattened')
            -- The cache record carries the fetch-time captures: the
            -- provider's allCommitCharacters and the response's
            -- itemDefaults.commitCharacters, exactly as received
            -- (nil for all three servers exercised here).
            local cached = cache.get(buf, client_id)
            local provider = client.server_capabilities.completionProvider or {}
            check(cached ~= nil and vim.deep_equal(cached.all_commit, provider.allCommitCharacters)
                and cached.item_defaults_commit == nil,
                'live ' .. label .. ': cache record carries the fetch-time commit captures')
            -- Extension keystrokes: extend the typed text in the
            -- buffer and re-serve; all must be refilters (the fetch
            -- count must not move) and the anchor must survive.
            local stats0 = completion.stats(buf)
            local fetches0 = stats0 ~= nil and stats0.fetches or -1
            local ctx = context.snapshot(buf, nil)
            check(ctx.query == prefix, 'live ' .. label .. ': context query == typed prefix')
            local row = site.line_1based
            local ok_ext = true
            local ok_commit = true
            for k = #prefix + 1, #fixture.anchor do
                local q = fixture.anchor:sub(1, k)
                local at = site.word_col_0based + #q - 1
                vim.api.nvim_buf_set_text(buf, row - 1, at, row - 1, at, { fixture.anchor:sub(k, k) })
                vim.api.nvim_win_set_cursor(0, { row, site.word_col_0based + #q })
                local items = completion.completefunc(0, q)
                local anchor_item = type(items) == 'table' and entry_by_word(items, anchor_word) or nil
                if anchor_item == nil then
                    ok_ext = false
                elseif anchor_item.commit_chars ~= raw_commit[anchor_word] then
                    ok_commit = false
                end
            end
            check(ok_ext, 'live ' .. label .. ': anchor survives every extension keystroke')
            check(ok_commit, 'live ' .. label .. ': anchor commit_chars survive every extension keystroke')
            local stats1 = completion.stats(buf)
            check(
                stats1 ~= nil and stats1.fetches == fetches0,
                'live ' .. label .. ': extension keystrokes were all refilters (fetches stayed at ' .. fetches0 .. ')'
            )
        end
        completion.detach(buf)
        vim.g.diver_completion_engine = nil
        vim.api.nvim_buf_delete(buf, { force = true })
    end

    if lua_client_id ~= nil then
        layer2('lua_ls', lua_fixture, lua_client_id, 'nvim_get_cur', 30000)
    else
        print('LIVE-SKIP lua_ls: no client')
    end
    local rust_root = vim.fs.root(rust_fixture.file, 'Cargo.lock') or vim.fs.dirname(rust_fixture.file)
    local rust_buf = vim.api.nvim_create_buf(false, true)
    local rust_client_id = start_client({
        cmd = { 'rust-analyzer' },
        name = 'rust_analyzer',
        root_dir = rust_root,
    }, rust_buf)
    if rust_client_id ~= nil then
        layer2('rust', rust_fixture, rust_client_id, 'unwr', 120000)
    else
        print('LIVE-SKIP rust: rust-analyzer did not initialize')
    end
    -- ts_ls: the one real server on this box whose items carry
    -- commitCharacters (52/52 at the banked site). Skips clean when
    -- the binary is absent.
    if vim.fn.executable('typescript-language-server') == 1 then
        local ts_fixture = read_json(root .. '/tests/completion/fixtures/ts_ls.json')
        local ts_cfg = dofile(root .. '/lsp/ts_ls.lua')
        local ts_buf = vim.api.nvim_create_buf(false, true)
        local ts_client_id = start_client({
            cmd = ts_cfg.cmd,
            name = 'ts_ls',
            root_dir = root,
        }, ts_buf)
        if ts_client_id ~= nil then
            -- The site buffer must carry the typescript filetype
            -- before the client attaches (its languageId), or the
            -- server answers nothing at the site.
            local site_buf = vim.fn.bufadd(ts_fixture.file)
            vim.fn.bufload(site_buf)
            vim.bo[site_buf].filetype = 'typescript'
            layer2('ts_ls', ts_fixture, ts_client_id, 'char', 60000)
        else
            print('LIVE-SKIP ts_ls: typescript-language-server did not initialize')
        end
    else
        print('LIVE-SKIP ts_ls: typescript-language-server not on PATH')
    end

    print(string.format('LIVE TEST RESULT: %s (%d hard failures)', failures == 0 and 'PASS' or 'FAIL', failures))
    return failures
end

vim.schedule(function()
    local ok, result = pcall(main)
    if not ok then
        print('LIVE TEST ERROR: ' .. tostring(result))
        os.exit(2)
    end
    os.exit(result == 0 and 0 or 1)
end)
