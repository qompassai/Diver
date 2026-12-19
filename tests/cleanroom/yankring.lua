-- tests/cleanroom/yankring.lua
-- Balanced suite for utils.yankring: half validation, half adversarial.
-- Run with the FULL config (never -u NONE):
--   nvim --headless -i NONE -u <config>/init.lua -l tests/cleanroom/yankring.lua
-- Report goes to $YANRING_REPORT (default /tmp/yankring_report.txt).
local report_path = os.getenv('YANKRING_REPORT') or '/tmp/yankring_report.txt'
local log_lines = {}
local function emit(line)
    log_lines[#log_lines + 1] = line
end
local adv_passed, adv_failed = 0, 0
local val_passed, val_failed = 0, 0
local function adv_check(cond, msg)
    if cond then
        adv_passed = adv_passed + 1
        emit('ok [A] - ' .. msg)
    else
        adv_failed = adv_failed + 1
        emit('NOT OK [A] - ' .. msg)
    end
end
local function val_check(cond, msg)
    if cond then
        val_passed = val_passed + 1
        emit('ok [V] - ' .. msg)
    else
        val_failed = val_failed + 1
        emit('NOT OK [V] - ' .. msg)
    end
end

local yr = require('utils.yankring')
yr.setup()

local function fresh_buf(lines)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    return buf
end

local function buf_lines(buf)
    return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
end

-- Validation ------------------------------------------------------------
yr.clear()
val_check(yr.push({ 'alpha' }, 'v') == true, 'push charwise entry succeeds')
val_check(yr.push({ 'beta', 'gamma' }, 'V') == true, 'push linewise entry succeeds')
val_check(#yr.ring() == 2 and yr.ring()[1].lines[1] == 'beta', 'ring is head-first, newest at index 1')
do
    local buf = fresh_buf({ 'base' })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    val_check(yr.put_index(1, false) == true, 'put_index linewise succeeds')
    val_check(buf_lines(buf) == 'base\nbeta\ngamma', 'linewise put lands below the cursor line')
end
do
    local buf = fresh_buf({ 'xy' })
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    yr.clear()
    yr.push({ 'OLD' }, 'v')
    yr.push({ 'NEW' }, 'v')
    yr.put_index(1, true)
    val_check(buf_lines(buf) == 'NEWxy', 'charwise put inserts at the cursor')
    val_check(yr.cycle_next() == true, 'cycle_next succeeds after a ring put')
    val_check(buf_lines(buf) == 'OLDxy', 'cycle_next replaces the put with the older entry')
    val_check(yr.cycle_prev() == true, 'cycle_prev succeeds')
    val_check(buf_lines(buf) == 'NEWxy', 'cycle_prev restores the newer entry')
end

-- Adversarial -----------------------------------------------------------
yr.clear()
adv_check(yr.push({}, 'v') == false, 'push of an empty line list is refused')
adv_check(yr.push('not-a-table', 'v') == false, 'push of a non-table is refused')
adv_check(yr.push({ 'x' }, 42) == false, 'push with a non-string regtype is refused')
yr.push({ 'dup' }, 'v')
adv_check(yr.push({ 'dup' }, 'v') == false, 'consecutive duplicate push collapses')
adv_check(yr.put_index(99, false) == false, 'put_index out of range returns false')
adv_check(yr.cycle_next() == false, 'cycle with no armed put returns false')
do
    yr.clear()
    for i = 1, yr.RING_MAX + 5 do
        yr.push({ 'entry-' .. i }, 'v')
    end
    adv_check(#yr.ring() == yr.RING_MAX, 'ring is bounded at RING_MAX')
end
do
    -- Planted-error positive control: a deliberately false check must
    -- be recorded as a failure by this harness, then rolled back.
    local saved = adv_failed
    adv_check(false, 'planted probe (expected failure)')
    local caught = adv_failed == saved + 1
    adv_failed = saved
    log_lines[#log_lines] = nil
    adv_check(caught, 'positive control: planted false check was recorded as a failure')
end

emit(string.format('adversarial: %d passed, %d failed', adv_passed, adv_failed))
emit(string.format('validation: %d passed, %d failed', val_passed, val_failed))
local f = io.open(report_path, 'w')
assert(f ~= nil, 'cannot open report path ' .. report_path)
f:write(table.concat(log_lines, '\n') .. '\n')
f:close()
os.exit((adv_failed == 0 and val_failed == 0) and 0 or 1)
