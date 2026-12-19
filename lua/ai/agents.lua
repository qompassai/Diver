-- /qompassai/Diver/lua/ai/agents.lua
-- Qompass AI Diver AI Agent Harnesses (Tiger Style)
---@module 'ai.agents'
-- The AI section's harness surface: select, launch, and configure
-- the agent harness CLIs this box carries -- Claude Code, Codex,
-- OpenCode, OpenShell -- from inside Neovim.
--
-- Plain words: this module is a launcher and a signpost, not an
-- agent protocol. ai.acp already drives agents over ACP sessions;
-- this surface covers the other daily motion: pick a harness, open
-- it in a terminal, and jump to its real config file to edit it.
-- Presence is probed firsthand per harness (binary on PATH, version
-- line, config home on disk); a missing harness reports exactly
-- what is missing and never fails cryptically.
--
-- Firsthand census (primo, 2026-12-18):
--   claude-code  /usr/bin/claude    2.1.350        ~/.config/claude/settings.json
--   codex        /usr/bin/codex     codex-cli 0.179.0  ~/.codex/config.toml
--   opencode     /usr/bin/opencode  v2.6.2         ~/.config/opencode/opencode.jsonc
--   openshell    /usr/bin/openshell 0.1.12         ~/.config/openshell/gateway.toml
-- OpenShell is a sandbox-management CLI, not a chat TUI: launching
-- it opens its CLI in a terminal, which is its real entry point.
-- (The fleet census called OpenShell absent; the binary and its
-- config home are present on primo -- firsthand wins.)
--
-- The section's own settings (active harness, launch shape) persist
-- as one small JSON record under stdpath('state')/ai/agents.json,
-- the ai.acp.registry cache precedent. A missing or corrupt record
-- falls back to defaults without an error.
--
-- Requiring this module registers nothing and performs no I/O;
-- M.setup() loads the settings record and creates the commands.
-- Launches go through jobstart in argv form (never a shell string),
-- the ai.agx pattern; version probes go through
-- security.rce.safe_exec in argv form.
-- SPDX-License-Identifier: Apache-2.0

local M = {}

local api = vim.api
local fn = vim.fn

local setup_done = false

local OUTPUT_LINES_MAX = 4000 -- output lines kept for any float view.
local SETTINGS_BYTES_MAX = 4096 -- cap on the persisted settings record.
local VERSION_TIMEOUT_MS = 5000 -- cap per harness version probe.

---@class ai.agents.Check
---@field name string Harness or aspect probed, e.g. 'harness:codex'.
---@field status 'ok'|'unavailable'
---@field detail string One-line human summary.

---@class ai.agents.Harness
---@field id string Stable harness id, e.g. 'claude-code'.
---@field label string Display name, e.g. 'Claude Code'.
---@field bin string Executable name probed on PATH.
---@field config_home_rel string Config home, relative to the home dir.
---@field config_file_rel string Primary config file, relative to the home dir.
---@field note string One-line truth about the harness's shape.

---The harness table, alphabetical by id. Paths are relative to the
---home directory and resolved by M.resolve; nothing here is probed
---at load time.
---@type ai.agents.Harness[]
local HARNESSES = {
	{
		id = 'claude-code',
		label = 'Claude Code',
		bin = 'claude',
		config_home_rel = '.config/claude',
		config_file_rel = '.config/claude/settings.json',
		note = 'Anthropic coding agent TUI',
	},
	{
		id = 'codex',
		label = 'Codex',
		bin = 'codex',
		config_home_rel = '.codex',
		config_file_rel = '.codex/config.toml',
		note = 'OpenAI coding agent TUI',
	},
	{
		id = 'opencode',
		label = 'OpenCode',
		bin = 'opencode',
		config_home_rel = '.config/opencode',
		config_file_rel = '.config/opencode/opencode.jsonc',
		note = 'Open-source coding agent TUI',
	},
	{
		id = 'openshell',
		label = 'OpenShell',
		bin = 'openshell',
		config_home_rel = '.config/openshell',
		config_file_rel = '.config/openshell/gateway.toml',
		note = 'Sandbox-management CLI (not a chat TUI)',
	},
}

---@type table<string, ai.agents.Harness>
local HARNESS_BY_ID = {}
for _, harness in ipairs(HARNESSES) do
	HARNESS_BY_ID[harness.id] = harness
end

M.default_config = {
	-- Rows of the status float.
	float_height = 24,
	-- Cols of the status float.
	float_width = 100,
	-- vim.ui.select replacement; nil uses the real one (test seam).
	select_impl = nil,
}

