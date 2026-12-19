-- /qompassai/diver/lua/utils/autopairs.lua
-- Qompass AI Autopairs (Tiger Style)
---@module 'utils.autopairs'
--
-- Behavioural clean-room reimplementation of insert-mode autopairing,
-- written from the documented behaviour only (no upstream code):
-- closing-pair insertion, type-over of an existing closer, pair-aware
-- <BS> and <CR>, per-filetype rules, and suppression inside strings and
-- comments (treesitter node at the cursor, fresh parse — the cached
-- tree lags buffer edits, so this module parses fresh).
--
-- Scope: the core keystroke mechanism. The upstream rules-engine tail
-- (regex endpair replacement, abbreviations, FastWrap) is explicitly
-- out of scope per the clean-room review.
--
-- Contract:
-- - Code surface: M.press_* functions return the exact key sequence to
--   feed, so behaviour is deterministic and testable headlessly.
-- - Hand surface: insert-mode expr mappings installed by M.setup(),
--   :AutopairsToggle for the current buffer.

local M = {}

local api = vim.api

---Default pair table: opener -> closer. Quotes pair with themselves.
M.PAIRS = {
    ['('] = ')',
    ['['] = ']',
    ['{'] = '}',
    ['"'] = '"',
    ["'"] = "'",
    ['`'] = '`',
}

---Next-character classes that suppress pair insertion after an opener.
M.SUPPRESS_NEXT = '[%w%)%]%}%\'"%`]'

local setup_done = false

---Per-buffer disable flags, keyed by buffer number.
local disabled = {}

---Character before and after the cursor on the current line.
---@return string before, string after
local function neighbours()
    local cursor = api.nvim_win_get_cursor(0)
    local line = api.nvim_get_current_line()
    local col = cursor[2]
    local before = col > 0 and line:sub(col, col) or ''
    local after = line:sub(col + 1, col + 1)
    return before, after
end

---True when the cursor sits inside a string or comment node.
---Parses fresh: vim.treesitter.get_node() serves a tree that can lag
---the buffer edit that triggered this keystroke.
---@return boolean
local function in_string_or_comment()
    local buf = api.nvim_get_current_buf()
    local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
    if lang == nil then
        return false
    end
    local ok, parser = pcall(vim.treesitter.get_parser, buf, lang)
    if not ok or parser == nil then
        return false
    end
    local tree = parser:parse()[1]
    if tree == nil then
        return false
    end
    local cursor = api.nvim_win_get_cursor(0)
    local node = tree:root():named_descendant_for_range(cursor[1] - 1, cursor[2], cursor[1] - 1, cursor[2])
    while node ~= nil do
        local kind = node:type()
        if kind:find('string', 1, true) ~= nil or kind:find('comment', 1, true) ~= nil then
            return true
        end
        node = node:parent()
    end
    return false
end

---True when autopairs is active for the current buffer.
---@return boolean
function M.enabled()
    return not disabled[api.nvim_get_current_buf()]
end

---Keys for pressing an opener or quote character.
---@param char string the typed character
---@return string keys to feed
function M.press_open(char)
    local closer = M.PAIRS[char]
    if closer == nil or not M.enabled() then
        return char
    end
    local _, after = neighbours()
    if char == closer then
        -- Quote: type over an identical quote, suppress inside strings.
        if after == char then
            return '<Right>'
        end
        if in_string_or_comment() then
            return char
        end
    end
    if after:match(M.SUPPRESS_NEXT) ~= nil then
        return char
    end
    if in_string_or_comment() and char ~= closer then
        return char
    end
    return char .. closer .. '<Left>'
end

---Keys for pressing a closer character: type over when it matches.
---@param char string the typed character
---@return string keys to feed
function M.press_close(char)
    if not M.enabled() then
        return char
    end
    local _, after = neighbours()
    if after == char then
        return '<Right>'
    end
    return char
end

---Keys for <BS>: delete both halves when the cursor sits in a pair.
---@return string keys to feed
function M.press_backspace()
    if not M.enabled() then
        return '<BS>'
    end
    local before, after = neighbours()
    if M.PAIRS[before] ~= nil and M.PAIRS[before] == after then
        return '<BS><Del>'
    end
    return '<BS>'
end

---Keys for <CR>: expand a pair onto three lines, else a plain enter.
---Indentation is left to the buffer's own indent rules via <CR> on
---the middle line.
---@return string keys to feed
function M.press_enter()
    if not M.enabled() then
        return '<CR>'
    end
    local before, after = neighbours()
    if M.PAIRS[before] ~= nil and M.PAIRS[before] == after then
        return '<CR><CR><Up><End>'
    end
    return '<CR>'
end

---Keys to append after a completion confirm for callable items.
---This is the code surface for the blink.cmp confirm hook: blink's
---confirmed-item callback on diver's pinned version is verified by
---hand at landing time (see the programme record); the decision logic
---itself lives here so it is testable without the completion engine.
---@param kind string completion item kind ('Function', 'Method', ...)
---@return string keys to feed ('' when no parens should be inserted)
function M.confirm_keys(kind)
    if kind ~= 'Function' and kind ~= 'Method' then
        return ''
    end
    local _, after = neighbours()
    if after == '(' then
        return ''
    end
    return '()<Left>'
end

---Toggle autopairs for the current buffer.
function M.toggle()
    local buf = api.nvim_get_current_buf()
    disabled[buf] = not disabled[buf]
    vim.notify('Autopairs ' .. (disabled[buf] and 'disabled' or 'enabled') .. ' for this buffer')
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    local opts = { expr = true, replace_keycodes = true }
    for opener, closer in pairs(M.PAIRS) do
        if opener == closer then
            vim.keymap.set('i', opener, function()
                return M.press_open(opener)
            end, opts)
        else
            vim.keymap.set('i', opener, function()
                return M.press_open(opener)
            end, opts)
            vim.keymap.set('i', closer, function()
                return M.press_close(closer)
            end, opts)
        end
    end
    vim.keymap.set('i', '<BS>', function()
        return M.press_backspace()
    end, opts)
    vim.keymap.set('i', '<CR>', function()
        return M.press_enter()
    end, opts)
    api.nvim_create_user_command('AutopairsToggle', function()
        M.toggle()
    end, { desc = 'Toggle autopairs for the current buffer' })
end

return M
