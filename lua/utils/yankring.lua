-- /qompassai/diver/lua/utils/yankring.lua
-- Qompass AI Yank Ring (Tiger Style)
---@module 'utils.yankring'
--
-- Behavioural clean-room reimplementation of a yank ring: yank history
-- with put cycling, written from the documented behaviour only (no
-- upstream code). Ring entries are captured on TextYankPost, kept in a
-- bounded list, persisted through shada in a global variable, and can
-- be re-put with <C-p>/<C-n> cycling through history after a ring put.
--
-- Contract:
-- - Code surface: M.push / M.put_index / M.cycle_next / M.cycle_prev /
--   M.ring / M.clear are deterministic and inspectable.
-- - Hand surface: :YankRing (picker), :YankRingClear, and the cycle
--   keys installed by M.setup().
-- - Cycling supports charwise and linewise entries; blockwise entries
--   are stored and put, but cycling over a blockwise put is refused
--   with a notification rather than corrupting the buffer.

local M = {}

local api = vim.api

---Highlight lifetime for yank/put feedback, milliseconds.
M.HIGHLIGHT_MS = 300

---Maximum entries kept in the ring.
M.RING_MAX = 100

local ns = api.nvim_create_namespace('diver-yankring')

---Ring entries: { lines = string[], regtype = string }.
local ring = {}

---Last ring put, for cycling:
---{ buf, index, mark, regtype, start_col, start_row }.
local last_put = nil

local setup_done = false

---Join an entry's lines for identity comparison.
---@param entry table
---@return string
local function entry_key(entry)
    return entry.regtype .. '\031' .. table.concat(entry.lines, '\031')
end