---Live configuration. Rebuilt from M.default_config on every setup().
---@type table
M.config = {
	float_height = M.default_config.float_height,
	float_width = M.default_config.float_width,
	select_impl = nil,
}

---Factory settings: the section's own persisted record shape.
---@return { active: string, launch: string }
local function default_settings()
	return { active = 'claude-code', launch = 'split' }
end

---Live settings; defaults until setup() loads the record.
---@type { active: string, launch: string }
local settings = default_settings()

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
		error(('ai.agents: option %s must be %s, got %s'):format(name, expected, type(value)), 2)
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

---Trim surrounding whitespace without vim.trim (keeps the pure
---helpers loadable under the busted vim stub).
---@param text string
---@return string trimmed
local function trim(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

---Open a centered, minimal float. `q` closes it.
---@param lines string[] Body lines.
---@param title string Float title.
---@param buf_name string Scheme name so tests can find the buffer.
---@param width integer Desired width.
---@param height integer Desired height.
local function open_float(lines, title, buf_name, width, height)
	local buf = api.nvim_create_buf(false, true)
	api.nvim_buf_set_lines(buf, 0, -1, false, M.trim_output(lines))
	vim.bo[buf].modifiable = false
	vim.bo[buf].filetype = 'diver-ai-agents'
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
	vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true, desc = 'Close agents float' })
end

