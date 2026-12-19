-- /qompassai/diver/lua/utils/outline.lua
-- Qompass AI Outline Sidebar (Tiger Style)
---@module 'utils.outline'
--
-- Behavioural clean-room reimplementation of a persistent code-outline
-- sidebar, written from the documented behaviour only (no upstream
-- code). Diver already had the picker half of this capability three
-- ways (fzf-lua document symbols, :LspDocumentSymbols, neo-tree); this
-- module is the missing half: a sidebar window that stays open, renders
-- the symbol tree hierarchically, syncs with the cursor, and navigates.
--
-- Backends: LSP `textDocument/documentSymbol` first (the data diver
-- already requests), markdown heading scan for markdown buffers (no
-- treesitter needed). Per-language treesitter backends are out of
-- scope for the core, per the clean-room review.
--
-- Contract:
-- - Code surface: M.build_rows and M.markdown_symbols are pure;
--   M.open / M.jump / M.next / M.prev are deterministic commands.
-- - Hand surface: :Outline, :OutlineNext, :OutlinePrev, <CR> to jump.

local M = {}

local api = vim.api

---Sidebar width in columns.
M.WIDTH = 32

---Cursor-sync debounce, milliseconds.
M.SYNC_MS = 120

---LSP SymbolKind names (protocol numbering, 1-based).
M.KIND_NAMES = {
    'File', 'Module', 'Namespace', 'Package', 'Class', 'Method', 'Property',
    'Field', 'Constructor', 'Enum', 'Interface', 'Function', 'Variable',
    'Constant', 'String', 'Number', 'Boolean', 'Array', 'Object', 'Key',
    'Null', 'EnumMember', 'Struct', 'Event', 'Operator', 'TypeParameter',
}

local ns = api.nvim_create_namespace('diver-outline')

---State: { src_buf, out_buf, out_win, rows, sync_timer }.
local state = nil

local setup_done = false

---Flatten hierarchical DocumentSymbol[] into render rows.
---Row: { depth, name, kind, start_line, start_col, end_line } with
---0-based lines/cols, in document order.
---@param symbols table[]
---@param depth? integer
---@param rows? table[]
---@return table[] rows
function M.build_rows(symbols, depth, rows)
    depth = depth or 0
    rows = rows or {}
    for _, sym in ipairs(symbols or {}) do
        local range = sym.range or (sym.location and sym.location.range) or {}
        local start = range.start or {}
        local finish = range['end'] or {}
        rows[#rows + 1] = {
            depth = depth,
            name = sym.name or '?',
            kind = M.KIND_NAMES[sym.kind or 0] or 'Unknown',
            start_line = start.line or 0,
            start_col = start.character or 0,
            end_line = finish.line or (start.line or 0),
        }
        if type(sym.children) == 'table' then
            M.build_rows(sym.children, depth + 1, rows)
        end
    end
    return rows
end

---Symbol rows for a markdown buffer: ATX headings by level.
---@param lines string[]
---@return table[] rows
function M.markdown_symbols(lines)
    local rows = {}
    for lno, line in ipairs(lines) do
        local hashes, text = line:match('^(#+)%s+(.+)$')
        if hashes ~= nil and #hashes <= 6 then
            rows[#rows + 1] = {
                depth = #hashes - 1,
                name = text,
                kind = 'String',
                start_line = lno - 1,
                start_col = 0,
                end_line = lno - 1,
            }
        end
    end
    return rows
end

---Render rows into the sidebar buffer.
local function render()
    if state == nil or not api.nvim_buf_is_valid(state.out_buf) then
        return
    end
    local lines = {}
    for i, row in ipairs(state.rows) do
        lines[i] = string.rep('  ', row.depth) .. row.name
    end
    vim.bo[state.out_buf].modifiable = true
    api.nvim_buf_set_lines(state.out_buf, 0, -1, false, lines)
    vim.bo[state.out_buf].modifiable = false
end

---Highlight the sidebar row owning the source cursor position.
local function sync_cursor()
    if state == nil or not api.nvim_buf_is_valid(state.out_buf) then
        return
    end
    if api.nvim_get_current_buf() ~= state.src_buf then
        return
    end
    local line = api.nvim_win_get_cursor(0)[1] - 1
    local best = nil
    for i, row in ipairs(state.rows) do
        if row.start_line <= line and line <= row.end_line then
            if best == nil or row.start_line >= state.rows[best].start_line then
                best = i
            end
        end
    end
    api.nvim_buf_clear_namespace(state.out_buf, ns, 0, -1)
    if best ~= nil then
        api.nvim_buf_set_extmark(state.out_buf, ns, best - 1, 0, {
            end_row = best,
            hl_group = 'CursorLine',
            hl_eol = true,
        })
        if api.nvim_win_is_valid(state.out_win) then
            pcall(api.nvim_win_set_cursor, state.out_win, { best, 0 })
        end
    end
