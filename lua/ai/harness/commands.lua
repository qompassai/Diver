-- /qompassai/Diver/lua/ai/harness/commands.lua
-- Qompass AI Diver Agent Harness: :Harness* user commands (Tiger Style)
---@module 'ai.harness.commands'
-- Thin hybrid commands over the harness public API. Explicit args when
-- given, vim.ui prompts for whatever is missing, and an aborted prompt
-- aborts the whole command: no partial run is ever created. No business
-- logic lives here; every action goes through ai.harness, and every
-- failure is reported with vim.notify, never raised.

local M = {}

local COMMANDS = { 'HarnessCancel', 'HarnessContext', 'HarnessResume', 'HarnessRun', 'HarnessStatus' }

---@param message string
local function notify_error(message)
	vim.notify(message, vim.log.levels.ERROR)
end

---@return boolean
local function harness_ready()
	local harness = require('ai.harness')
	if harness._state == nil then
		notify_error('harness not set up: call require("ai.harness").setup() first')
		return false
	end
	return true
end

---Split the first whitespace-delimited token off `text`.
---@param text string
---@return string? token
---@return string rest
local function take_token(text)
	local trimmed = text:gsub('^%s+', '')
	if trimmed == '' then
		return nil, ''
	end
	local token, rest = trimmed:match('^(%S+)%s*(.*)$')
	return token, rest
end

---Parse :HarnessRun arguments: [adapter] [workflow] [-- goal...]. The
---first `--` is the separator; everything after it is the goal verbatim
---(a goal may itself contain `--`, quotes, `|`, `%`). Missing pieces
---come back nil so the caller prompts for exactly those.
---@param args string
---@return table? parsed {adapter?: string, workflow?: string, goal?: string}
---@return string? err
function M.parse_run_args(args)
	local parsed = {}
	local rest = args or ''
	local token
	token, rest = take_token(rest)
	if token == '--' then
		parsed.goal = rest ~= '' and rest or nil
		return parsed
	end
	parsed.adapter = token
	if parsed.adapter == nil then
		return parsed
	end
	token, rest = take_token(rest)
	if token == '--' then
		parsed.goal = rest ~= '' and rest or nil
		return parsed
	end
	parsed.workflow = token
	if parsed.workflow == nil then
		return parsed
	end
	token, rest = take_token(rest)
	if token == '--' then
		parsed.goal = rest ~= '' and rest or nil
		return parsed
	end
	if token ~= nil then
		return nil, 'unexpected argument "' .. token .. '": the goal must follow --'
	end
	return parsed
end

---Prompt for one text field. The callback receives nil on abort (cancel
---or empty/whitespace-only input): an aborted prompt aborts the command.
---@param prompt string
---@param cb fun(value: string?)
local function prompt_input(prompt, cb)
	vim.ui.input({ prompt = prompt }, function(value)
		if value == nil or value:match('^%s*$') then
			cb(nil)
			return
		end
		cb(value)
	end)
end

---Prompt for an adapter from the live registry.
---@param cb fun(value: string?)
local function prompt_adapter(cb)
	local harness = require('ai.harness')
	local registry = require('ai.harness.registry')
	local names = registry.list_adapters(harness._state.registry)
	if #names == 0 then
		cb(nil)
		return
	end
	vim.ui.select(names, { prompt = 'Harness adapter: ' }, function(choice)
		cb(choice)
	end)
end

---Prompt over eligible runs; selection is by run table, so two runs
---sharing a workflow name are never confused.
---@param runs table[]
---@param prompt string
---@param cb fun(run_id: string?)
local function prompt_run(runs, prompt, cb)
	if #runs == 0 then
		vim.notify(prompt .. ' no eligible runs', vim.log.levels.WARN)
		cb(nil)
		return
	end
	vim.ui.select(runs, {
		format_item = function(run)
			return string.format('%s  %s  %s  attempt %d', run.id, run.workflow, run.state, run.attempt)
		end,
		prompt = prompt,
	}, function(choice)
		cb(choice ~= nil and choice.id or nil)
	end)
end

