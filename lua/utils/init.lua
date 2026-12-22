-- /qompassai/Diver/lua/utils/init.lua
-- Qompass AI Diver Utils
---@module 'utils'
--
-- Requiring this module stays cheap: only ddx (one autocmd) is eager.
-- Everything else below loads its suite on first use, so Unreal tooling
-- is never active while doing Salesforce work.
local api = vim.api

local M = {} ---@version JIT

local function safe_require(module)
	local ok, result = pcall(require, module)
	if not ok then
		vim.notify('Failed to load ' .. module .. ': ' .. tostring(result), vim.log.levels.WARN)
		return nil
	end
	return result
end

--- Build a loader that requires `modname` and runs `setup(mod)` exactly once,
--- however often the loader is called. Used for suites whose setup registers
--- user commands: the stub entry points below delete themselves and let the
--- real setup re-create them.
---@param modname string
---@param setup fun(mod: table)
---@return fun(): table
local function ensure(modname, setup)
	local done = false
	return function()
		local mod = require(modname)
		if not done then
			done = true
			setup(mod)
		end
		return mod
	end
end

-- ---- games ------------------------------------------------------------
-- :GamesDoctor and <Space>gd only run the read-only health probes, so they
-- need no setup. :Games needs the full suite: the stub deletes itself so the
-- real setup() can register the genuine :Games command, then opens the menu.
local load_games = ensure('games', function(g)
	g.setup()
end)

api.nvim_create_user_command('Games', function()
	vim.cmd('delcommand Games')
	load_games().show_menu()
end, {
	desc = 'Open a combined Aseprite/Godot/Redot/Unity/Unreal action menu',
})

api.nvim_create_user_command('GamesDoctor', function()
	vim.cmd('checkhealth games')
end, {
	desc = "Report every engine's resolved binary/root (Aseprite/Godot/Redot/Unity/Unreal)",
})

vim.keymap.set('n', '<Space>gd', function()
	vim.cmd('checkhealth games')
end, {
	desc = "Games: report every engine's resolved binary/root",
})

-- ---- tic80 ------------------------------------------------------------
-- The TIC-80 kit documentation has Matt run :Tic80Run directly, but the
-- genuine commands only exist after the games suite setup. These stubs
-- mirror the :Games pattern: each deletes itself, loads the suite (setup
-- runs once via load_games), then re-dispatches so the genuine command
-- executes with the original arguments.
api.nvim_create_user_command('Tic80Run', function(cmd_opts)
	vim.cmd('delcommand Tic80Run')
	load_games()
	if cmd_opts.args ~= '' then
		vim.cmd('Tic80Run ' .. cmd_opts.args)
	else
		vim.cmd('Tic80Run')
	end
end, {
	nargs = '?',
	complete = 'file',
	desc = 'TIC-80: run a cart (.tic) or script (.lua); defaults to the current file',
})

api.nvim_create_user_command('Tic80Stop', function()
	vim.cmd('delcommand Tic80Stop')
	load_games()
	vim.cmd('Tic80Stop')
end, {
	desc = 'TIC-80: stop the running cart',
})

api.nvim_create_user_command('Tic80Watch', function()
	vim.cmd('delcommand Tic80Watch')
	load_games()
	vim.cmd('Tic80Watch')
end, {
	desc = 'TIC-80: toggle auto-restart on save',
})

-- ---- android ----------------------------------------------------------
-- Suite setup registers :Android, :AndroidAction and the per-action
-- commands. The stub below loads it on first use; opening an Android
-- project file does the same, so the per-action commands exist without
-- invoking :Android first. Emulator start/stop are commands only -
-- :AndroidstartEmulator / :AndroidstopEmulator, registered by suite
-- setup from the action list (the generated family is camelCase:
-- actions.snake_to_pascal uppercases only the letters after
-- underscores), plus :AndroidAction and the :Android menu - and have
-- no keymaps (Owner ruling 2026-12-18). They need no stubs here:
-- dev/init.lua loads the suite at startup, so the real commands
-- always exist.
local load_android = ensure('dev.apps.android', function(a)
	a.setup()
end)

api.nvim_create_user_command('Android', function()
	vim.cmd('delcommand Android')
	load_android().show_menu()
end, {
	desc = 'Open Android action menu',
})

