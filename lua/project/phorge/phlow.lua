-- /qompassai/Diver/lua/project/phorge/phlow.lua
-- Qompass AI Diver Phorge Phlow Front-End (Tiger Style)
---@module 'project.phorge.phlow'
-- Phorge's front-end for Phlow, the estate's agent runtime
-- (/opt/phlow/bin/phlow, Phlow 1.0.0). Everything here drives the
-- binary's real, verified surface only:
--   phlow status            one JSON line: backend, models, editor
--                           bridge, busy flag, last report
--   phlow lane-status board the lane liveness store, as text
--   phlow check             the configured named checks
--   phlow run <task>        one task, JSON report (terminal)
--   phlow tui               Phlow's own interactive frontend (terminal)
--   phlow serve             MCP over stdio -- already declared in
--                           ai.mcp.declared_servers; not driven here
--
-- Named gap, stated plainly: the versioned socket API that
-- ai.phlow (client/schemas/transports) speaks -- session.start,
-- workflow.submit, approval.request -- has no endpoint in Phlow
-- 1.0.0's exposed surface and no caller in this config. This module
-- does not pretend otherwise: no session list, no attach, no
-- approval flow is offered until Phlow serves that API.
--
-- Requiring this module registers nothing and performs no I/O;
-- M.setup() creates the user commands. Every subprocess goes through
-- security.rce.safe_exec in argv form; the two interactive entry
-- points (run, tui) open in a terminal split via jobstart argv form,
-- the ai.agx pattern. A missing binary reports "unavailable", never
-- an error.
-- SPDX-License-Identifier: Apache-2.0

local M = {}

local api = vim.api
local fn = vim.fn
local platform = require('utils.platform')

local setup_done = false

local BOARD_LINES_MAX = 200 -- lines of lane board kept for a float.
local OUTPUT_LINES_MAX = 4000 -- output lines kept for any float view.
local STATUS_BYTES_MAX = 65536 -- cap on the `phlow status` JSON line.

---@class phorge.phlow.Check
---@field name string Tool or aspect probed, e.g. 'binary'.
---@field status 'ok'|'unavailable'
---@field detail string One-line human summary.

M.default_config = {
	-- Rows of the status / board floats.
	float_height = 24,
	-- Cols of the status / board floats.
	float_width = 100,
	-- Phlow binary; the estate /opt path first (phlow is not on PATH
	-- on this box), bare PATH name as fallback elsewhere.
	phlow_bin = platform.find({ '/opt/phlow/bin/phlow', 'phlow' }) or '/opt/phlow/bin/phlow',
	-- Wall-clock cap per phlow subprocess (status/board/check only;
	-- run and tui are interactive terminal launches, uncapped here).
	timeout_ms = 30000,
}

---Live configuration. Rebuilt from M.default_config on every setup().
---@type table
M.config = {
	float_height = M.default_config.float_height,
	float_width = M.default_config.float_width,
	phlow_bin = M.default_config.phlow_bin,
	timeout_ms = M.default_config.timeout_ms,
}

---Type-check one config option. Programmer errors raise; expected
---absences (nil optionals) stay nil.
---@param name string Option name for the error message.
---@param value any Value to check.
---@param expected string Expected type() string.
---@param optional? boolean When true, nil is allowed.
local function check_type(name, value, expected, optional)
	if value == nil and optional then
		return
	end
	if type(value) ~= expected then
		error(('phorge.phlow: option %s must be %s, got %s'):format(name, expected, type(value)), 2)
	end
end

---Shallow-copy a flat config table (config values are scalars).
---@param source table
---@return table copy
local function copy_flat(source)
	local out = {}
	for key, value in pairs(source) do
		out[key] = value
	end
	return out
end

---Notify a command failure in one canonical shape.
---@param what string Command name for the message.
---@param err any Failure reason.
local function notify_failed(what, err)
	vim.notify(what .. ' failed: ' .. tostring(err), vim.log.levels.ERROR)
end

