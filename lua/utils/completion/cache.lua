-- /qompassai/Diver/lua/utils/completion/cache.lua
-- Qompass AI Diver Completion Engine Response Cache
--
-- Per-buffer cache of LSP completion responses, keyed by client. The
-- reuse rule is the REVISED rule from phase0/PHASE0-RECORD.md section
-- 4, not the plan's original text: all three measured servers return
-- isIncomplete = true at the trigger fetch (two of them at every
-- keystroke), so "refilter only once complete" would almost never
-- fire. Instead: refilter while the entry is fresh and the request
-- context is unchanged; revalidate on a trigger character, on any
-- context change, or when the entry goes stale. isIncomplete is
-- recorded and reported in the decision reason, never obeyed as a
-- fetch gate.
---@module 'utils.completion.cache'

local limits = require('utils.completion.limits')

local M = {}

---@class DiverCompletionCacheEntry
---@field all_commit table|nil fetch-time capture: the provider's
--- allCommitCharacters as this fetch saw it (the provenance of the
--- entries' commit_chars; never read live at serve time)
---@field client_id integer
---@field entries table[] normalised entries (sources/lsp.lua)
---@field fetched_ms number vim.uv.hrtime()/1e6 at fetch time
---@field incomplete boolean the response's isIncomplete flag
---@field item_defaults_commit table|nil fetch-time capture: the
--- response's itemDefaults.commitCharacters, when it carried one
---@field line_nr integer 1-based line of the fetch context
---@field line_prefix string line text before the completed word
---@field query string query served most recently from this entry
---@field tick integer changedtick at fetch time (diagnostics)
---@field word_start integer 0-based byte column the completed word starts at

---@class DiverCompletionContext
---@field bufnr integer
---@field col integer 0-based byte column of the cursor
---@field line_nr integer 1-based
---@field line_prefix string line text before the completed word
---@field query string the word text before the cursor
---@field tick integer changedtick at snapshot time
---@field trigger_char string|nil the character that triggered, if any
---@field word_start integer 0-based byte column the word starts at

--- bufnr -> { by_client = { [client_id] = entry }, order = client_id[] }
local store = {}

---@param a string
---@param b string
---@return boolean true when one is a prefix of the other
local function prefix_compatible(a, b)
    if #a <= #b then
        return b:sub(1, #a) == a
    end
    return a:sub(1, #b) == b
end

--- Drop every entry for `bufnr` (or only `client_id`'s).
---@param bufnr integer
---@param client_id integer|nil
function M.clear(bufnr, client_id)
    local bucket = store[bufnr]
    if bucket == nil then
        return
    end
    if client_id == nil then
        store[bufnr] = nil
        return
    end
    bucket.by_client[client_id] = nil
    for i, id in ipairs(bucket.order) do
        if id == client_id then
            table.remove(bucket.order, i)
            break
        end
    end
    if #bucket.order == 0 then
        store[bufnr] = nil
    end
end

---@param bufnr integer
---@return integer count of cached responses for the buffer
function M.count(bufnr)
    local bucket = store[bufnr]
    if bucket == nil then
        return 0
    end
    return #bucket.order
end

--- Decide whether `entry` may serve `ctx` locally or must revalidate.
--- Pure: `now_ms` is passed in so gates can inject a clock.
---@param entry DiverCompletionCacheEntry|nil
---@param ctx DiverCompletionContext
---@param now_ms number
---@return string action 'refilter' or 'fetch'
---@return string reason machine-readable reason for the decision
function M.decide(entry, ctx, now_ms)
    if entry == nil then
        return 'fetch', 'no-entry'
    end
    if ctx.trigger_char ~= nil then
        return 'fetch', 'trigger-character'
    end
    if ctx.line_nr ~= entry.line_nr then
        return 'fetch', 'line-changed'
    end
    if ctx.word_start ~= entry.word_start then
        return 'fetch', 'word-start-moved'
    end
    if ctx.line_prefix ~= entry.line_prefix then
        return 'fetch', 'line-prefix-changed'
    end
    if now_ms - entry.fetched_ms > limits.STALE_MS then
        return 'fetch', 'stale'
    end
    if not prefix_compatible(entry.query, ctx.query) then
        return 'fetch', 'query-diverged'
    end
    if entry.incomplete then
        return 'refilter', 'refilter-incomplete'
    end
    return 'refilter', 'refilter'
end

---@param bufnr integer
---@param client_id integer
---@return DiverCompletionCacheEntry|nil
function M.get(bufnr, client_id)
    local bucket = store[bufnr]
    if bucket == nil then
        return nil
    end
    return bucket.by_client[client_id]
end

--- Store `entry` for its buffer/client, evicting the oldest response
--- when the per-buffer bound is exceeded.
---@param bufnr integer
---@param entry DiverCompletionCacheEntry
function M.put(bufnr, entry)
    -- The query this response was fetched against is pinned here and
    -- never mutated afterwards (served() advances entry.query on
    -- every refilter): the LSP source's follow-through restores the
    -- fetch-time document state before applying an item's ranges.
    entry.fetch_query = entry.query
    local bucket = store[bufnr]
    if bucket == nil then
        bucket = { by_client = {}, order = {} }
        store[bufnr] = bucket
    end
    if bucket.by_client[entry.client_id] == nil then
        bucket.order[#bucket.order + 1] = entry.client_id
    end
    bucket.by_client[entry.client_id] = entry
    while #bucket.order > limits.MAX_CACHED_RESPONSES do
        local oldest_id = nil
        local oldest_ms = nil
        for _, id in ipairs(bucket.order) do
            local e = bucket.by_client[id]
            if oldest_ms == nil or e.fetched_ms < oldest_ms then
                oldest_id, oldest_ms = id, e.fetched_ms
            end
        end
        M.clear(bufnr, oldest_id)
        if store[bufnr] == nil then
            return
        end
        bucket = store[bufnr]
    end
end

--- Record that `entry` most recently served `query` (the served query
--- is what later prefix-compatibility is judged against).
---@param entry DiverCompletionCacheEntry
---@param query string
function M.served(entry, query)
    entry.query = query
end

return M