end

---Jump from a sidebar row to its symbol in the source window.
---@param row_index integer
---@return boolean ok
function M.jump(row_index)
    if state == nil then
        return false
    end
    local row = state.rows[row_index]
    if row == nil then
        return false
    end
    local wins = vim.fn.win_findbuf(state.src_buf)
    if #wins == 0 then
        return false
    end
    api.nvim_set_current_win(wins[1])
    api.nvim_win_set_cursor(wins[1], { row.start_line + 1, row.start_col })
    return true
end

---Move the source cursor to the next/previous symbol.
---@param delta integer +1 or -1
---@return boolean ok
function M.step(delta)
    if state == nil or api.nvim_get_current_buf() ~= state.src_buf then
        return false
    end
    local line = api.nvim_win_get_cursor(0)[1] - 1
    local target = nil
    if delta > 0 then
        for _, row in ipairs(state.rows) do
            if row.start_line > line then
                target = row
                break
            end
        end
    else
        for i = #state.rows, 1, -1 do
            if state.rows[i].start_line < line then
                target = state.rows[i]
                break
            end
        end
    end
    if target == nil then
        return false
    end
    api.nvim_win_set_cursor(0, { target.start_line + 1, target.start_col })
    return true
end

---Next symbol after the cursor.
---@return boolean ok
function M.next()
    return M.step(1)
end

---Previous symbol before the cursor.
---@return boolean ok
function M.prev()
    return M.step(-1)
end

---Close the sidebar and release its timer.
function M.close()
    if state == nil then
        return
    end
    if state.sync_timer ~= nil then
        state.sync_timer:stop()
        state.sync_timer:close()
    end
    if api.nvim_win_is_valid(state.out_win) then
        api.nvim_win_close(state.out_win, true)
    end
    state = nil
end

---Open the sidebar for the current buffer and fetch its symbols.
function M.open()
    local src_buf = api.nvim_get_current_buf()
    if state ~= nil and state.src_buf == src_buf then
        return
    end
    M.close()
    local out_buf = api.nvim_create_buf(false, true)
    vim.bo[out_buf].filetype = 'diver-outline'
    api.nvim_open_win(out_buf, false, {
        split = 'right',
        width = M.WIDTH,
        win = 0,
    })
    local out_win = vim.fn.bufwinid(out_buf)
    state = {
        src_buf = src_buf,
        out_buf = out_buf,
        out_win = out_win,
        rows = {},
        sync_timer = nil,
    }
    api.nvim_buf_set_keymap(out_buf, 'n', '<CR>', '', {
        callback = function()
            M.jump(api.nvim_win_get_cursor(0)[1])
        end,
        desc = 'Outline: jump to symbol',
    })
    api.nvim_buf_set_keymap(out_buf, 'n', 'q', '', {
        callback = function()
            M.close()
        end,
        desc = 'Outline: close',
    })
    if vim.bo[src_buf].filetype == 'markdown' then
        state.rows = M.markdown_symbols(api.nvim_buf_get_lines(src_buf, 0, -1, false))
        render()
        return
    end
    local params = { textDocument = vim.lsp.util.make_text_document_params(src_buf) }
    vim.lsp.buf_request(src_buf, 'textDocument/documentSymbol', params, function(err, result)
        if err ~= nil or type(result) ~= 'table' or state == nil then
            return
        end
        -- Hierarchical DocumentSymbol[] carry `range`; flat SymbolInformation
        -- carries `location`. build_rows handles both shapes.
        state.rows = M.build_rows(result)
        render()
    end)
end

---Toggle the sidebar.
function M.toggle()
    if state ~= nil then
        M.close()
    else
        M.open()
    end
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    api.nvim_create_user_command('Outline', function()
        M.toggle()
    end, { desc = 'Toggle the outline sidebar' })
    api.nvim_create_user_command('OutlineNext', function()
        M.next()
    end, { desc = 'Jump to the next symbol' })
    api.nvim_create_user_command('OutlinePrev', function()
        M.prev()
    end, { desc = 'Jump to the previous symbol' })
    local group = api.nvim_create_augroup('DiverOutline', { clear = true })
    api.nvim_create_autocmd('CursorMoved', {
        group = group,
        callback = function()
            if state == nil then
                return
            end
            if state.sync_timer ~= nil then
                state.sync_timer:stop()
            else
                state.sync_timer = vim.uv.new_timer()
            end
            if state.sync_timer ~= nil then
                state.sync_timer:start(M.SYNC_MS, 0, vim.schedule_wrap(sync_cursor))
            end
        end,
    })
end

return M
