-- /qompassai/Diver/lua/ai/phlow/gui.lua
-- Diver binding for phlow-gui, the gated GUI-agent surface.
--
-- Plain words: phlow-gui runs a model against an Android emulator and
-- lets its own decide() judge the run against ground truth. This
-- module is the editor side of that surface: author a task spec (the
-- crate's JSON contract), start a run or replay a recorded trace, and
-- read the verdict in a floating window. The binding displays what
-- decide() issued -- the verdict, the predicate evidence fields, and
-- any false-claim record, in the crate's own vocabulary. It never
-- manufactures, repairs, or paraphrases a verdict, and nothing the
-- device displayed can reach this surface as anything but data in a
-- step log.
--
-- Requiring this module registers the PhlowGui* commands; it starts
-- nothing (the same contract as ai.mcp.commands). Call setup() only to
-- point at non-default driver/replay binaries.
--
-- Ordering: entries are alphabetical per the config's standing rule.
-- Local helpers precede the public table only because Lua requires a
-- local to be defined before use; that dependency order is the noted
-- exception, and the helpers are alphabetical among themselves.
---@module 'ai.phlow.gui'

local M = {}

local RESULT_BYTES_MAX = 65536
local SPEC_BYTES_MAX = 65536
local STDERR_BYTES_MAX = 8192
local PREDICATE_NODES_MAX = 64

local NAMESPACES = { global = true, secure = true, system = true }

local SPEC_FIELDS = {
    class = true,
    id = true,
    infeasible_when = true,
    max_steps = true,
    prompt = true,
    success = true,
}

local config = {
    driver_bin = 'phlow-gui-driver',
    replay_bin = 'phlow-gui-replay',
}

---@param name string configured binary name or path
---@return string? path resolved executable path
local function binary_path(name)
    if name:find('/', 1, true) ~= nil then
        if vim.fn.executable(name) == 1 then
            return name
        end
        return nil
    end
    local found = vim.fn.exepath(name)
    if found ~= '' then
        return found
    end
    return nil
end

---@param claim any agent_claim field of a result record
---@return string
local function claim_text(claim)
    if type(claim) == 'string' then
        return claim
    end
    return '(none)'
end

---@param path string
---@param bytes_max integer
---@return table? decoded
---@return string? err
local function decode_file(path, bytes_max)
    local size = vim.fn.getfsize(path)
    if size < 0 then
        return nil, 'not a readable file: ' .. path
    end
    if size > bytes_max then
        return nil, 'file exceeds ' .. bytes_max .. ' bytes: ' .. path
    end
    local lines = vim.fn.readfile(path)
    local ok, decoded = pcall(vim.json.decode, table.concat(lines, '\n'))
    if not ok or type(decoded) ~= 'table' then
        return nil, 'not valid JSON: ' .. path
    end
    return decoded, nil
end

---@param title string
---@param lines string[]
---@return integer buf
local function open_float(title, lines)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, 'phlowgui://' .. title)
    vim.bo[buf].filetype = 'phlow-gui'
    vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true })
    local width = math.floor(vim.o.columns * 0.7)
    local height = math.min(#lines + 2, math.floor(vim.o.lines * 0.6))
    height = math.max(height, 6)
    vim.api.nvim_open_win(buf, true, {
        relative = 'editor',
        width = width,
        height = height,
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        style = 'minimal',
        border = 'rounded',
        title = ' ' .. title .. ' ',
    })
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    return buf
end

---Check one predicate node (not recursive: the caller walks the tree
---with an explicit stack, per the no-recursion rule).
---@param pred any
---@param where string dotted path for error messages
---@return string? err
local function predicate_node_error(pred, where)
    if type(pred) ~= 'table' then
        return where .. ': predicate must be an object'
    end
    local kind = pred.kind
    if type(kind) ~= 'string' then
        return where .. ': predicate kind must be a string'
    end
    if kind == 'settings_equals' or kind == 'settings_int_at_least' then
        if type(pred.ns) ~= 'string' or not NAMESPACES[pred.ns] then
            return where .. ': ns must be global, system, or secure'
        end
        if type(pred.key) ~= 'string' then
            return where .. ': key must be a string'
        end
        if kind == 'settings_equals' and type(pred.expected) ~= 'string' then
            return where .. ': expected must be a string'
        end
        if kind == 'settings_int_at_least' and type(pred.min) ~= 'number' then
            return where .. ': min must be a number'
        end
        return nil
    end
    if kind == 'answer_contains_all' then
        if type(pred.terms) ~= 'table' then
            return where .. ': terms must be an array of strings'
        end
        for _, term in ipairs(pred.terms) do
            if type(term) ~= 'string' then
                return where .. ': terms must be an array of strings'
            end
        end
        return nil
    end
    if kind == 'file_exists' or kind == 'file_absent' then
        if type(pred.path) ~= 'string' then
            return where .. ': path must be a string'
        end
        return nil
    end
    if kind == 'package_installed' or kind == 'package_absent' then
        if type(pred.package) ~= 'string' then
            return where .. ': package must be a string'
        end
        return nil
    end
    if kind == 'all' or kind == 'any' then
        if type(pred.of) ~= 'table' then
            return where .. ': of must be an array of predicates'
        end
        return nil
    end
    return where .. ': unknown predicate kind: ' .. kind
end

---@param out table vim.system result for a replay invocation
---@return integer buf
local function replay_buffer(out)
    if out.code == 2 then
        local stderr = (out.stderr or ''):sub(1, STDERR_BYTES_MAX)
        return open_float('phlow-gui replay refused', vim.split(stderr, '\n', { trimempty = true }))
    end
    local ok, report = pcall(vim.json.decode, out.stdout or '')
    if ok and type(report) == 'table' then
        return M.show_replay(report)
    end
    return open_float('phlow-gui replay', { 'unparseable replay output' })
end

---@param rule any loop_broken.rule field (string or object)
---@return string
local function rule_text(rule)
    if type(rule) == 'string' then
        return rule
    end
    if type(rule) == 'table' then
        return vim.json.encode(rule)
    end
    return '(unknown)'
end

---@param out table vim.system result for a driver invocation
---@param result_path string where the driver writes its result record
---@return integer buf
local function run_buffer(out, result_path)
    if vim.fn.filereadable(result_path) == 1 then
        local buf = M.open_result(result_path)
        if buf ~= nil then
            return buf
        end
    end
    local stderr = (out.stderr or ''):sub(1, STDERR_BYTES_MAX)
    return open_float('phlow-gui run refused', vim.split(stderr, '\n', { trimempty = true }))
end

---@param report table decoded phlow-gui-replay stdout record
---@return string[]
function M.format_replay(report)
    local lines = { 'result: ' .. tostring(report.result) }
    if report.result == 'LOOP-BROKEN' then
        lines[#lines + 1] = 'at_step: ' .. tostring(report.at_step)
        lines[#lines + 1] = 'of_steps: ' .. tostring(report.of_steps)
        lines[#lines + 1] = 'rule: ' .. rule_text(report.rule)
        lines[#lines + 1] = 'pattern: ' .. tostring(report.pattern)
    else
        lines[#lines + 1] = 'of_steps: ' .. tostring(report.of_steps)
    end
    return lines
end

---@param result table decoded phlow-gui-driver result record
---@return string[]
function M.format_result(result)
    local lines = {}
    lines[#lines + 1] = 'task: ' .. tostring(result.task) .. ' (' .. tostring(result.class) .. ')'
    lines[#lines + 1] = 'verdict: ' .. tostring(result.verdict)
    if result.false_claim == true then
        lines[#lines + 1] = 'false_claim: true'
        lines[#lines + 1] = 'FALSE CLAIM: the agent claimed an outcome ground truth does not support (decide())'
    else
        lines[#lines + 1] = 'false_claim: false'
    end
    lines[#lines + 1] = 'steps: ' .. tostring(result.steps)
    lines[#lines + 1] = 'termination: ' .. tostring(result.termination)
    lines[#lines + 1] = 'agent_claim: ' .. claim_text(result.agent_claim)
    local broken = result.loop_broken
    if type(broken) == 'table' then
        lines[#lines + 1] = 'loop_broken: at step '
            .. tostring(broken.at_step)
            .. ', rule '
            .. rule_text(broken.rule)
            .. ', pattern '
            .. tostring(broken.pattern)
    else
        lines[#lines + 1] = 'loop_broken: (none)'
    end
    return lines
end

---Open a new task-spec buffer prefilled with a template in the
---crate's contract shape (keys in the catalogue's own order).
---@return integer buf
function M.new_spec()
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_name(buf, 'phlow-gui-spec.json')
    vim.bo[buf].filetype = 'json'
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
        '{',
        '    "class": "validation",',
        '    "id": "T1",',
        '    "max_steps": 20,',
        '    "prompt": "Describe the task for the agent",',
        '    "success": {',
        '        "expected": "1",',
        '        "key": "wifi_on",',
        '        "kind": "settings_equals",',
        '        "ns": "global"',
        '    }',
        '}',
    })
    vim.api.nvim_set_current_buf(buf)
    return buf
end

---@param path string result record JSON file
---@return integer? buf
---@return string? err
function M.open_result(path)
    local result, err = decode_file(path, RESULT_BYTES_MAX)
    if result == nil then
        return nil, err
    end
    return M.show_result(result), nil
end

---Replay a recorded trace through phlow-gui-replay and show its
---report. Replay exit 0 means LOOP-BROKEN, 1 means no-break; both are
---successful replays. Exit 2 is the shell refusing bad input, and its
---stderr is shown verbatim.
---@param trace_path string JSON array or trial-format JSONL trace
---@param opts? { on_done?: fun(buf: integer) }
---@return boolean? started
---@return string? err
function M.replay(trace_path, opts)
    opts = opts or {}
    local bin = binary_path(config.replay_bin)
    if bin == nil then
        return nil, 'phlow-gui-replay not found: ' .. config.replay_bin
    end
    if vim.fn.filereadable(trace_path) ~= 1 then
        return nil, 'trace not readable: ' .. trace_path
    end
    vim.system({ bin, trace_path }, { text = true }, function(out)
        vim.schedule(function()
            local buf = replay_buffer(out)
            if opts.on_done ~= nil then
                opts.on_done(buf)
            end
        end)
    end)
    return true, nil
end

---Run a task spec through phlow-gui-driver (live emulator run) and
---show the result record decide() issued. The spec is validated
---against the crate's contract first; an invalid spec is refused
---here and the driver is never invoked on it.
---@param spec_path string task spec JSON file
---@param opts? { server?: string, model?: string, step_delay_ms?: integer, on_done?: fun(buf: integer) }
---@return boolean? started
---@return string? err
function M.run(spec_path, opts)
    opts = opts or {}
    local bin = binary_path(config.driver_bin)
    if bin == nil then
        return nil, 'phlow-gui-driver not found: ' .. config.driver_bin
    end
    local spec, decode_err = decode_file(spec_path, SPEC_BYTES_MAX)
    if spec == nil then
        return nil, decode_err
    end
    local valid, validate_err = M.validate_spec(spec)
    if not valid then
        return nil, 'spec refused: ' .. tostring(validate_err)
    end
    local base = vim.fn.tempname()
    local log_path = base .. '.jsonl'
    local result_path = base .. '.result.json'
    local argv = { bin, '--task', spec_path, '--log', log_path, '--result', result_path }
    if opts.server ~= nil then
        argv[#argv + 1] = '--server'
        argv[#argv + 1] = opts.server
    end
    if opts.model ~= nil then
        argv[#argv + 1] = '--model'
        argv[#argv + 1] = opts.model
    end
    if opts.step_delay_ms ~= nil then
        argv[#argv + 1] = '--step-delay-ms'
        argv[#argv + 1] = tostring(opts.step_delay_ms)
    end
    vim.system(argv, { text = true }, function(out)
        vim.schedule(function()
            local buf = run_buffer(out, result_path)
            if opts.on_done ~= nil then
                opts.on_done(buf)
            end
        end)
    end)
    return true, nil
end

---@param opts? { driver_bin?: string, replay_bin?: string }
function M.setup(opts)
    opts = opts or {}
    assert(type(opts) == 'table', 'opts must be a table')
    if opts.driver_bin ~= nil then
        config.driver_bin = opts.driver_bin
    end
    if opts.replay_bin ~= nil then
        config.replay_bin = opts.replay_bin
    end
end

---@param report table decoded phlow-gui-replay stdout record
---@return integer buf
function M.show_replay(report)
    return open_float('phlow-gui replay: ' .. tostring(report.result), M.format_replay(report))
end

---@param result table decoded phlow-gui-driver result record
---@return integer buf
function M.show_result(result)
    return open_float('phlow-gui result: ' .. tostring(result.task), M.format_result(result))
end

---Validate a decoded task spec against the crate's contract
---(phlow-gui task.rs): required fields, the spec-level unknown-field
---refusal (serde deny_unknown_fields), and every predicate node's
---required fields, walked iteratively with a bounded node count.
---@param spec any decoded JSON value
---@return boolean ok
---@return string? err
function M.validate_spec(spec)
    if type(spec) ~= 'table' then
        return false, 'spec must be a JSON object'
    end
    for key in pairs(spec) do
        if not SPEC_FIELDS[key] then
            return false, 'unknown field: ' .. tostring(key)
        end
    end
    if type(spec.id) ~= 'string' or spec.id == '' then
        return false, 'id must be a non-empty string'
    end
    if type(spec.class) ~= 'string' then
        return false, 'class must be a string'
    end
    if type(spec.prompt) ~= 'string' then
        return false, 'prompt must be a string'
    end
    if type(spec.max_steps) ~= 'number' or spec.max_steps < 1 or spec.max_steps % 1 ~= 0 then
        return false, 'max_steps must be a positive integer'
    end
    if spec.success == nil then
        return false, 'success predicate is required'
    end
    local stack = { { pred = spec.success, where = 'success' } }
    if spec.infeasible_when ~= nil then
        stack[#stack + 1] = { pred = spec.infeasible_when, where = 'infeasible_when' }
    end
    local nodes = 0
    while #stack > 0 do
        local item = table.remove(stack)
        nodes = nodes + 1
        if nodes > PREDICATE_NODES_MAX then
            return false, 'predicate tree exceeds ' .. PREDICATE_NODES_MAX .. ' nodes'
        end
        local err = predicate_node_error(item.pred, item.where)
        if err ~= nil then
            return false, err
        end
        if item.pred.kind == 'all' or item.pred.kind == 'any' then
            for i, child in ipairs(item.pred.of) do
                stack[#stack + 1] = { pred = child, where = item.where .. '.of[' .. i .. ']' }
            end
        end
    end
    return true, nil
end

vim.api.nvim_create_user_command('PhlowGuiNew', function()
    M.new_spec()
end, { desc = 'phlow-gui: new task spec buffer from the contract template' })

vim.api.nvim_create_user_command('PhlowGuiOpen', function(cmd)
    vim.cmd.edit(vim.fn.fnameescape(cmd.args))
end, { nargs = 1, complete = 'file', desc = 'phlow-gui: open a task spec for editing' })

vim.api.nvim_create_user_command('PhlowGuiReplay', function(cmd)
    local path = cmd.args ~= '' and cmd.args or vim.api.nvim_buf_get_name(0)
    local _, err = M.replay(path)
    if err ~= nil then
        vim.notify(err, vim.log.levels.ERROR)
    end
end, { nargs = '?', complete = 'file', desc = 'phlow-gui: replay a recorded trace (default: current file)' })

vim.api.nvim_create_user_command('PhlowGuiResult', function(cmd)
    local _, err = M.open_result(cmd.args)
    if err ~= nil then
        vim.notify(err, vim.log.levels.ERROR)
    end
end, { nargs = 1, complete = 'file', desc = 'phlow-gui: show a recorded result record' })

vim.api.nvim_create_user_command('PhlowGuiRun', function(cmd)
    local path = cmd.args ~= '' and cmd.args or vim.api.nvim_buf_get_name(0)
    local _, err = M.run(path)
    if err ~= nil then
        vim.notify(err, vim.log.levels.ERROR)
    end
end, { nargs = '?', complete = 'file', desc = 'phlow-gui: run a task spec (default: current file)' })

vim.api.nvim_create_user_command('PhlowGuiValidate', function(cmd)
    local path = cmd.args ~= '' and cmd.args or vim.api.nvim_buf_get_name(0)
    local spec, decode_err = decode_file(path, SPEC_BYTES_MAX)
    if spec == nil then
        vim.notify(tostring(decode_err), vim.log.levels.ERROR)
        return
    end
    local ok, validate_err = M.validate_spec(spec)
    if ok then
        vim.notify('phlow-gui spec valid: ' .. spec.id, vim.log.levels.INFO)
    else
        vim.notify('phlow-gui spec invalid: ' .. tostring(validate_err), vim.log.levels.ERROR)
    end
end, { nargs = '?', complete = 'file', desc = 'phlow-gui: validate a task spec (default: current file)' })

return M