--- Mirrors the keymaps from dev/apps/android/commands.lua setup_keymaps(), which
--- stays the source of truth for what each key does. The <leader>b group
--- (b for build) is gated to Android projects: the stubs install
--- buffer-locally, only in buffers whose project root carries an Android
--- marker, so the group does not exist outside Android work (Owner
--- ruling 2026-12-18). The markers are the ones the suite's own tooling
--- keys on: a Gradle settings file (the suite's gradle readers), the
--- app manifest (the lazy-load autocmd below) and the Gradle wrapper
--- (util.find_gradlew). Same list as ROOT_MARKERS in
--- dev/apps/android/commands.lua - keep the two in step.
local android_keymaps = {
	{ key = 'b', action = 'build_release', desc = 'Android: Build release' },
	{ key = 'c', action = 'clean', desc = 'Android: Clean project' },
	{ key = 'd', action = 'doctor', desc = 'Android: Run doctor' },
	{ key = 'r', action = 'run_debug', desc = 'Android: Run debug' },
	{ key = 's', action = 'capture_screen', desc = 'Android: Capture screen' },
}

require('utils.gated_commands').attach({
	group = 'AndroidKeymaps',
	root_markers = { 'settings.gradle', 'settings.gradle.kts', 'AndroidManifest.xml', 'gradlew' },
	register = function(bufnr)
		for _, spec in ipairs(android_keymaps) do
			vim.keymap.set('n', '<leader>b' .. spec.key, function()
				load_android()
				require('dev.apps.android.actions').run_action_by_id(spec.action)
			end, {
				buffer = bufnr,
				desc = spec.desc,
			})
		end
	end,
})

api.nvim_create_autocmd({ 'BufNewFile', 'BufReadPost' }, {
	pattern = { '*.gradle', '*.gradle.kts', 'AndroidManifest.xml' },
	once = true,
	callback = function()
		load_android()
	end,
	desc = 'Lazy-load the Android tool suite in Android projects',
})

-- ---- cargo ------------------------------------------------------------
-- dev/cargo/init.lua registers its commands inside setup(). The stubs below
-- load it on first use; any buffer inside a Cargo.toml tree does the same,
-- so the :Cargo family exists without invoking :Cargo first.
local load_cargo = ensure('dev.cargo', function(c)
	c.setup()
end)

api.nvim_create_user_command('Cargo', function(cmd_opts)
	vim.cmd('delcommand Cargo')
	load_cargo().cmd_cargo(cmd_opts)
end, {
	nargs = '*',
	desc = 'Run cargo in a floating terminal (loads dev.cargo)',
})

api.nvim_create_user_command('CargoDocs', function(cmd_opts)
	vim.cmd('delcommand CargoDocs')
	load_cargo().cmd_docs(cmd_opts)
end, {
	desc = 'Open the Cargo Book (loads dev.cargo)',
})

api.nvim_create_user_command('CargoUpdateCheck', function(cmd_opts)
	vim.cmd('delcommand CargoUpdateCheck')
	load_cargo().cmd_update_check(cmd_opts)
end, {
	desc = 'Rust toolchain update check (loads dev.cargo)',
})

api.nvim_create_user_command('CargoValidate', function(cmd_opts)
	vim.cmd('delcommand CargoValidate')
	load_cargo().cmd_validate(cmd_opts)
end, {
	desc = 'Cargo per-tool validation report (loads dev.cargo)',
})

api.nvim_create_autocmd({ 'BufNewFile', 'BufReadPost' }, {
	pattern = { 'Cargo.lock', 'Cargo.toml' },
	once = true,
	callback = function()
		load_cargo()
	end,
	desc = 'Lazy-load the Cargo suite in Rust projects',
})

-- ---- still-eager small utils ------------------------------------------
-- utils.codeactions was archived on 2026-12-18 (Owner ruling, temporary):
-- .archive/20261218-codeactions/ holds the module and its restore path.
M.ddx = require('utils.ddx')
M.dictionary = {
	path = vim.fn.stdpath('config') .. '/lua/research/dictionary',
	file = 'words.txt',
	load_words = function()
		local dict = vim.fn.stdpath('config') .. '/lua/research/dictionary/words.txt'
		local f = io.open(dict, 'r')
		if not f then
			vim.notify('Failed to open dictionary: ' .. dict, vim.log.levels.WARN)
			return {}
		end
		local t = {}
		for line in f:lines() do
			t[#t + 1] = line
		end
		f:close()
		return t
	end,
}
M.encoder = require('utils.encoder')
M.hledger = require('utils.hledger')
M.json = require('utils.json')
M.rpc = require('utils.rpc')
M.shell = require('utils.shell')

---Wire the eager utils suites. Called once from the top-level init.lua;
---kept here (rather than scattered leaf requires) so utils owns its children.
function M.setup()
	require('utils.autopairs').setup()
	require('utils.calendar').setup()
	require('utils.notify').setup()
	require('utils.outline').setup()
	require('utils.snippets').setup()
	require('utils.sync').setup()
	require('utils.table_toggle').setup({ auto_expand_on_save = true })
	require('utils.tmux').setup({ keymaps_enabled = false })
	require('utils.yankring').setup()
end

return M
