-- /qompassai/Diver/lua/utils/completion/sources/lsp.lua
-- Qompass AI Diver Completion Engine LSP Source
--
-- The engine's only source in Phase 1. It fetches through the clients
-- attached to a buffer, normalises items into engine entries, and --
-- the load Phase 0 flagged as real (rust-analyzer: textEdits on
-- 139/139 items, snippet items, additionalTextEdits) -- performs the
-- CompleteDone follow-through: the item's textEdit is applied against
-- the request-time document state, additionalTextEdits land with it,
-- snippet bodies expand through vim.snippet, and a resolve round-trip
-- may add late additionalTextEdits. Commit characters are NOT handled:
-- no item in the Phase 0/1 fixture matrix carries any, so that part of
-- the baseline's behaviour is a named gap, not silently absent.
---@module 'utils.completion.sources.lsp'

local limits = require('utils.completion.limits')
local matcher = require('utils.completion.matcher')

local M = {}

---@class DiverCompletionEntry
---@field abbr string display label (the server's label, unmodified)
---@field client_id integer
---@field item table the raw LSP CompletionItem
---@field kind string complete-item kind name, '' when unknown
---@field lower string text:lower(), the matcher's fast path
---@field mask_hi integer presence mask, high half (matcher.presence)
---@field mask_lo integer presence mask, low half (matcher.presence)
---@field menu string detail text for the menu, '' when absent
---@field text string the string the matcher filters on
---@field word string the word core inserts before follow-through

--- Namespace for the follow-through tracking extmark.
local ns = vim.api.nvim_create_namespace('diver_completion_followthrough')

---@param kind integer|nil LSP CompletionItemKind
---@return string
local function kind_name(kind)
    if kind == nil then
        return ''
    end
    local name = vim.lsp.protocol.CompletionItemKind[kind]
    if type(name) == 'string' then
        return name
    end
    return ''
end

--- The edit range of an item's textEdit, accepting both the plain
--- { range = ... } shape and the InsertReplaceEdit { insert, replace }
--- shape (the engine's insert behaviour matches core's default).
---@param item table LSP CompletionItem
---@return table|nil range { start = {line, character}, end = {...} }
local function edit_range(item)
    local edit = item.textEdit
    if edit == nil then
        return nil
    end
    if edit.range ~= nil then
        return edit.range
    end
    if edit.insert ~= nil then
        return edit.insert
    end
    return nil
end

--- Convert an LSP (line, character) position to a buffer byte
--- position against the buffer's current text.
---@param bufnr integer
---@param pos table { line = integer, character = integer }
---@param encoding string
---@return integer row 0-based
---@return integer col byte column
local function to_byte_position(bufnr, pos, encoding)
    local lines = vim.api.nvim_buf_get_lines(bufnr, pos.line, pos.line + 1, false)
    local line = lines[1] or ''
    if encoding == 'utf-8' then
        -- For the utf-8 offset encoding an LSP character IS a byte
        -- offset; str_byteindex would count code points instead.
        return pos.line, math.min(pos.character, #line)
    end
    return pos.line, vim.str_byteindex(line, encoding, pos.character, false)
end

--- The LSP character index at which the byte column `byte_col` of
--- `line` sits, under `encoding` (the inverse of to_byte_position).
---@param line string
---@param byte_col integer
---@param encoding string
---@return integer
local function to_character(line, byte_col, encoding)
    if encoding == 'utf-8' then
        return byte_col
    end
    -- str_utfindex with no column argument converts the whole
    -- string and returns a single value: the character count.
    return vim.str_utfindex(line:sub(1, byte_col), encoding)
end

--- Normalise one client's items into engine entries, bounded by
--- limits.MAX_ITEMS_PER_SOURCE (beyond it, server order is trusted
--- and the tail is dropped).
---@param client_id integer
---@param items table[] LSP CompletionItem[]
---@return DiverCompletionEntry[]
function M.normalize(client_id, items)
    local entries = {}
    local n = math.min(#items, limits.MAX_ITEMS_PER_SOURCE)
    for i = 1, n do
        local item = items[i]
        local label = item.label or ''
        -- The word core inserts on acceptance, before the
        -- follow-through runs: a snippet body is never a word (the
        -- bare label is the closest insertable text); a single-line
        -- textEdit newText is; otherwise insertText; else the label.
        local word = matcher.bare(label)
        if item.insertTextFormat ~= 2 then
            if
                item.textEdit ~= nil
                and type(item.textEdit.newText) == 'string'
                and not item.textEdit.newText:find('\n', 1, true)
            then
                word = item.textEdit.newText
            elseif item.insertText ~= nil then
                word = item.insertText
            end
        end
        local text = item.filterText or matcher.bare(label)
        local lowered = text:lower()
        local mask_lo, mask_hi = matcher.presence(lowered)
        entries[#entries + 1] = {
            abbr = label,
            client_id = client_id,
            item = item,
            kind = kind_name(item.kind),
            lower = lowered,
            mask_hi = mask_hi,
            mask_lo = mask_lo,
            menu = item.detail or '',
            text = text,
            word = word,
        }
    end
    return entries
end

--- Fetch one client's completion list at `ctx`. The callback fires
--- exactly once: with (entries, nil, incomplete) or (nil, error).
---@param client table vim.lsp client
---@param bufnr integer
---@param ctx DiverCompletionContext
---@param callback fun(entries: DiverCompletionEntry[]|nil, err: string|nil, incomplete: boolean|nil)
function M.fetch_client(client, bufnr, ctx, callback)
    local params = vim.lsp.util.make_position_params(0, client.offset_encoding or 'utf-16')
    params.context = {
        triggerCharacter = ctx.trigger_char,
        triggerKind = ctx.trigger_char ~= nil and 2 or 1,
    }
    local ok, err = pcall(client.request, client, 'textDocument/completion', params, function(req_err, result)
        if req_err ~= nil or result == nil then
            callback(nil, tostring(req_err or 'empty result'))
            return
        end
        local items, incomplete
        if result.items ~= nil then
            items, incomplete = result.items, result.isIncomplete == true
        else
            items, incomplete = result, false
        end
        callback(M.normalize(client.id, items), nil, incomplete)
    end, bufnr)
    if not ok then
        callback(nil, tostring(err))
    end
end

--- The union of trigger characters declared by the completion
--- providers attached to `bufnr`.
---@param bufnr integer
---@return table<string, boolean>
function M.trigger_characters(bufnr)
    local chars = {}
    local clients = vim.lsp.get_clients({ bufnr = bufnr, method = 'textDocument/completion' })
    for _, client in ipairs(clients) do
        local provider = client.server_capabilities.completionProvider
        if provider ~= nil and provider.triggerCharacters ~= nil then
            for _, ch in ipairs(provider.triggerCharacters) do
                chars[ch] = true
            end
        end
    end
    return chars
end

--- Convert an engine entry into a complete-item for complete().
---@param entry DiverCompletionEntry
---@return table
function M.to_complete(entry)
    return {
        abbr = entry.abbr,
        kind = entry.kind,
        menu = entry.menu,
        user_data = { diver_completion = entry },
        word = entry.word,
    }
end

--- The main edit for an item, in request-state coordinates: its
--- textEdit when present, else a replacement of the fetch-time
--- query span by insertText (or the bare label).
---@param item table LSP CompletionItem
---@param done_row integer 1-based
---@param char_start integer LSP character index the word starts at
---@param fetch_query string the query the item was fetched against
--- (word characters only, hence ASCII: its byte length is its length
--- in every offset encoding)
---@return table edit { range = ..., newText = string }
local function main_edit(item, done_row, char_start, fetch_query)
    local range = edit_range(item)
    if range ~= nil and item.textEdit ~= nil then
        return { newText = item.textEdit.newText or '', range = range }
    end
    return {
        newText = item.insertText or matcher.bare(item.label or ''),
        range = {
            ['end'] = { character = char_start + #fetch_query, line = done_row - 1 },
            start = { character = char_start, line = done_row - 1 },
        },
    }
end

--- Apply the CompleteDone follow-through for an accepted entry.
--- `done` describes what core inserted: { fetch_query, row, word,
--- word_start } where `word` is the accepted item's word, `row` is
--- 1-based, and `fetch_query` is the query the item's response was
--- fetched against (the cache record pins it; see cache.put).
--- Returns false (changing nothing at all) when the buffer no longer
--- shows the inserted word at the cursor -- a stale acceptance is
--- left alone rather than edited blindly.
---@param bufnr integer
---@param entry DiverCompletionEntry
---@param done table
---@return boolean applied
function M.apply_done(bufnr, entry, done)
    local client = vim.lsp.get_client_by_id(entry.client_id)
    if client == nil then
        return false
    end
    local encoding = client.offset_encoding or 'utf-16'
    local item = entry.item
    local lines = vim.api.nvim_buf_get_lines(bufnr, done.row - 1, done.row, false)
    local line = lines[1]
    if line == nil then
        return false
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    if cursor[1] ~= done.row then
        return false
    end
    local col = cursor[2]
    if col < #done.word or line:sub(col - #done.word + 1, col) ~= done.word then
        return false
    end
    -- Restore the FETCH-time state: core replaced the typed text
    -- with the accepted word, but the item's edit ranges are written
    -- against the document as it was when the item was fetched --
    -- the word region then held the fetch-time query ('' at a plain
    -- trigger), not the query of the last serve. Restoring the
    -- served query instead would leave text the item's ranges do
    -- not account for, and verbatim ranges (rust-analyzer's empty
    -- insert range at the word start) would duplicate it.
    local fetch_query = done.fetch_query or ''
    vim.api.nvim_buf_set_text(bufnr, done.row - 1, col - #done.word, done.row - 1, col, { fetch_query })
    local restored = vim.api.nvim_buf_get_lines(bufnr, done.row - 1, done.row, false)[1] or ''
    local char_start = to_character(restored, col - #done.word, encoding)
    local main = main_edit(item, done.row, char_start, fetch_query)
    local additional = item.additionalTextEdits or {}
    -- An extmark at the main edit's start tracks where it lands once
    -- the additional edits shift the document; right gravity carries
    -- it past text inserted at the point itself.
    local mrow, mcol = to_byte_position(bufnr, main.range.start, encoding)
    local mark = vim.api.nvim_buf_set_extmark(bufnr, ns, mrow, mcol, { right_gravity = true })
    local edits = {}
    for i, e in ipairs(additional) do
        edits[i] = e
    end
    if item.insertTextFormat == 2 then
        edits[#edits + 1] = { newText = '', range = main.range }
        vim.lsp.util.apply_text_edits(edits, bufnr, encoding)
        local pos = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, mark, {})
        vim.api.nvim_buf_del_extmark(bufnr, ns, mark)
        vim.api.nvim_win_set_cursor(0, { pos[1] + 1, pos[2] })
        vim.snippet.expand(main.newText)
    else
        edits[#edits + 1] = main
        vim.lsp.util.apply_text_edits(edits, bufnr, encoding)
        local pos = vim.api.nvim_buf_get_extmark_by_id(bufnr, ns, mark, {})
        vim.api.nvim_buf_del_extmark(bufnr, ns, mark)
        vim.api.nvim_win_set_cursor(0, { pos[1] + 1, pos[2] })
    end
    if item.additionalTextEdits == nil and item.data ~= nil and client:supports_method('completionItem/resolve', bufnr) then
        local tick = vim.api.nvim_buf_get_changedtick(bufnr)
        client:request('completionItem/resolve', item, function(_, resolved)
            if
                resolved ~= nil
                and resolved.additionalTextEdits ~= nil
                and vim.api.nvim_buf_is_valid(bufnr)
                and vim.api.nvim_buf_get_changedtick(bufnr) == tick
            then
                vim.lsp.util.apply_text_edits(resolved.additionalTextEdits, bufnr, encoding)
            end
        end, bufnr)
    end
    return true
end

return M