---The harness ids, alphabetical. Pure.
---@return string[] ids
function M.harness_ids()
	local ids = {}
	for _, harness in ipairs(HARNESSES) do
		ids[#ids + 1] = harness.id
	end
	table.sort(ids)
	return ids
end

---One harness record by id. Pure.
---@param id any
---@return ai.agents.Harness|nil harness
function M.get(id)
	if type(id) ~= 'string' then
		return nil
	end
	return HARNESS_BY_ID[id]
end

---Resolve one harness's on-disk paths under a home directory.
---Pure: the caller supplies the home.
---@param id string Harness id.
---@param home string Home directory, no trailing slash.
---@return { id: string, label: string, bin: string, config_home: string, config_file: string, note: string }|nil resolved
---@return string|nil err
function M.resolve(id, home)
	local harness = M.get(id)
	if harness == nil then
		return nil, 'unknown harness: ' .. tostring(id) .. ' (known: ' .. table.concat(M.harness_ids(), ', ') .. ')'
	end
	assert(type(home) == 'string' and home ~= '', 'resolve expects a non-empty home')
	return {
		id = harness.id,
		label = harness.label,
		bin = harness.bin,
		config_home = home .. '/' .. harness.config_home_rel,
		config_file = home .. '/' .. harness.config_file_rel,
		note = harness.note,
	}, nil
end

---Validate a settings record's shape. Pure: returns a normalised
---record, or nil + err for anything off-shape (unknown harness,
---unknown launch shape, non-string fields).
---@param value any Candidate settings value.
---@return { active: string, launch: string }|nil record
---@return string|nil err
function M.validate_settings(value)
	if type(value) ~= 'table' then
		return nil, 'settings must be a table'
	end
	local active = value.active
	if active == nil then
		active = default_settings().active
	end
	if type(active) ~= 'string' or M.get(active) == nil then
		return nil, 'settings.active must be a known harness id, got ' .. tostring(value.active)
	end
	local launch = value.launch
	if launch == nil then
		launch = default_settings().launch
	end
	if launch ~= 'split' and launch ~= 'tab' then
		return nil, 'settings.launch must be "split" or "tab", got ' .. tostring(value.launch)
	end
	return { active = active, launch = launch }, nil
end

---Merge a partial settings override over a base record and
---validate the result. Pure.
---@param base any Base settings record.
---@param override any Partial override table.
---@return { active: string, launch: string }|nil record
---@return string|nil err
function M.merge_settings(base, override)
	if type(base) ~= 'table' or type(override) ~= 'table' then
		return nil, 'merge_settings expects two tables'
	end
	local merged = { active = base.active, launch = base.launch }
	if override.active ~= nil then
		merged.active = override.active
	end
	if override.launch ~= nil then
		merged.launch = override.launch
	end
	return M.validate_settings(merged)
end

---Format one harness's picker/status line. Pure.
---@param resolved table A M.resolve record.
---@param probe { present: boolean, version: string|nil }|nil Probe result; nil renders as unprobed.
---@param active_id string|nil The active harness id, marked with '*'.
---@return string line
function M.format_harness_line(resolved, probe, active_id)
	local marker = resolved.id == active_id and '*' or ' '
	local presence = 'unprobed'
	if probe ~= nil then
		if probe.present then
			presence = probe.version ~= nil and probe.version ~= '' and ('present, ' .. probe.version) or 'present'
		else
			presence = 'MISSING'
		end
	end
	return ('%s %-12s %-28s %s'):format(marker, resolved.id, presence, resolved.config_file)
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

---Where the settings record lives.
---@return string path
function M.settings_path()
	return fn.stdpath('state') .. '/ai/agents.json'
end

---The live settings record (a copy; mutating it changes nothing).
---@return { active: string, launch: string }
function M.settings()
	return { active = settings.active, launch = settings.launch }
end

---Load the persisted settings record. Missing, oversized, or
---corrupt records fall back to defaults without an error -- the
---record is a convenience, never a gate.
local function load_settings()
	local path = M.settings_path()
	if fn.filereadable(path) ~= 1 then
		return
	end
	if fn.getfsize(path) > SETTINGS_BYTES_MAX then
		return
	end
	local ok, decoded = pcall(vim.json.decode, table.concat(fn.readfile(path), '\n'))
	if not ok or type(decoded) ~= 'table' then
		return
	end
	local record = M.validate_settings(decoded)
	if record ~= nil then
		settings = record
	end
end

---Persist the live settings record. Best-effort: a failed write is
---reported by the caller-visible return, never thrown.
---@return boolean ok
local function save_settings()
	local path = M.settings_path()
	local dir = vim.fs.dirname(path)
	if dir ~= nil then
		-- No prot argument: mkdir's third parameter is an octal
		-- number, and the state root above this dir is already 0700.
		fn.mkdir(dir, 'p')
	end
	local encoded = vim.json.encode({ active = settings.active, launch = settings.launch })
	local ok = pcall(fn.writefile, { encoded }, path)
	return ok == true
end

---Probe one harness firsthand: binary presence, version line,
---config home/file presence.
---@param id string Harness id.
---@return { present: boolean, version: string|nil, config_home_exists: boolean, config_file_exists: boolean, resolved: table }|nil probe
---@return string|nil err
function M.probe(id)
	local resolved, err = M.resolve(id, fn.expand('~'))
	if resolved == nil then
		return nil, err
	end
	local present = fn.executable(resolved.bin) == 1
	local version = nil
	if present then
		local result = require('security.rce').safe_exec({ resolved.bin, '--version' }, { timeout_ms = VERSION_TIMEOUT_MS })
		if result ~= nil and result.code == 0 then
			version = trim((result.stdout or ''):match('^[^\n]*') or '')
			if version == '' then
				version = nil
			end
		end
	end
	return {
		present = present,
		version = version,
		config_home_exists = fn.isdirectory(resolved.config_home) == 1,
		config_file_exists = fn.filereadable(resolved.config_file) == 1,
		resolved = resolved,
	}, nil
end

---Per-harness validation. Never throws: a missing harness is
---'unavailable' with the exact missing piece named.
---@return ai.agents.Check[] checks
function M.checks()
	local checks = {}
	for _, id in ipairs(M.harness_ids()) do
		local probe = M.probe(id)
		assert(probe ~= nil, 'probe returned no error but no result for a known id')
		local resolved = probe.resolved
		if not probe.present then
			checks[#checks + 1] = {
				name = 'harness:' .. id,
				status = 'unavailable',
				detail = resolved.bin .. ' is not on PATH',
			}
		elseif not probe.config_home_exists then
			checks[#checks + 1] = {
				name = 'harness:' .. id,
				status = 'unavailable',
				detail = ('%s present (%s) but config home missing: %s'):format(
					resolved.bin,
					probe.version or 'version unknown',
					resolved.config_home
				),
			}
		else
			checks[#checks + 1] = {
				name = 'harness:' .. id,
				status = 'ok',
				detail = ('%s — %s; config: %s'):format(
					probe.version or resolved.bin,
					resolved.note,
					resolved.config_file
				),
			}
		end
	end
	checks[#checks + 1] = {
		name = 'settings',
		status = 'ok',
		detail = ('active=%s launch=%s record=%s'):format(settings.active, settings.launch, M.settings_path()),
	}
	return checks
end

---Launch a harness in a terminal (split or new tab, per the
---settings record). A missing binary is refused with the exact
---piece named; nothing is spawned.
---@param id? string Harness id; nil launches the active harness.
---@return boolean launched
function M.launch(id)
	local target = id or settings.active
	local probe, err = M.probe(target)
	if probe == nil then
		vim.notify('AiAgent: ' .. tostring(err), vim.log.levels.ERROR)
		return false
	end
	if not probe.present then
		vim.notify(
			('AiAgent: %s is unavailable — `%s` is not on PATH (config home: %s)'):format(
				target,
				probe.resolved.bin,
				probe.resolved.config_home
			),
			vim.log.levels.ERROR
		)
		return false
	end
	if settings.launch == 'tab' then
		vim.cmd('tabnew')
	else
		vim.cmd('botright split')
	end
	local buf = api.nvim_get_current_buf()
	pcall(api.nvim_buf_set_name, buf, 'ai-agents://' .. target)
	vim.fn.jobstart({ probe.resolved.bin }, { term = true })
	vim.cmd('startinsert')
	return true
end

---Jump to a harness's real config: edit the primary config file
---when it exists, else open the config home, else report the exact
---missing path.
---@param id? string Harness id; nil configures the active harness.
---@return boolean opened
function M.configure(id)
	local target = id or settings.active
	local resolved, err = M.resolve(target, fn.expand('~'))
	if resolved == nil then
		vim.notify('AiAgent: ' .. tostring(err), vim.log.levels.ERROR)
		return false
	end
	if fn.filereadable(resolved.config_file) == 1 then
		vim.cmd.edit(fn.fnameescape(resolved.config_file))
		return true
	end
	if fn.isdirectory(resolved.config_home) == 1 then
		vim.notify(
			('AiAgent: %s has no %s yet; opening the config home'):format(target, resolved.config_file),
			vim.log.levels.WARN
		)
		vim.cmd.edit(fn.fnameescape(resolved.config_home))
		return true
	end
	vim.notify(
		('AiAgent: %s is not configured on this box — config home missing: %s'):format(target, resolved.config_home),
		vim.log.levels.ERROR
	)
	return false
end

---Set the active harness and persist the record.
---@param id string Harness id.
---@return boolean ok
function M.set_active(id)
	local record, err = M.merge_settings(settings, { active = id })
	if record == nil then
		vim.notify('AiAgent: ' .. tostring(err), vim.log.levels.ERROR)
		return false
	end
	settings = record
	save_settings()
	vim.notify('AiAgent: active harness is now ' .. id, vim.log.levels.INFO)
	return true
end

---Set the launch shape ('split' | 'tab') and persist the record.
---@param shape string Launch shape.
---@return boolean ok
function M.set_launch(shape)
	local record, err = M.merge_settings(settings, { launch = shape })
	if record == nil then
		vim.notify('AiAgent: ' .. tostring(err), vim.log.levels.ERROR)
		return false
	end
	settings = record
	save_settings()
	vim.notify('AiAgent: launch shape is now ' .. shape, vim.log.levels.INFO)
	return true
end

---Picker items for every harness, labelled with live presence.
---@return { id: string, label: string }[] items
local function picker_items()
	local items = {}
	for _, id in ipairs(M.harness_ids()) do
		local probe = M.probe(id)
		assert(probe ~= nil, 'probe returned no error but no result for a known id')
		items[#items + 1] = { id = id, label = M.format_harness_line(probe.resolved, probe, settings.active) }
	end
	return items
end

---Pick a harness with vim.ui.select. With launch_after, the chosen
---harness is launched; otherwise it only becomes the active one.
---@param launch_after boolean
function M.pick(launch_after)
	local items = picker_items()
	local impl = M.config.select_impl or vim.ui.select
	impl(items, {
		prompt = launch_after and 'AI harness (select launches): ' or 'AI harness (select sets active): ',
		format_item = function(item)
			return item.label
		end,
	}, function(choice)
		if choice == nil then
			return
		end
		if M.set_active(choice.id) and launch_after then
			M.launch(choice.id)
		end
	end)
end

---The status float: checks, the active record, and the surface.
function M.open_status()
	local lines = { 'AI agents — harness section', '' }
	for _, check in ipairs(M.checks()) do
		lines[#lines + 1] = ('%-20s %-11s %s'):format(check.name, check.status, check.detail)
	end
	lines[#lines + 1] = ''
	lines[#lines + 1] = 'keys: <leader>ah pick+launch  <leader>au set active  <leader>al launch active'
	lines[#lines + 1] = '      <leader>aC configure active  <leader>aS this status'
	lines[#lines + 1] = 'note: ACP sessions (ai.acp) are the in-editor protocol surface; this'
	lines[#lines + 1] = '      section is the terminal launcher + config signpost for the CLIs.'
	open_float(lines, ' ai agents ', 'ai-agents://status', M.config.float_width, M.config.float_height)
end

---Completion callback for the :AiAgent* commands: harness ids.
---@param arg_lead string Text being completed.
---@return string[] matches
function M.complete_harness(arg_lead)
	local matches = {}
	local lead = arg_lead or ''
	for _, id in ipairs(M.harness_ids()) do
		if id:sub(1, #lead) == lead then
			matches[#matches + 1] = id
		end
	end
	return matches
end

---Completion callback for :AiAgent: subcommand names, then ids.
---@param arg_lead string Text being completed.
---@param cmd_line string The full command line so far.
---@return string[] matches
function M.complete_dispatcher(arg_lead, cmd_line)
	local words = {}
	for word in tostring(cmd_line):gmatch('%S+') do
		words[#words + 1] = word
	end
	-- words[1] is 'AiAgent' itself. Once a full subcommand that takes
	-- a harness id is in place, completion offers ids; 'status' takes
	-- no argument; anything earlier offers the subcommand names.
	local sub = words[2]
	if sub == 'use' or sub == 'launch' or sub == 'config' then
		return M.complete_harness(arg_lead)
	end
	if sub == 'status' then
		return {}
	end
	local subs = { 'config', 'launch', 'status', 'use' }
	local matches = {}
	for _, name in ipairs(subs) do
		if name:sub(1, #arg_lead) == arg_lead then
			matches[#matches + 1] = name
		end
	end
	return matches
end

---:AiAgent dispatcher. Unknown subcommands report plainly, never
---throw.
---@param cmd_opts table nvim_create_user_command callback options.
function M.cmd_agent(cmd_opts)
	local args = type(cmd_opts.fargs) == 'table' and cmd_opts.fargs or {}
	local sub = args[1]
	if sub == nil or sub == '' then
		M.pick(true)
		return
	end
	if sub == 'use' then
		if args[2] == nil then
			M.pick(false)
		else
			M.set_active(args[2])
		end
		return
	end
	if sub == 'launch' then
		M.launch(args[2])
		return
	end
	if sub == 'config' then
		M.configure(args[2])
		return
	end
	if sub == 'status' then
		M.open_status()
		return
	end
	vim.notify(
		'AiAgent: unknown subcommand "' .. tostring(sub) .. '" (use | launch | config | status)',
		vim.log.levels.ERROR
	)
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
	check_type('select_impl', merged.select_impl, 'function', true)
	return merged
end

---Wire the section: load the settings record and register the
---:AiAgent* commands. Idempotent.
---@param config? table Overrides merged over M.default_config.
function M.setup(config)
	M.config = M.setup_config(config)
	load_settings()
	if setup_done then
		return
	end
	setup_done = true
	api.nvim_create_user_command('AiAgent', function(cmd_opts)
		M.cmd_agent(cmd_opts)
	end, {
		nargs = '*',
		complete = function(arg_lead, cmd_line, _)
			return M.complete_dispatcher(arg_lead, cmd_line)
		end,
		desc = 'AI agents: use | launch | config | status (bare: pick + launch)',
	})
	api.nvim_create_user_command('AiAgents', function()
		M.pick(true)
	end, { desc = 'AI agents: pick a harness and launch it' })
	api.nvim_create_user_command('AiAgentUse', function(cmd_opts)
		if cmd_opts.args == nil or trim(cmd_opts.args) == '' then
			M.pick(false)
		else
			M.set_active(trim(cmd_opts.args))
		end
	end, {
		nargs = '?',
		complete = function(arg_lead, _, _)
			return M.complete_harness(arg_lead)
		end,
		desc = 'AI agents: set the active harness',
	})
	api.nvim_create_user_command('AiAgentLaunch', function(cmd_opts)
		local id = cmd_opts.args ~= nil and trim(cmd_opts.args) ~= '' and trim(cmd_opts.args) or nil
		M.launch(id)
	end, {
		nargs = '?',
		complete = function(arg_lead, _, _)
			return M.complete_harness(arg_lead)
		end,
		desc = 'AI agents: launch a harness (default: active) in a terminal',
	})
	api.nvim_create_user_command('AiAgentConfig', function(cmd_opts)
		local id = cmd_opts.args ~= nil and trim(cmd_opts.args) ~= '' and trim(cmd_opts.args) or nil
		M.configure(id)
	end, {
		nargs = '?',
		complete = function(arg_lead, _, _)
			return M.complete_harness(arg_lead)
		end,
		desc = 'AI agents: open a harness config (default: active)',
	})
	api.nvim_create_user_command('AiAgentStatus', function()
		M.open_status()
	end, { desc = 'AI agents: harness presence and settings' })
end

return M