---Open a centered, minimal float for command output. `q` closes it.
---@param lines string[] Body lines.
---@param title string Float title.
---@param buf_name string Scheme name so tests can find the buffer.
---@param width integer Desired width.
---@param height integer Desired height.
local function open_float(lines, title, buf_name, width, height)
	local buf = api.nvim_create_buf(false, true)
	api.nvim_buf_set_lines(buf, 0, -1, false, M.trim_output(lines))
	vim.bo[buf].modifiable = false
	vim.bo[buf].filetype = 'diver-phorge-phlow'
	pcall(api.nvim_buf_set_name, buf, buf_name)
	local win_width = math.min(width, vim.o.columns - 4)
	local win_height = math.min(height, vim.o.lines - 4)
	api.nvim_open_win(buf, true, {
		relative = 'editor',
		width = win_width,
		height = win_height,
		row = math.floor((vim.o.lines - win_height) / 2),
		col = math.floor((vim.o.columns - win_width) / 2),
		style = 'minimal',
		border = 'rounded',
		title = title,
		title_pos = 'center',
	})
	vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true, desc = 'Close phlow float' })
end

---Open a terminal split running an argv list (never a shell string)
---and drop into insert mode, the ai.agx launch shape.
---@param argv string[] Full argv, binary first.
---@param buf_name string Scheme name for the terminal buffer.
local function open_terminal(argv, buf_name)
	vim.cmd('botright split')
	local buf = api.nvim_get_current_buf()
	pcall(api.nvim_buf_set_name, buf, buf_name)
	vim.fn.jobstart(argv, { term = true })
	vim.cmd('startinsert')
end

