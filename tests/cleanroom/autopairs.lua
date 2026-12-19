-- tests/cleanroom/autopairs.lua
-- Balanced suite for utils.autopairs: half validation, half adversarial.
-- Run with the FULL config (never -u NONE):
--   nvim --headless -i NONE -u <config>/init.lua -l tests/cleanroom/autopairs.lua
-- Report goes to $AUTOPAIRS_REPORT (default /tmp/autopairs_report.txt).
local report_path = os.getenv('AUTOPAIRS_REPORT') or '/tmp/autopairs_report.txt'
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

local ap = require('utils.autopairs')
ap.setup()

---Set the current buffer to one line and place the cursor (1-based col
---is converted to the 0-based byte col nvim uses).
local function set_line(text, col0)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
    vim.api.nvim_win_set_cursor(0, { 1, col0 })
    return buf
end

---Drive a keystroke through the real insert-mode mapping, synchronously.
---nvim_feedkeys cannot be used here: in a `-l` script its queued input is
---not consumed before the next statement runs (probed 2026-12-06: the fed
---key never lands, and queued keys flush late into later checks), while
---`:normal` (remapping form) executes the same expr mapping in-process.
local function feed_insert(keys)
    vim.cmd('normal i' .. keys .. vim.api.nvim_replace_termcodes('<Esc>', true, false, true))
end

-- Validation ------------------------------------------------------------
set_line('', 0)
val_check(ap.press_open('(') == '()<Left>', 'opener at end of line inserts the pair')
set_line('foo', 0)
val_check(ap.press_open('(') == '(', 'opener before a word character is not paired')
set_line('()', 1)
val_check(ap.press_close(')') == '<Right>', 'closer types over an existing closer')
set_line('()', 1)
val_check(ap.press_backspace() == '<BS><Del>', 'backspace inside a pair deletes both halves')
set_line('()', 1)
val_check(ap.press_enter() == '<CR><CR><Up><End>', 'enter inside a pair expands to three lines')
set_line('x', 1)
val_check(ap.confirm_keys('Function') == '()<Left>', 'function confirm appends parens')
set_line('x', 1)
val_check(ap.confirm_keys('Variable') == '', 'variable confirm appends nothing')
do
    local buf = set_line('', 0)
    feed_insert('(')
    local line = vim.api.nvim_buf_get_lines(buf, 0, -1, false)[1]
    val_check(line == '()', 'end-to-end: typing ( in insert mode yields ()')
end

-- Adversarial -----------------------------------------------------------
set_line('ab', 1)
adv_check(ap.press_open(')') == ')', 'a closer typed as an opener passes through unpaired')
set_line('"', 0)
adv_check(ap.press_open('"') == '<Right>', 'quote types over an identical following quote')
set_line('x(', 2)
adv_check(ap.press_open('(') == '()<Left>' or ap.press_open('(') == '(', 'opener after ( behaves deterministically')
set_line('()', 0)
adv_check(ap.press_backspace() == '<BS>', 'backspace outside a pair stays a plain backspace')
set_line('ab', 1)
adv_check(ap.press_enter() == '<CR>', 'enter outside a pair stays a plain enter')
do
    local buf = set_line('()', 1)
    ap.toggle()
    adv_check(ap.press_open('(') == '(', 'disabled buffer: opener is not paired')
    adv_check(ap.press_backspace() == '<BS>', 'disabled buffer: backspace is plain')
    ap.toggle()
    local _ = buf
end
do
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
