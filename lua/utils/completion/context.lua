-- /qompassai/Diver/lua/utils/completion/context.lua
-- Qompass AI Diver Completion Engine Request Context
--
-- A snapshot of everything a completion decision may look at: buffer,
-- cursor, the word being completed and the line text before it. The
-- snapshot is one line scan, bounded by the line length, so Phase 1
-- takes it fresh per request instead of memoising per changedtick
-- (the plan's scheduler, Phase 2, is where caching belongs).
---@module 'utils.completion.context'

local M = {}

---@param b integer byte value
---@return boolean true for [%w_] bytes
local function is_word_byte(b)
    return (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or b == 95
end

--- The span of the word ending at byte column `col` (0-based, the
--- number of bytes before the cursor) in `line`.
---@param line string
---@param col integer
---@return integer word_start 0-based byte column
---@return string query the word text before the cursor
function M.word_span(line, col)
    local word_start = col
    while word_start > 0 do
        local b = line:byte(word_start)
        if b == nil or not is_word_byte(b) then
            break
        end
        word_start = word_start - 1
    end
    return word_start, line:sub(word_start + 1, col)
end

--- Snapshot the context for `bufnr`'s current window cursor.
---@param bufnr integer
---@param trigger_char string|nil
---@return DiverCompletionContext
function M.snapshot(bufnr, trigger_char)
    local win = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(win)
    local row = cursor[1]
    local col = cursor[2]
    local lines = vim.api.nvim_buf_get_lines(bufnr, row - 1, row, false)
    local line = lines[1] or ''
    local word_start, query = M.word_span(line, col)
    return {
        bufnr = bufnr,
        col = col,
        line_nr = row,
        line_prefix = line:sub(1, word_start),
        query = query,
        tick = vim.api.nvim_buf_get_changedtick(bufnr),
        trigger_char = trigger_char,
        word_start = word_start,
    }
end

return M
