-- /qompassai/Diver/lua/config/lang/rattle/init.lua
-- Qompass AI Diver Rattle Lang Config
---@module 'config.lang.rattle'
--
-- Rattle is a tool, not a filetype: this module is the tool's own home
-- in the lang tree. The adapter lives in linters/ below, the
-- [tool.rattle] config of record in pyproject.toml beside this file,
-- and the typed config schema in lua/types/lang/rattle.lua. The
-- Python lang module requires this module when it loads, because
-- Rattle's commands serve Python buffers: the linter is claimed for
-- the python filetype by lua/config/lang/python/lint.lua and resolved
-- through lua/linters/init.lua to config.lang.rattle.linters.rattle,
-- and the language server (lsp/rattle_ls.lua) attaches to Python.
--
-- The baseline rule selectors below mirror `enable` in
-- pyproject.toml beside this file and BASELINE_SELECTORS in the
-- linter adapter; the three are one baseline in three forms, kept in
-- sync by hand. The estate selector names a rule module in rules/
-- below, which only resolves when that directory is on the rattle
-- process's PYTHONPATH, so :RattleFix sets it in the job's env the
-- same way the adapter sets it for lint runs.

local M = {}

local cmd = vim.cmd
local fn = vim.fn
local log = vim.log
local notify = vim.notify

---Diver's baseline rule selectors, comma-joined for --rules: the
---builtin modernization collection plus the estate rule collection
---in rules/ (see the header note on keeping the three forms in sync).
local BASELINE_RULES = 'modernization,diver_rules:no-ollama-alias'

---The directory holding Diver's own rattle rule modules.
---@return string
local function rules_dir()
	return fn.stdpath('config') .. '/lua/config/lang/rattle/rules'
end

---PYTHONPATH for a rattle process: the rules directory first, any
---PYTHONPATH the editor itself carries after it.
---@return string
local function pythonpath()
	local dir = rules_dir()
	local inherited = vim.env.PYTHONPATH
	if type(inherited) == 'string' and inherited ~= '' then
		return dir .. ':' .. inherited
	end
	return dir
end

---Create a buffer-local user command when a Python buffer opens.
---Mirrors the buf_command helper in config.lang.python: Rattle's
---commands only exist in buffers of the language they serve.
---@param name string command name
---@param callback function|string command implementation
---@param opts? table nvim_create_user_command options
local function buf_command(name, callback, opts)
	vim.api.nvim_create_autocmd('FileType', {
		pattern = 'python',
		desc = ('Buffer-local command: %s'):format(name),
		callback = function(args)
			vim.api.nvim_buf_create_user_command(args.buf, name, callback, opts or {})
		end,
	})
end

---Whether any pyproject.toml in the current file's ancestor chain
---carries a [tool.rattle] table. Mirrors the governance check in the
---adapter (linters/rattle.lua): a project that configures Rattle
---governs itself; a project that does not gets Diver's baseline
---collections.
---@return boolean
local function rattle_project_configured()
	local dir = fn.expand('%:p:h')
	for _ = 1, 64 do
		local candidate = dir .. '/pyproject.toml'
		if fn.filereadable(candidate) == 1 then
			for _, line in ipairs(fn.readfile(candidate)) do
				if line:match('^%s*%[tool%.rattle%]') or line:match('^%s*%[tool%.rattle%.') then
					return true
				end
			end
		end
		local parent = fn.fnamemodify(dir, ':h')
		if parent == dir then
			break
		end
		dir = parent
	end
	return false
end

---Apply Rattle's autofixes to the current file on disk, then reload
---the buffer. Exit 1 after a fix run means violations remain that no
---autofix could clear; exit 2 is a configuration error.
local function rattle_fix()
	local file = fn.expand('%:p')
	local argv = { 'rattle', 'check', '--fix' }
	if not rattle_project_configured() then
		argv[#argv + 1] = '--rules'
		argv[#argv + 1] = BASELINE_RULES
	end
	argv[#argv + 1] = file
	notify('rattle fix: ' .. file, log.levels.INFO)
	fn.jobstart(argv, {
		cwd = fn.expand('%:p:h'),
		env = { PYTHONPATH = pythonpath() },
		on_exit = function(_, code, _)
			vim.schedule(function()
				if code == 0 or code == 1 then
					cmd('checktime')
					notify(('rattle fix exited with code %d'):format(code), log.levels.INFO)
				else
					notify(('rattle fix failed with code %d'):format(code), log.levels.ERROR)
				end
			end)
		end,
	})
end

buf_command('RattleFix', function()
	rattle_fix()
end, { desc = 'Apply Rattle autofixes to the current file' })

buf_command('RattleExplain', function(args)
	local rule = args.args
	if rule == '' then
		rule = fn.expand('<cword>')
	end
	cmd('split | terminal rattle explain ' .. fn.shellescape(rule))
end, { nargs = '?', desc = 'Explain a Rattle rule (default: word under cursor)' })

return M
