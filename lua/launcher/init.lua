-- /qompassai/Diver/lua/launcher/init.lua
-- Qompass AI Diver Launcher
---@module 'launcher'
-- The TUI-app launcher (Owner spec 2026-12-29): <leader>t opens a
-- floating, live-filtering menu over the user-owned registry at
-- <config_home>/launcher/apps.json (launcher.registry); Enter runs
-- the app in a floating terminal (config.ui.float, reused as
-- menumap uses it); app exit or menu close returns to normal mode
-- in the origin buffer with nothing left hanging.
-- <leader>t census (F-2, Owner ruling 2026-12-29 06:28 PT):
-- "<leader>t is the launcher -- re-home genmap's tt/tT/tn". Genmap's
-- test family moved to <leader>z (zt/zT/zn, suffixes preserved);
-- render's <leader>tm was not named in the ruling and is NOT
-- displaced. Bare <leader>t is installed directly (not through
-- config.mappings._core) so the module stays self-contained for its
-- rock; the mapping is global because launching an app is a
-- session-level act, meaningful from any buffer incl. a blank one.
-- Menumap (<leader>m) is NOT retired by this module (programme gate
-- exception 1): it stands until the Owner says otherwise.
-- First run: setup()/open() create NO file. The menu opens in its
-- empty state; E writes the {version:1, apps:[]} skeleton and opens
-- it; saving it fires the BufWritePost reload below.
-- SPDX-License-Identifier: Apache-2.0
local api = vim.api
local fn = vim.fn
local menu = require('launcher.menu')
local registry = require('launcher.registry')

local M = {}
M.pure = {
	validate_registry = registry.pure.validate_registry,
	resolve_dir = registry.pure.resolve_dir,
	launch_argv = registry.pure.launch_argv,
	filter = menu.pure.filter,
	adapt = menu.pure.adapt,
}

local FLOAT_ID = 'launcher-app'
local OWNER = 'launcher'

-- Project markers for the 'root' directory behaviour; the same set
-- menumap and config.nav.fzf root their sessions by (carried copy --
-- Leg F §4 names the triplication; no fourth home is invented).
local ROOT_MARKERS = {
	'.git',
	'Cargo.toml',
	'flake.nix',
	'go.mod',
	'package.json',
	'pyproject.toml',
}

---@type table? the single session: origin + generation + float
local session = nil
---@type table? the lazily built config.ui.float instance
local float_instance = nil
---@type { cmd: string[], cwd: string }?
local current = nil
---@type string keymap lhs, or false when disabled
local keymap_lhs = '<leader>t'
---@type integer? augroup id owned by setup()
local augroup = nil
---@type integer monotonic session generation (stale-callback guard)
local generation_counter = 0

---@param bufnr integer
---@return string?
local function project_root(bufnr)
	local name = api.nvim_buf_get_name(bufnr)
	local start = name ~= '' and vim.fs.dirname(name) or fn.getcwd()
	return vim.fs.root(start, ROOT_MARKERS)
end

---@param message string
---@param level integer?
local function notify(message, level)
	vim.notify('Launcher: ' .. message, level or vim.log.levels.INFO)
end

---Restore the origin window and assert normal mode there. The
---explicit stopinsert is the lifecycle contract (Leg F §2.4.4):
---menumap restores the window but never asserts the mode.
---@param state table session snapshot
local function restore_origin(state)
	if api.nvim_win_is_valid(state.origin_win) then
		api.nvim_set_current_win(state.origin_win)
	end
	vim.cmd.stopinsert()
end

---Close the menu session without launching. Idempotent.
local function close_menu()
	if session == nil then
		return
	end
	local state = session
	session = nil
	menu.close()
	restore_origin(state)
end

