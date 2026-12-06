-- tests/cleanroom/cmake.lua
-- Balanced suite for dev.cmake: half validation, half adversarial.
-- Run with the FULL config (never -u NONE):
--   nvim --headless -i NONE -u <config>/init.lua -l tests/cleanroom/cmake.lua
-- The runner is stubbed: no cmake binary is ever spawned by this suite.
-- Report goes to $CMAKE_REPORT (default /tmp/cmake_report.txt).
local report_path = os.getenv('CMAKE_REPORT') or '/tmp/cmake_report.txt'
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

local cmake = require('dev.cmake')
cmake.setup()

local PRESETS = [[{
  "version": 3,
  "configurePresets": [
    { "name": "dev", "generator": "Ninja" },
    { "name": "hidden-one", "hidden": true }
  ],
  "buildPresets": [ { "name": "dev", "configurePreset": "dev" } ],
  "testPresets": [ { "name": "dev", "configurePreset": "dev" } ]
}]]

local CODEMODEL = {
    configurations = {
        {
            targets = {
                { name = 'app', type = 'EXECUTABLE', artifacts = { { path = 'app' } } },
                { name = 'core', type = 'STATIC_LIBRARY', artifacts = { { path = 'libcore.a' } } },
            },
        },
    },
}

-- Validation ------------------------------------------------------------
do
    local presets = cmake.parse_presets(PRESETS)
    val_check(presets ~= nil and #presets.configure == 1, 'presets: visible configure presets parsed')
    val_check(presets ~= nil and presets.configure[1] == 'dev', 'presets: hidden preset is excluded')
    val_check(presets ~= nil and #presets.build == 1 and #presets.test == 1, 'presets: build and test kinds parsed')
end
do
    local targets = cmake.parse_codemodel(CODEMODEL)
    val_check(#targets == 2, 'codemodel: both targets extracted')
    val_check(targets[1].name == 'app' and targets[1].type == 'EXECUTABLE', 'codemodel: target name and type')
    val_check(targets[1].artifacts[1] == 'app', 'codemodel: artifact path extracted')
end
do
    local diags = cmake.parse_diagnostics({ 'src/main.c:10:5: error: boom', 'noise line' })
    val_check(#diags == 1 and diags[1].type == 'E' and diags[1].lnum == 10, 'diagnostics: gcc line becomes a quickfix entry')
end
do
    cmake._runner = function(_, _, callback)
        callback(0, { '  Test #1: unit', '  Test #2: integration', 'Total Tests: 2' })
    end
    local got = nil
    cmake.test_names('/tmp/nonexistent-project', function(names)
        got = names
    end)
    val_check(got ~= nil and #got == 2 and got[1] == 'unit', 'ctest -N output parses to test names via injected runner')
end
do
    local st = cmake.state('/tmp/some-project')
    val_check(st.build_dir == '/tmp/some-project/build', 'state: default build dir is <root>/build')
    val_check(cmake.state('/tmp/some-project') == st, 'state: per-project table is stable')
end

-- Adversarial -----------------------------------------------------------
do
    local presets, err = cmake.parse_presets('{not json')
    adv_check(presets == nil and err ~= nil, 'presets: invalid JSON returns nil plus an error')
end
adv_check(cmake.parse_presets(42) == nil, 'presets: non-string input is refused')
adv_check(#cmake.parse_codemodel({}) == 0, 'codemodel: empty table yields zero targets')
adv_check(#cmake.parse_codemodel(nil) == 0, 'codemodel: nil yields zero targets, no throw')
adv_check(#cmake.parse_diagnostics({}) == 0, 'diagnostics: no lines yields no entries')
adv_check(#cmake.parse_diagnostics({ 'no colons here' }) == 0, 'diagnostics: non-matching lines are skipped')
adv_check(cmake.executable_for('/tmp/never-configured', 'app') == nil, 'executable_for on an unconfigured project is nil')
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
