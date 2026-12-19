-- tests/cleanroom/crates.lua
-- Balanced suite for dev.crates: half validation, half adversarial.
-- Run with the FULL config (never -u NONE):
--   nvim --headless -i NONE -u <config>/init.lua -l tests/cleanroom/crates.lua
-- The fetcher is stubbed: this suite never touches the network.
-- Report goes to $CRATES_REPORT (default /tmp/crates_report.txt).
local report_path = os.getenv('CRATES_REPORT') or '/tmp/crates_report.txt'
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

local crates = require('dev.crates')
crates.setup()

local MANIFEST = {
    '[package]',
    'name = "demo"',
    '',
    '[dependencies]',
    'serde = "1.0"',
    'tokio = { version = "1.38", features = ["full", "sync"] }',
    '',
    '[dev-dependencies]',
    'criterion = "0.5"',
    '',
    '[profile.release]',
    'lto = true',
}

-- Validation ------------------------------------------------------------
do
    local entries = crates.parse_manifest(MANIFEST)
    val_check(#entries == 3, 'manifest parse finds exactly the 3 dependencies')
    val_check(entries[1].name == 'serde' and entries[1].req == '1.0', 'plain form parses name and req')
    val_check(
        entries[2].name == 'tokio' and entries[2].req == '1.38' and #entries[2].features == 2,
        'inline-table form parses version and features'
    )
    val_check(entries[3].name == 'criterion' and entries[3].line == 9, 'dev-dependencies are walked with line numbers')
end
val_check(crates.req_matches('^1.0', '1.0.5') == true, 'caret req matches a later 1.x')
val_check(crates.req_matches('~1.2', '1.2.9') == true, 'tilde req matches a later 1.2.x')
val_check(crates.req_matches('1.*', '1.99.0') == true, 'wildcard req matches within the prefix')
val_check(crates.req_matches('>=1.0, <2.0', '1.5.0') == true, 'compound req matches inside the range')
do
    local versions = {
        { num = '1.0.0', yanked = false },
        { num = '1.0.5', yanked = false },
        { num = '2.0.0', yanked = false },
        { num = '2.1.0', yanked = true },
    }
    local info = crates.assess('^1.0', versions)
    val_check(info.latest == '2.0.0', 'assess: latest skips the yanked 2.1.0')
    val_check(info.latest_compatible == '1.0.5', 'assess: latest compatible stays in the caret range')
end
val_check(crates.rewrite_req('^1.0', '2.0.0') == '2.0.0', 'rewrite under caret drops the operator')
val_check(crates.rewrite_req('~1.2', '1.3.0') == '~1.3.0', 'rewrite under tilde keeps the operator')

-- Adversarial -----------------------------------------------------------
adv_check(crates.req_matches('^1.0', '2.0.0') == false, 'caret req refuses the next major')
adv_check(crates.req_matches('^0.2', '0.3.0') == false, 'caret req on 0.2 refuses 0.3 (semver 0.x rule)')
adv_check(crates.req_matches('^0.0.3', '0.0.4') == false, 'caret req on 0.0.3 refuses 0.0.4')
adv_check(crates.req_matches('~1.2', '1.3.0') == false, 'tilde req refuses the next minor')
adv_check(crates.req_matches('1.*', '2.0.0') == false, 'wildcard refuses outside the prefix')
adv_check(crates.req_matches('^1.0', '1.5.0-beta.1') == false, 'prerelease refused when the req names none')
adv_check(crates.req_matches('garbage!!', '1.0.0') == false, 'an unparseable requirement matches nothing')
adv_check(crates.parse_version('not-a-version') == nil, 'an unparseable version parses to nil')
do
    local saved = adv_failed
    adv_check(false, 'planted probe (expected failure)')
    local caught = adv_failed == saved + 1
    adv_failed = saved
    log_lines[#log_lines] = nil
    adv_check(caught, 'positive control: planted false check was recorded as a failure')
end

-- Fetcher-injected render path (no network) ------------------------------
do
    crates._fetcher = function(_, callback)
        callback({
            versions = {
                { num = '1.0.0', yanked = false },
                { num = '1.0.5', yanked = false },
                { num = '2.0.0', yanked = false },
            },
        }, nil)
    end
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, MANIFEST)
    crates.refresh(buf)
    local marks = vim.api.nvim_buf_get_extmarks(buf, vim.api.nvim_create_namespace('diver-crates'), 0, -1, {})
    val_check(#marks >= 1, 'render path places virtual text from injected fetch data')
end

emit(string.format('adversarial: %d passed, %d failed', adv_passed, adv_failed))
emit(string.format('validation: %d passed, %d failed', val_passed, val_failed))
local f = io.open(report_path, 'w')
assert(f ~= nil, 'cannot open report path ' .. report_path)
f:write(table.concat(log_lines, '\n') .. '\n')
f:close()
os.exit((adv_failed == 0 and val_failed == 0) and 0 or 1)