---Launch one entry in the float. Returns true only when the float
---opened; a missing binary or a failed jobstart leaves the caller
---(the menu) exactly as it was, with nothing left hanging.
---@param entry table registry entry
---@return boolean launched
local function launch(entry)
	if registry.pure.executable(entry) == nil then
		notify(('%s is not installed: %s'):format(entry.name, entry.cmd[1]), vim.log.levels.WARN)
		return false
	end
	assert(session ~= nil, 'launch requires an open menu session')
	local state = session
	session = nil
	menu.close()
	local root = project_root(state.origin_buf)
	local cwd = registry.pure.resolve_dir(entry.dir, root, fn.getcwd(), fn.expand('~'))
	current = { cmd = registry.pure.launch_argv(entry), cwd = cwd }
	if float_instance == nil then
		float_instance = require('config.ui.float').setup({
			cmd = function()
				return current.cmd
			end,
			cwd = function()
				return current.cwd
			end,
			window = { width = 0.95, height = 0.92, title = ' ' .. entry.name .. ' ' },
		})
	end
	local ok, err = float_instance.open({ id = FLOAT_ID })
	if not ok then
		-- Launch failure after the float opened: close it and wipe
		-- its buffer (dev.apps' rule, Leg F §2.4.5) -- no empty
		-- terminal float survives a failed launch.
		float_instance.close(FLOAT_ID)
		local term = float_instance.terms[FLOAT_ID]
		if term and term.buf and api.nvim_buf_is_valid(term.buf) then
			api.nvim_buf_delete(term.buf, { force = true })
		end
		restore_origin(state)
		notify(tostring(err), vim.log.levels.ERROR)
		return false
	end
	local generation = state.generation
	local term = float_instance.terms[FLOAT_ID]
	if term and term.buf and api.nvim_buf_is_valid(term.buf) then
		local term_buffer = term.buf
		api.nvim_create_autocmd('TermClose', {
			buffer = term_buffer,
			once = true,
			callback = function()
				vim.schedule(function()
					-- Stale-callback guard: a newer session owns the
					-- float now; this exit is not theirs to close.
					if session ~= nil and session.generation ~= generation then
						return
					end
					float_instance.close(FLOAT_ID)
					if api.nvim_buf_is_valid(term_buffer) then
						api.nvim_buf_delete(term_buffer, { force = true })
					end
					restore_origin(state)
				end)
			end,
		})
	end
	return true
end

---Open a path for editing with a structured Ex command (paths with
---bars/spaces cannot become commands), creating parent dirs first.
---@param path string
local function edit_path(path)
	local dir = vim.fs.dirname(path)
	if fn.isdirectory(dir) ~= 1 then
		fn.mkdir(dir, 'p')
	end
	api.nvim_cmd({ cmd = 'edit', args = { path }, magic = { file = false, bar = false } }, {})
end

---The menu sink: the acts the menu reports (Leg F §2.2 shape).
---@return table sink
local function make_sink()
	return {
		launch = function(entry)
			return launch(entry)
		end,
		edit_config = function(entry)
			close_menu()
			edit_path(registry.expand(entry.config))
		end,
		edit_registry = function()
			local ok, err = registry.ensure_skeleton()
			if not ok then
				notify(tostring(err), vim.log.levels.ERROR)
				return
			end
			close_menu()
			edit_path(registry.path())
		end,
		reload = function()
			local entries, err = registry.reload()
			menu.refresh(entries, err)
		end,
		close = function()
			close_menu()
		end,
	}
end

---Open the launcher menu (the <leader>t / :Launcher act).
function M.open()
	if session ~= nil then
		close_menu()
	end
	if not registry.loaded() then
		local _, err = registry.load()
		if err ~= nil then
			notify(err, vim.log.levels.WARN)
		end
	end
	generation_counter = generation_counter + 1
	session = {
		origin_win = api.nvim_get_current_win(),
		origin_buf = api.nvim_get_current_buf(),
		generation = generation_counter,
	}
	menu.open({
		entries = registry.entries(),
		registry_path = registry.path(),
		status = nil,
		sink = make_sink(),
	})
end

---Re-read the registry from disk; last-good survives a bad edit.
---@return table[] entries, string? err
function M.reload()
	local entries, err = registry.reload()
	if err ~= nil then
		notify(err, vim.log.levels.WARN)
	else
		notify(('reloaded %d app(s)'):format(#entries))
	end
	return entries, err
end

---A read-only snapshot of the session state (the spec surface for
---the lifecycle contract).
---@return table? state
function M.pure.session_state()
	if session == nil then
		return nil
	end
	return {
		origin_win = session.origin_win,
		origin_buf = session.origin_buf,
		generation = session.generation,
		menu_open = menu.is_open(),
	}
end

---Wire the mapping, the command, and the reload autocmd.
---Idempotent: calls its own teardown() first (menumap pattern).
---@param opts? table { registry_path?: string, keymap?: string|false,
---  helper?: table }
function M.setup(opts)
	opts = opts or {}
	assert(type(opts) == 'table', 'launcher setup options must be a table')
	M.teardown()
	if opts.helper ~= nil then
		registry.set_helper(opts.helper)
	end
	if opts.registry_path ~= nil then
		registry.set_path(opts.registry_path)
	end
	if opts.keymap == nil then
		keymap_lhs = '<leader>t'
	else
		keymap_lhs = opts.keymap
	end
	if keymap_lhs ~= false then
		vim.keymap.set('n', keymap_lhs, function()
			M.open()
		end, { desc = 'App launcher' })
	end
	api.nvim_create_user_command('Launcher', function()
		M.open()
	end, { desc = 'Open the app launcher menu' })
	augroup = api.nvim_create_augroup('Launcher', { clear = true })
	api.nvim_create_autocmd('BufWritePost', {
		group = augroup,
		pattern = registry.path(),
		callback = function()
			local entries, err = registry.reload()
			if err ~= nil then
				notify(err, vim.log.levels.WARN)
			else
				notify(('reloaded %d app(s)'):format(#entries))
			end
		end,
	})
	api.nvim_create_autocmd('VimLeavePre', {
		group = augroup,
		callback = function()
			M.teardown()
		end,
	})
end

---Remove the mapping/command/augroup and close any session.
---Idempotent; safe to call twice.
function M.teardown()
	if session ~= nil then
		local state = session
		session = nil
		menu.close()
		if float_instance ~= nil and float_instance.is_open(FLOAT_ID) then
			float_instance.close(FLOAT_ID)
		end
		if api.nvim_win_is_valid(state.origin_win) then
			api.nvim_set_current_win(state.origin_win)
		end
	end
	if keymap_lhs ~= false and type(vim.keymap) == 'table' and type(vim.keymap.del) == 'function' then
		pcall(vim.keymap.del, 'n', keymap_lhs)
	end
	pcall(api.nvim_del_user_command, 'Launcher')
	if augroup ~= nil then
		pcall(api.nvim_delete_augroup_by_id, augroup)
		augroup = nil
	end
end

return M