---Bounded highlight of a range, cleared on a timer this module owns.
---@param buf integer
---@param start_row integer
---@param start_col integer
---@param end_row integer
---@param end_col integer
local function flash(buf, start_row, start_col, end_row, end_col)
    if not api.nvim_buf_is_valid(buf) then
        return
    end
    -- Bound the range to the buffer: callers derive columns from the
    -- cursor or the put text, and both can name a column past the end
    -- of the line actually in the buffer (an empty line at the cursor,
    -- a put that merged with existing text). An out-of-range end_col
    -- makes nvim_buf_set_extmark throw inside the autocmd.
    local line_count = api.nvim_buf_line_count(buf)
    if start_row < 0 or start_row >= line_count or end_row < start_row or end_row >= line_count then
        return
    end
    local function clamp(row, col)
        local line = api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ''
        return math.max(0, math.min(col, #line))
    end
    start_col = clamp(start_row, start_col)
    end_col = clamp(end_row, end_col)
    if end_row == start_row and end_col < start_col then
        return
    end
    local id = api.nvim_buf_set_extmark(buf, ns, start_row, start_col, {
        end_row = end_row,
        end_col = end_col,
        hl_group = 'IncSearch',
    })
    vim.defer_fn(function()
        if api.nvim_buf_is_valid(buf) then
            pcall(api.nvim_buf_del_extmark, buf, ns, id)
        end
    end, M.HIGHLIGHT_MS)
end

---Persist the ring into a shada-backed global (capitalised name).
local function persist()
    local stored = {}
    for i, entry in ipairs(ring) do
        stored[i] = { lines = entry.lines, regtype = entry.regtype }
    end
    vim.g.YankRingHistory = stored
end

---Restore the ring from the shada-backed global, validating shape.
local function restore()
    local stored = vim.g.YankRingHistory
    if type(stored) ~= 'table' then
        return
    end
    ring = {}
    for _, entry in ipairs(stored) do
        if type(entry) == 'table' and type(entry.lines) == 'table' and type(entry.regtype) == 'string' then
            ring[#ring + 1] = { lines = entry.lines, regtype = entry.regtype }
            if #ring >= M.RING_MAX then
                break
            end
        end
    end
end

---Insert an entry at an exact position; returns the put's mark id.
---@param buf integer
---@param entry table
---@param row integer 0-based line
---@param col integer 0-based byte column (charwise insertion point)
---@return integer mark
local function insert_entry(buf, entry, row, col)
    if entry.regtype == 'V' then
        api.nvim_buf_set_lines(buf, row, row, false, entry.lines)
        return api.nvim_buf_set_extmark(buf, ns, row, 0, {
            end_row = row + #entry.lines - 1,
            end_col = #(entry.lines[#entry.lines] or ''),
        })
    end
    api.nvim_buf_set_text(buf, row, col, row, col, entry.lines)
    local end_row = row + #entry.lines - 1
    local end_col = #entry.lines == 1 and (col + #entry.lines[1]) or #(entry.lines[#entry.lines] or '')
    return api.nvim_buf_set_extmark(buf, ns, row, col, {
        end_row = end_row,
        end_col = end_col,
    })
end

---Delete the region the last ring put wrote; returns its start.
---@return integer|nil start_row, integer|nil start_col
local function delete_last_put()
    if last_put == nil or not api.nvim_buf_is_valid(last_put.buf) then
        return nil, nil
    end
    local buf = last_put.buf
    local pos = api.nvim_buf_get_extmark_by_id(buf, ns, last_put.mark, { details = true })
    if #pos == 0 then
        return nil, nil
    end
    local start_row, start_col = pos[1], pos[2]
    local details = pos[3] or {}
    local end_row = details.end_row or start_row
    local end_col = details.end_col or start_col
    if last_put.regtype == 'V' then
        api.nvim_buf_set_lines(buf, start_row, end_row + 1, false, {})
    else
        api.nvim_buf_set_text(buf, start_row, start_col, end_row, end_col, {})
    end
    api.nvim_buf_del_extmark(buf, ns, last_put.mark)
    return start_row, start_col
end

---Clear the ring and any pending cycle state.
function M.clear()
    ring = {}
    last_put = nil
    persist()
end

---Cycle the last ring put to the neighbouring history entry.
---@param delta integer +1 older, -1 newer
---@return boolean ok
function M.cycle(delta)
    if last_put == nil then
        vim.notify('YankRing: nothing to cycle (put from the ring first)', vim.log.levels.WARN)
        return false
    end
    if last_put.regtype ~= 'v' and last_put.regtype ~= 'V' then
        vim.notify('YankRing: cycling is not supported for blockwise puts', vim.log.levels.WARN)
        return false
    end
    local index = last_put.index + delta
    if index < 1 or index > #ring then
        return false
    end
    local buf = last_put.buf
    local start_row, start_col = delete_last_put()
    if start_row == nil or start_col == nil then
        return false
    end
    local entry = ring[index]
    local mark = insert_entry(buf, entry, start_row, entry.regtype == 'V' and 0 or start_col)
    last_put = { buf = buf, index = index, mark = mark, regtype = entry.regtype }
    return true
end

---Cycle to the next older ring entry after a ring put.
---@return boolean ok
function M.cycle_next()
    return M.cycle(1)
end

---Cycle to the next newer ring entry after a ring put.
---@return boolean ok
function M.cycle_prev()
    return M.cycle(-1)
end

---Open the history picker (vim.ui.select) and put the chosen entry.
function M.history()
    if #ring == 0 then
        vim.notify('YankRing: history is empty', vim.log.levels.WARN)
        return
    end
    local labels = {}
    for i, entry in ipairs(ring) do
        local first = entry.lines[1] or ''
        labels[i] = string.format('%d: %s%s', i, first:sub(1, 60), #entry.lines > 1 and ' …' or '')
    end
    vim.ui.select(labels, { prompt = 'YankRing history' }, function(_, idx)
        if idx ~= nil then
            M.put_index(idx, false)
        end
    end)
end

---Push an entry onto the ring head; consecutive duplicates collapse.
---@param lines string[]
---@param regtype string 'v', 'V', or a blockwise type
---@return boolean pushed
function M.push(lines, regtype)
    if type(lines) ~= 'table' or #lines == 0 or type(regtype) ~= 'string' then
        return false
    end
    local entry = { lines = vim.deepcopy(lines), regtype = regtype }
    if #ring > 0 and entry_key(ring[1]) == entry_key(entry) then
        return false
    end
    table.insert(ring, 1, entry)
    while #ring > M.RING_MAX do
        table.remove(ring)
    end
    persist()
    return true
end

---Put ring entry `index` at the cursor and arm cycling.
---@param index integer 1-based ring index
---@param before boolean put before the cursor (P semantics)
---@return boolean ok
function M.put_index(index, before)
    local entry = ring[index]
    if entry == nil then
        return false
    end
    local buf = api.nvim_get_current_buf()
    local cursor = api.nvim_win_get_cursor(0)
    local row = cursor[1] - 1
    if entry.regtype == 'V' then
        local at = before and row or (row + 1)
        local mark = insert_entry(buf, entry, at, 0)
        last_put = { buf = buf, index = index, mark = mark, regtype = 'V' }
        flash(buf, at, 0, at + #entry.lines - 1, #(entry.lines[#entry.lines] or ''))
        return true
    end
    if entry.regtype ~= 'v' then
        -- Blockwise: delegate the geometry to nvim_put; cycling is
        -- refused for these entries (see M.cycle).
        api.nvim_put(entry.lines, 'b', not before, false)
        local pos = api.nvim_win_get_cursor(0)
        local mark = api.nvim_buf_set_extmark(buf, ns, pos[1] - 1, pos[2], {})
        last_put = { buf = buf, index = index, mark = mark, regtype = entry.regtype }
        return true
    end
    local line = api.nvim_get_current_line()
    local col = before and cursor[2] or math.min(cursor[2] + 1, #line)
    local mark = insert_entry(buf, entry, row, col)
    last_put = { buf = buf, index = index, mark = mark, regtype = 'v' }
    return true
end

---Return a copy of the ring (head first).
---@return table[]
function M.ring()
    return vim.deepcopy(ring)
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    restore()
    local group = api.nvim_create_augroup('DiverYankRing', { clear = true })
    api.nvim_create_autocmd('TextYankPost', {
        group = group,
        callback = function()
            local event = vim.v.event
            if event.operator ~= 'y' then
                return
            end
            if M.push(event.regcontents, event.regtype) then
                local buf = api.nvim_get_current_buf()
                local cursor = api.nvim_win_get_cursor(0)
                flash(buf, cursor[1] - 1, cursor[2], cursor[1] - 1, cursor[2] + 1)
            end
        end,
    })
    api.nvim_create_user_command('YankRing', function()
        M.history()
    end, { desc = 'Pick a yank from the ring history and put it' })
    api.nvim_create_user_command('YankRingClear', function()
        M.clear()
    end, { desc = 'Clear the yank ring history' })
    vim.keymap.set('n', '<C-p>', function()
        M.cycle_next()
    end, { desc = 'Yank ring: cycle put to older entry' })
    vim.keymap.set('n', '<C-n>', function()
        M.cycle_prev()
    end, { desc = 'Yank ring: cycle put to newer entry' })
end

return M