---@param opts table command callback opts (opts.args is the raw string)
local function cmd_cancel(opts)
	if not harness_ready() then
		return
	end
	local harness = require('ai.harness')
	local supervisor = require('ai.harness.supervisor')
	local types = require('ai.harness.types')
	local function act(run_id)
		if run_id == nil then
			return
		end
		local ok, err = harness.cancel(run_id)
		if ok == nil then
			notify_error(tostring(err))
		else
			vim.notify('harness run cancelled: ' .. run_id, vim.log.levels.INFO)
		end
	end
	local arg = (opts.args or ''):match('^%s*(%S+)')
	if arg ~= nil then
		act(arg)
		return
	end
	local live = {}
	for _, run in ipairs(supervisor.list(harness._state.supervisor)) do
		if not types.is_terminal(run.state) then
			live[#live + 1] = run
		end
	end
	prompt_run(live, 'Cancel which run?', act)
end

---@param opts table command callback opts (opts.args is the raw string)
local function cmd_resume(opts)
	if not harness_ready() then
		return
	end
	local harness = require('ai.harness')
	local supervisor = require('ai.harness.supervisor')
	local types = require('ai.harness.types')
	local function act(run_id)
		if run_id == nil then
			return
		end
		local ok, err = harness.resume(run_id)
		if ok == nil then
			notify_error(tostring(err))
		else
			vim.notify('harness run resumed: ' .. run_id, vim.log.levels.INFO)
		end
	end
	local arg = (opts.args or ''):match('^%s*(%S+)')
	if arg ~= nil then
		act(arg)
		return
	end
	-- Resumable: settled and not completed.
	local resumable = {}
	for _, run in ipairs(supervisor.list(harness._state.supervisor)) do
		if types.is_terminal(run.state) and run.state ~= 'completed' then
			resumable[#resumable + 1] = run
		end
	end
	prompt_run(resumable, 'Resume which run?', act)
end

---@param opts table command callback opts (opts.args is the raw string)
local function cmd_run(opts)
	if not harness_ready() then
		return
	end
	local harness = require('ai.harness')
	local parsed, parse_err = M.parse_run_args(opts.args or '')
	if parsed == nil then
		notify_error(tostring(parse_err))
		return
	end
	local function with_goal(adapter, workflow, goal)
		if goal == nil then
			return
		end
		local id, err = harness.run({
			adapter = adapter,
			goal = goal,
			workflow = workflow,
			workspace = vim.fn.getcwd(),
		})
		if id == nil then
			notify_error(tostring(err))
		else
			vim.notify('harness run started: ' .. id, vim.log.levels.INFO)
		end
	end
	local function with_workflow(adapter, workflow)
		if workflow == nil then
			return
		end
		if parsed.goal ~= nil then
			with_goal(adapter, workflow, parsed.goal)
		else
			prompt_input('Goal: ', function(goal)
				with_goal(adapter, workflow, goal)
			end)
		end
	end
	local function with_adapter(adapter)
		if adapter == nil then
			return
		end
		if parsed.workflow ~= nil then
			with_workflow(adapter, parsed.workflow)
		else
			prompt_input('Workflow: ', function(workflow)
				with_workflow(adapter, workflow)
			end)
		end
	end
	if parsed.adapter ~= nil then
		with_adapter(parsed.adapter)
	else
		prompt_adapter(with_adapter)
	end
end

---@param opts table command callback opts (opts.args is the raw string)
local function cmd_context(opts)
	if not harness_ready() then
		return
	end
	local harness = require('ai.harness')
	local supervisor = require('ai.harness.supervisor')
	local arithmetic = require('ai.harness.arithmetic')
	local function act(run_id)
		if run_id == nil then
			return
		end
		local run = supervisor.get(harness._state.supervisor, run_id)
		if run == nil then
			notify_error('unknown run: ' .. run_id)
			return
		end
		local lines, err = arithmetic.lines(run)
		if lines == nil then
			notify_error(tostring(err))
			return
		end
		local buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		pcall(vim.api.nvim_buf_set_name, buf, 'harness://context')
		vim.api.nvim_set_current_buf(buf)
	end
	local arg = (opts.args or ''):match('^%s*(%S+)')
	if arg ~= nil then
		act(arg)
		return
	end
	local runs = supervisor.list(harness._state.supervisor)
	if #runs == 0 then
		vim.notify('HarnessContext: no runs', vim.log.levels.WARN)
		return
	end
	if #runs == 1 then
		act(runs[1].id)
		return
	end
	prompt_run(runs, 'Context for which run?', act)
end

local function cmd_status()
	if not harness_ready() then
		return
	end
	local harness = require('ai.harness')
	local supervisor = require('ai.harness.supervisor')
	local lines = { 'Harness runs (oldest first):' }
	for _, run in ipairs(supervisor.list(harness._state.supervisor)) do
		lines[#lines + 1] = string.format(
			'%s  workflow=%s  adapter=%s  state=%s  attempt=%d',
			run.id,
			run.workflow,
			tostring(run.adapter),
			run.state,
			run.attempt
		)
	end
	if #lines == 1 then
		lines[2] = '(no runs)'
	end
	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	pcall(vim.api.nvim_buf_set_name, buf, 'harness://status')
	vim.api.nvim_set_current_buf(buf)
end

---Names of the commands register() installs, in sorted order.
---@return string[]
function M.names()
	local out = {}
	for i, name in ipairs(COMMANDS) do
		out[i] = name
	end
	return out
end

---Register the five :Harness* commands. Idempotent: re-registering
---replaces. Returns false when the editor API is unavailable (plain
---Lua, tests) instead of raising.
---@return boolean registered
function M.register()
	if vim == nil or vim.api == nil or type(vim.api.nvim_create_user_command) ~= 'function' then
		return false
	end
	vim.api.nvim_create_user_command('HarnessCancel', cmd_cancel, {
		desc = 'Cancel a harness run: [run_id], or pick from live runs',
		nargs = '?',
	})
	vim.api.nvim_create_user_command('HarnessContext', cmd_context, {
		desc = 'Show a run\'s budget arithmetic: [run_id], or pick from runs',
		nargs = '?',
	})
	vim.api.nvim_create_user_command('HarnessResume', cmd_resume, {
		desc = 'Resume a settled harness run: [run_id], or pick from resumable runs',
		nargs = '?',
	})
	vim.api.nvim_create_user_command('HarnessRun', cmd_run, {
		desc = 'Start a harness run: [adapter] [workflow] [-- goal...]',
		nargs = '*',
	})
	vim.api.nvim_create_user_command('HarnessStatus', cmd_status, {
		desc = 'Show harness runs in a scratch buffer',
		nargs = 0,
	})
	return true
end

return M
