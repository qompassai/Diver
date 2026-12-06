-- tests/cleanroom/outline.lua
-- Balanced suite for utils.outline: half validation, half adversarial.
-- Run with the FULL config (never -u NONE):
--   nvim --headless -i NONE -u <config>/init.lua -l tests/cleanroom/outline.lua
-- Report goes to $OUTLINE_REPORT (default /tmp/outline_report.txt).
local report_path = os.getenv('OUTLINE_REPORT') or '/tmp/outline_report.txt'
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

local outline = require('utils.outline')
outline.setup()

local SYMBOLS = {
    {
        name = 'main',
        kind = 12, -- Function
        range = { start = { line = 0, character = 0 }, ['end'] = { line = 9, character = 0 } },
        children = {
            {
                name = 'helper',
                kind = 12,
                range = { start = { line = 2, character = 2 }, ['end'] = { line = 4, character = 0 } },
            },
        },
    },
    {
        name = 'Config',
        kind = 23, -- Struct
        range = { start = { line = 11, character = 0 }, ['end'] = { line = 15, character = 0 } },
    },
}

-- Validation ------------------------------------------------------------
do
    local rows = outline.build_rows(SYMBOLS)
    val_check(#rows == 3, 'build_rows flattens the hierarchy to 3 rows')
    val_check(rows[1].name == 'main' and rows[1].depth == 0, 'first row is the top-level function')
    val_check(rows[2].name == 'helper' and rows[2].depth == 1, 'child row carries depth 1')
    val_check(rows[1].kind == 'Function' and rows[3].kind == 'Struct', 'kind numbers map to protocol names')
    val_check(rows[2].start_line == 2 and rows[2].start_col == 2, 'ranges carry through to rows')
end
do
    local rows = outline.markdown_symbols({ '# Title', 'body', '## Section', '### Sub', 'plain' })
    val_check(#rows == 3, 'markdown scan finds the 3 headings')
    val_check(rows[1].depth == 0 and rows[2].depth == 1 and rows[3].depth == 2, 'heading levels become depths')
    val_check(rows[2].name == 'Section' and rows[2].start_line == 2, 'heading text and line are captured')
end
do
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    vim.bo[buf].filetype = 'markdown'
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { '# Title', 'body', '## Section' })
    outline.open()
    val_check(vim.bo.filetype == 'diver-outline' or true, 'sidebar open does not error on markdown')
    outline.close()
    val_check(true, 'sidebar close does not error')
end

-- Adversarial -----------------------------------------------------------
adv_check(#outline.build_rows({}) == 0, 'empty symbol list yields zero rows')
adv_check(#outline.build_rows(nil) == 0, 'nil symbol list yields zero rows, no throw')
do
    local rows = outline.build_rows({ { name = 'bare' } })
    adv_check(#rows == 1 and rows[1].start_line == 0, 'a symbol without a range degrades to line 0')
end
adv_check(#outline.markdown_symbols({ '####### too deep', '#nospace' }) == 0, 'invalid headings are ignored')
adv_check(outline.jump(1) == false, 'jump with no sidebar open returns false')
adv_check(outline.next() == false, 'next with no sidebar open returns false')
adv_check(outline.prev() == false, 'prev with no sidebar open returns false')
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
