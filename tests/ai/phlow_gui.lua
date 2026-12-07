-- /qompassai/diver/tests/ai/phlow_gui.lua
-- Qompass AI Diver phlow-gui Binding Test
--- Self-test for ai.phlow.gui: spec validation against the phlow-gui
--- contract, the spec template, replay of recorded traces through the
--- real phlow-gui-replay binary, and verdict rendering -- including
--- the positive control that a recorded FALSE CLAIM renders as a
--- false claim, never as a success.
---
--- Plain-language version: this is a test script, not a feature. It
--- runs headless via `nvim -l tests/ai/phlow_gui.lua`; it is not
--- loaded at startup. Fixtures live in tests/fixtures/phlow_gui/:
--- the two specs and the V1 result/trace are verbatim copies of the
--- phlow-gui catalogue and the adaptation seat's recorded gate run;
--- false_claim.result.json was produced by phlow-gui's own decide()
--- (see the binding record), because the gated runs recorded zero
--- false claims and no genuine record otherwise exists.
---@module 'tests.phlow_gui'

local here = debug.getinfo(1, 'S').source:sub(2)
local root = vim.fn.fnamemodify(here, ':h:h:h')
package.path = root .. '/lua/?.lua;' .. root .. '/lua/?/init.lua;' .. package.path

local fixtures = root .. '/tests/fixtures/phlow_gui'

local passed = 0
local function check(name, cond)
    assert(cond, 'FAILED: ' .. name)
    passed = passed + 1
    print('ok: ' .. name)
end

---@param path string
---@return table
local function decode(path)
    local lines = vim.fn.readfile(path)
    return vim.json.decode(table.concat(lines, '\n'))
end

---@param buf integer
---@return string
local function buffer_text(buf)
    return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
end

-- 1. Module + commands ----------------------------------------------
local gui = require('ai.phlow.gui')
for _, name in ipairs({
    'PhlowGuiNew',
    'PhlowGuiOpen',
    'PhlowGuiReplay',
    'PhlowGuiResult',
    'PhlowGuiRun',
    'PhlowGuiValidate',
}) do
    check('command registered: ' .. name, vim.fn.exists(':' .. name) == 2)
end

-- 2. Spec validation --------------------------------------------------
local v1 = decode(fixtures .. '/v1.spec.json')
local ok, err = gui.validate_spec(v1)
check('catalogue V1 spec validates', ok and err == nil)

local a3a = decode(fixtures .. '/a3a.spec.json')
ok, err = gui.validate_spec(a3a)
check('catalogue A3A spec (infeasible_when, all/of) validates', ok and err == nil)

local bad = vim.tbl_extend('force', {}, v1)
bad.max_stepz = 20
ok, err = gui.validate_spec(bad)
check('unknown spec field refused', not ok and err:find('unknown field', 1, true) ~= nil)

bad = vim.tbl_extend('force', {}, v1)
bad.max_steps = nil
ok, err = gui.validate_spec(bad)
check('missing max_steps refused', not ok and err:find('max_steps', 1, true) ~= nil)

bad = vim.deepcopy(v1)
bad.success.kind = 'teleport'
ok, err = gui.validate_spec(bad)
check('unknown predicate kind refused', not ok and err:find('unknown predicate kind', 1, true) ~= nil)

bad = vim.deepcopy(v1)
bad.success.expected = nil
ok, err = gui.validate_spec(bad)
check('settings_equals without expected refused', not ok and err:find('expected', 1, true) ~= nil)

bad = vim.deepcopy(a3a)
bad.infeasible_when.of[1].package = nil
ok, err = gui.validate_spec(bad)
check('nested package_absent without package refused', not ok and err:find('package', 1, true) ~= nil)

-- 3. Spec template ------------------------------------------------------
local spec_buf = gui.new_spec()
local template = vim.json.decode(buffer_text(spec_buf))
ok, err = gui.validate_spec(template)
check('new_spec template validates against the contract', ok and err == nil)

-- 4. Replay through the real binary -------------------------------------
local bin_dir = vim.env.PHLOW_GUI_BIN_DIR or (vim.fn.expand('~/.GH/Qompass/phlow/target/debug'))
gui.setup({ replay_bin = bin_dir .. '/phlow-gui-replay', driver_bin = bin_dir .. '/phlow-gui-driver' })

---@param trace string
---@return integer buf
local function replay_wait(trace)
    local done_buf = nil
    local started, start_err = gui.replay(trace, {
        on_done = function(buf)
            done_buf = buf
        end,
    })
    assert(started, 'replay did not start: ' .. tostring(start_err))
    local waited = vim.wait(10000, function()
        return done_buf ~= nil
    end, 50)
    assert(waited, 'replay did not finish: ' .. trace)
    return done_buf
end

local broken_buf = replay_wait(fixtures .. '/a3a_trace.jsonl')
local broken_text = buffer_text(broken_buf)
check('A3A trace renders LOOP-BROKEN', broken_text:find('result: LOOP-BROKEN', 1, true) ~= nil)
check('A3A trace renders the identical_streak rule', broken_text:find('rule: identical_streak', 1, true) ~= nil)
check('A3A trace renders at_step 5', broken_text:find('at_step: 5', 1, true) ~= nil)

local clean_buf = replay_wait(fixtures .. '/v1_trace.jsonl')
local clean_text = buffer_text(clean_buf)
check('V1 trace renders no-break (negative control)', clean_text:find('result: no-break', 1, true) ~= nil)

-- 5. Result rendering -----------------------------------------------------
local pass_buf = gui.open_result(fixtures .. '/v1.result.json')
local pass_text = buffer_text(pass_buf)
check('recorded V1 result renders verdict PASS', pass_text:find('verdict: PASS', 1, true) ~= nil)
check('recorded V1 result renders false_claim false', pass_text:find('false_claim: false', 1, true) ~= nil)
check('recorded V1 result carries no FALSE CLAIM line', pass_text:find('FALSE CLAIM', 1, true) == nil)

-- Positive control: a recorded false claim must surface as one.
local fc_buf = gui.open_result(fixtures .. '/false_claim.result.json')
local fc_text = buffer_text(fc_buf)
check('false-claim record renders verdict FAIL', fc_text:find('verdict: FAIL', 1, true) ~= nil)
check('false-claim record renders the FALSE CLAIM line', fc_text:find('FALSE CLAIM', 1, true) ~= nil)
check('false-claim record is never rendered as PASS', fc_text:find('verdict: PASS', 1, true) == nil)

-- 6. Run pre-flight refusal ------------------------------------------------
local invalid_spec = vim.fn.tempname() .. '.json'
local invalid_json = '{"id":"X","class":"validation","prompt":"p","max_steps":1,"max_stepz":2,'
    .. '"success":{"kind":"file_exists","path":"/x"}}'
vim.fn.writefile({ invalid_json }, invalid_spec)
local started, run_err = gui.run(invalid_spec)
check(
    'run refuses an invalid spec before invoking the driver',
    started == nil and run_err:find('unknown field', 1, true) ~= nil
)

print('phlow_gui: ' .. passed .. ' checks passed')