---Split text into lines without vim.split (keeps the pure helpers
---loadable under the busted vim stub). A trailing newline does not
---produce a final empty line.
---@param text string
---@return string[] lines
local function split_lines(text)
	local lines = {}
	local pos = 1
	while true do
		local nl = text:find('\n', pos, true)
		if nl == nil then
			local tail = text:sub(pos)
			if tail ~= '' then
				lines[#lines + 1] = tail
			end
			break
		end
		lines[#lines + 1] = text:sub(pos, nl - 1)
		pos = nl + 1
		if pos > #text then
			break
		end
	end
	return lines
end

---Trim surrounding whitespace without vim.trim (stub safety, above).
---@param text string
---@return string trimmed
local function trim(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

---Render one status field: strings verbatim, everything else via
---tostring, nil as '-'.
---@param value any
---@return string rendered
local function field(value)
	if value == nil then
		return '-'
	end
	return tostring(value)
end

---The Phlow paths this front-end reads, resolved under one home.
---Pure: the caller supplies the home directory.
---@param home string Home directory, no trailing slash.
---@return { config_file: string, cue_dir: string, lane_dir: string, share_dir: string }
function M.resolve_paths(home)
	assert(type(home) == 'string' and home ~= '', 'resolve_paths expects a non-empty home')
	return {
		config_file = home .. '/.config/phlow/config.toml',
		cue_dir = home .. '/.local/share/phlow/cue',
		lane_dir = home .. '/.local/state/phlow/lanes',
		share_dir = home .. '/.local/share/phlow',
	}
end

---This box's Phlow paths (home from expand('~')).
---@return { config_file: string, cue_dir: string, lane_dir: string, share_dir: string }
function M.paths()
	return M.resolve_paths(fn.expand('~'))
end

---Run phlow with an argv tail through safe_exec. Refuses before
---spawning when the binary is absent.
---@param argv_tail string[] argv words after the binary.
---@param opts? { cwd?: string, timeout_ms?: integer }
---@return vim.SystemCompleted|nil result
---@return string|nil err
function M.run_phlow(argv_tail, opts)
	local bin = M.config.phlow_bin
	if fn.executable(bin) ~= 1 then
		return nil, 'phlow is unavailable: ' .. bin .. ' is not executable'
	end
	local argv = { bin }
	for _, word in ipairs(argv_tail) do
		argv[#argv + 1] = word
	end
	local exec_opts = { timeout_ms = M.config.timeout_ms }
	if opts ~= nil then
		exec_opts.cwd = opts.cwd
		if opts.timeout_ms ~= nil then
			exec_opts.timeout_ms = opts.timeout_ms
		end
	end
	return require('security.rce').safe_exec(argv, exec_opts)
end

---Fetch and decode `phlow status`. The command prints one JSON
---line; the first line that decodes as a table wins.
---@return table|nil decoded
---@return string|nil err
function M.status()
	local result, exec_err = M.run_phlow({ 'status' })
	if exec_err ~= nil then
		return nil, exec_err
	end
	assert(result ~= nil, 'safe_exec returned no error but no result')
	if result.code ~= 0 then
		return nil, 'phlow status exited ' .. result.code .. ': ' .. trim(result.stderr or '')
	end
	local stdout = result.stdout or ''
	if #stdout > STATUS_BYTES_MAX then
		return nil, 'phlow status output exceeds ' .. STATUS_BYTES_MAX .. ' bytes'
	end
	for _, line in ipairs(split_lines(stdout)) do
		local ok, decoded = pcall(vim.json.decode, line)
		if ok and type(decoded) == 'table' then
			return decoded, nil
		end
	end
	return nil, 'phlow status printed no JSON line'
end

---Format a decoded `phlow status` record as dashboard lines. Pure:
---any input shape yields lines, never a throw; nil yields the
---unavailable line.
---@param decoded any Decoded status table (or anything else).
---@return string[] lines
function M.format_status(decoded)
	if type(decoded) ~= 'table' then
		return { 'phlow status: unavailable' }
	end
	local lines = {}
	lines[#lines + 1] = ('status:    %s    workspace: %s    trusted: %s    busy: %s'):format(
		field(decoded.status),
		field(decoded.workspace),
		field(decoded.trusted),
		field(decoded.busy)
	)
	local backend = type(decoded.backend) == 'table' and decoded.backend or {}
	lines[#lines + 1] = ('backend:   %s %s (connectivity: %s)'):format(
		field(backend.type),
		field(backend.base_url),
		field(backend.connectivity)
	)
	local models = type(decoded.models) == 'table' and decoded.models or {}
	lines[#lines + 1] = ('models:    planner=%s coder=%s reviewer=%s'):format(
		field(models.planner),
		field(models.coder),
		field(models.reviewer)
	)
	local editor = type(decoded.editor) == 'table' and decoded.editor or {}
	lines[#lines + 1] = ('editor:    %s (attached: %s)'):format(field(editor.status), field(editor.attached))
	if type(editor.error) == 'string' and editor.error ~= '' then
		lines[#lines + 1] = 'editor note: ' .. editor.error
	end
	local checks = type(decoded.checks) == 'table' and decoded.checks or {}
	lines[#lines + 1] = 'checks:    ' .. (#checks > 0 and table.concat(checks, ', ') or '(none configured)')
	local caps = type(decoded.capabilities) == 'table' and decoded.capabilities or {}
	lines[#lines + 1] = ('caps:      single_writer=%s arbitrary_commands=%s plugins=%s file_io=%s'):format(
		field(caps.single_writer),
		field(caps.arbitrary_commands),
		field(caps.plugins),
		field(caps.file_io)
	)
	if decoded.last_report == nil then
		lines[#lines + 1] = 'last run:  (none this server lifetime)'
	else
		lines[#lines + 1] = 'last run:  ' .. field(type(decoded.last_report) == 'table' and decoded.last_report.status or decoded.last_report)
	end
	local warnings = type(decoded.warnings) == 'table' and decoded.warnings or {}
	for _, warning in ipairs(warnings) do
		lines[#lines + 1] = 'warning:   ' .. field(warning)
	end
	return lines
end

---Format raw `phlow lane-status board` text for a float: split,
---bounded to BOARD_LINES_MAX lines. Pure.
---@param text any Board stdout (or anything else).
---@return string[] lines
function M.format_board(text)
	if type(text) ~= 'string' then
		return { 'lane board: unavailable' }
	end
	local lines = split_lines(text)
	if #lines == 0 then
		return { 'lane board: (empty store)' }
	end
	local kept = {}
	for index = 1, math.min(#lines, BOARD_LINES_MAX) do
		kept[#kept + 1] = lines[index]
	end
	if #lines > BOARD_LINES_MAX then
		kept[#kept + 1] = ('... (%d more lanes)'):format(#lines - BOARD_LINES_MAX)
	end
	return kept
end

---Fetch the lane board text.
---@return string|nil text
---@return string|nil err
function M.board()
	local result, exec_err = M.run_phlow({ 'lane-status', 'board' })
	if exec_err ~= nil then
		return nil, exec_err
	end
	assert(result ~= nil, 'safe_exec returned no error but no result')
	if result.code ~= 0 then
		return nil, 'phlow lane-status board exited ' .. result.code .. ': ' .. trim(result.stderr or '')
	end
	return result.stdout or '', nil
end

---Per-tool validation. Never throws: missing pieces are
---'unavailable', never errors.
---@return phorge.phlow.Check[] checks
function M.checks()
	local cfg = M.config
	local paths = M.paths()
	local checks = {}
	if fn.executable(cfg.phlow_bin) == 1 then
		local version = nil
		local result = M.run_phlow({ '--version' })
		if result ~= nil and result.code == 0 then
			version = trim((result.stdout or ''):match('^[^\n]*') or '')
		end
		checks[#checks + 1] = {
			name = 'binary',
			status = 'ok',
			detail = cfg.phlow_bin .. (version ~= nil and version ~= '' and (' (' .. version .. ')') or ''),
		}
	else
		checks[#checks + 1] = {
			name = 'binary',
			status = 'unavailable',
			detail = cfg.phlow_bin .. ' is not executable (phlow not on PATH; /opt install expected)',
		}
	end
	checks[#checks + 1] = {
		name = 'config',
		status = fn.filereadable(paths.config_file) == 1 and 'ok' or 'unavailable',
		detail = paths.config_file .. (fn.filereadable(paths.config_file) == 1 and '' or ' (missing)'),
	}
	checks[#checks + 1] = {
		name = 'lane store',
		status = fn.isdirectory(paths.lane_dir) == 1 and 'ok' or 'unavailable',
		detail = paths.lane_dir .. (fn.isdirectory(paths.lane_dir) == 1 and '' or ' (missing)'),
	}
	checks[#checks + 1] = {
		name = 'mcp serve',
		status = 'ok',
		detail = '`phlow serve` is declared in ai.mcp.declared_servers (stdio MCP)',
	}
	return checks
end

---Trim command output to the float bound. Pure: non-table input
---yields an empty list, never an error.
---@param lines any
---@return string[] kept
function M.trim_output(lines)
	if type(lines) ~= 'table' then
		return {}
	end
	local kept = {}
	for index = 1, math.min(#lines, OUTPUT_LINES_MAX) do
		kept[#kept + 1] = lines[index]
	end
	return kept
end

---The :Phorge dashboard: status record, checks, and the head of
---the lane board, in one float. Every section degrades to its own
---unavailable line; the dashboard itself never errors.
function M.open_status()
	local lines = { 'Phorge — Phlow front-end', '' }
	local decoded, status_err = M.status()
	if decoded ~= nil then
		for _, line in ipairs(M.format_status(decoded)) do
			lines[#lines + 1] = line
		end
	else
		lines[#lines + 1] = 'phlow status: unavailable (' .. tostring(status_err) .. ')'
	end
	lines[#lines + 1] = ''
	lines[#lines + 1] = 'checks:'
	for _, check in ipairs(M.checks()) do
		lines[#lines + 1] = ('  %-10s %-11s %s'):format(check.name, check.status, check.detail)
	end
	lines[#lines + 1] = ''
	lines[#lines + 1] = 'surface:   `phlow serve` MCP is declared in ai.mcp; the ai.phlow socket'
	lines[#lines + 1] = '           API (session.start, workflow.submit) has no endpoint in'
	lines[#lines + 1] = '           Phlow 1.0.0 — no session list or attach is offered.'
	local board_text = M.board()
	if board_text ~= nil then
		lines[#lines + 1] = ''
		lines[#lines + 1] = 'lanes (board head; :PhorgeBoard for the full board):'
		local board = M.format_board(board_text)
		for index = 1, math.min(#board, 12) do
			lines[#lines + 1] = '  ' .. board[index]
		end
	end
	open_float(lines, ' phlow ', 'phorge://phlow-status', M.config.float_width, M.config.float_height)
end

---The full lane board in a float.
function M.open_board()
	local text, err = M.board()
	if text == nil then
		notify_failed('PhorgeBoard', err)
		return
	end
	open_float(M.format_board(text), ' phlow lanes ', 'phorge://phlow-board', M.config.float_width, M.config.float_height)
end

---Run the configured named checks (`phlow check`) in a float.
function M.open_check()
	local result, exec_err = M.run_phlow({ 'check' })
	if exec_err ~= nil then
		notify_failed('PhorgeCheck', exec_err)
		return
	end
	assert(result ~= nil, 'safe_exec returned no error but no result')
	local text = (result.stdout or '') .. (result.stderr or '')
	if trim(text) == '' then
		vim.notify('PhorgeCheck: phlow check printed nothing (exit ' .. result.code .. ')', vim.log.levels.INFO)
		return
	end
	open_float(split_lines(text), ' phlow check ', 'phorge://phlow-check', M.config.float_width, M.config.float_height)
end

---Open Phlow's config file for editing.
function M.open_config()
	local paths = M.paths()
	if fn.filereadable(paths.config_file) ~= 1 then
		vim.notify('Phorge: phlow config missing: ' .. paths.config_file, vim.log.levels.WARN)
		return
	end
	vim.cmd.edit(fn.fnameescape(paths.config_file))
end

---Launch `phlow run <task>` in a terminal split. The task is one
---argv word; phlow joins task words itself, so the whole string is
---the task. Runs untrusted (no --trusted): workspace writes stay
---off unless the operator adds the flag deliberately elsewhere.
---@param task string Non-empty task text.
function M.launch_run(task)
	assert(type(task) == 'string', 'launch_run expects a task string')
	if trim(task) == '' then
		vim.notify('PhorgeRun: task must not be empty', vim.log.levels.ERROR)
		return
	end
	if fn.executable(M.config.phlow_bin) ~= 1 then
		vim.notify('PhorgeRun: phlow unavailable: ' .. M.config.phlow_bin, vim.log.levels.ERROR)
		return
	end
	open_terminal({ M.config.phlow_bin, 'run', task }, 'phorge://phlow-run')
end

---Launch `phlow tui`, Phlow's own interactive frontend, in a
---terminal split.
function M.launch_tui()
	if fn.executable(M.config.phlow_bin) ~= 1 then
		vim.notify('PhorgeTui: phlow unavailable: ' .. M.config.phlow_bin, vim.log.levels.ERROR)
		return
	end
	open_terminal({ M.config.phlow_bin, 'tui' }, 'phorge://phlow-tui')
end

---Build the live config: factory defaults copied, overrides merged,
---every key type-checked. Never mutates M.default_config.
---@param config table|nil Overrides; nil restores factory defaults.
---@return table merged Live config table.
function M.setup_config(config)
	check_type('config', config, 'table', true)
	local merged = copy_flat(M.default_config)
	if config ~= nil then
		for key, value in pairs(config) do
			merged[key] = value
		end
	end
	check_type('float_height', merged.float_height, 'number')
	check_type('float_width', merged.float_width, 'number')
	check_type('phlow_bin', merged.phlow_bin, 'string')
	check_type('timeout_ms', merged.timeout_ms, 'number')
	if trim(merged.phlow_bin) == '' then
		error('phorge.phlow: option phlow_bin must not be blank', 2)
	end
	return merged
end

---Register the :Phorge* commands. Idempotent: commands are created
---once; the config is rebuilt on every call. Performs no subprocess
---I/O itself.
---@param config? table Overrides merged over M.default_config.
function M.setup(config)
	M.config = M.setup_config(config)
	if setup_done then
		return
	end
	setup_done = true
	api.nvim_create_user_command('Phorge', function()
		M.open_status()
	end, { desc = 'Phorge: Phlow status dashboard' })
	api.nvim_create_user_command('PhorgeStatus', function()
		M.open_status()
	end, { desc = 'Phorge: Phlow status dashboard' })
	api.nvim_create_user_command('PhorgeBoard', function()
		M.open_board()
	end, { desc = 'Phorge: Phlow lane board' })
	api.nvim_create_user_command('PhorgeCheck', function()
		M.open_check()
	end, { desc = 'Phorge: run Phlow named checks' })
	api.nvim_create_user_command('PhorgeConfig', function()
		M.open_config()
	end, { desc = 'Phorge: edit the Phlow config' })
	api.nvim_create_user_command('PhorgeRun', function(cmd_opts)
		local task = trim(cmd_opts.args or '')
		if task ~= '' then
			M.launch_run(task)
			return
		end
		vim.ui.input({ prompt = 'Phlow task: ' }, function(input)
			if input ~= nil and trim(input) ~= '' then
				M.launch_run(input)
			end
		end)
	end, { nargs = '*', desc = 'Phorge: run one Phlow task in a terminal' })
	api.nvim_create_user_command('PhorgeTui', function()
		M.launch_tui()
	end, { desc = 'Phorge: open the Phlow TUI in a terminal' })
end

return M
