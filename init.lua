#!/usr/bin/env luajit
---@version >5.1
-- /qompassai/Diver/init.lua
-- Qompass AI Diver Init
-- Require order in this file is load order, not alphabetical (S-11 exception):
-- the sequence is semantic composition order; do not sort it.
--[[
Copyright (C) 2026 Qompass AI

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
--]]
-- --------------------------------------------------

local env = vim.env
local fn = vim.fn
local platform = require('utils.platform')
local is_windows = platform.is_windows
local l = vim.loader
vim.keymap.set('n', '<Space>', '<Nop>', {
	silent = true,
})
require('utils.options').setup_early()
if not is_windows then
	env.MOJO_STDLIB_PATH = platform.home_join('.local', 'share', 'mojo', '.pixi', 'envs', 'default', 'lib', 'mojo')
else
	env.MOJO_STDLIB_PATH = platform.home_join('AppData', 'Local', 'mojo', '.pixi', 'envs', 'default', 'lib', 'mojo')
end
l.enable()

-- Startup is composed from the lua/ subdirectories: each one owns its
-- wiring behind M.setup() (or self-wires at require time), so this file
-- only decides ORDER, never enumerates leaf modules.
--   early:    options, then config (everything reads it)
--   deferred: linters (first buffer read), games (first :Games use)
--   last:     ai (activates the agent stack), options late fixups
require('config.init').config({
	core = true,
	cicd = true,
	cloud = true,
	debug = false,
	edu = true,
	lang = true,
	nav = true,
	ui = true,
})
require('config.ui.render').setup()
require('security').setup() -- also wires security.pass, security.sshfs
require('dev').setup() -- also wires dev.git, dev.jj, dev.bootdev, dev.bsp, dev.scip
require('utils').setup() -- also wires nav, calendar, sync, snippets, tmux, notify
require('config.core.dap').setup()
require('config.core.formatters').setup()
require('config.mappings')

-- ---- deferred suite stubs + launcher --------------------------------
-- :Games, :GamesDoctor, :Tic80* and <Space>gd are config wiring, not
-- library code: they lived in utils/init.lua until the consolidation
-- finishing pass moved them beside this composition, so utils stays a
-- clean rock entry. Each stub deletes itself, loads the games suite
-- once, and re-dispatches so the genuine command executes with the
-- original arguments. :GamesDoctor and <Space>gd only run the
-- read-only health probes, so they need no setup.
local games_loaded = false
local function load_games()
	local games = require('games')
	if not games_loaded then
		games_loaded = true
		games.setup()
	end
	return games
end

vim.api.nvim_create_user_command('Games', function()
	vim.cmd('delcommand Games')
	load_games().show_menu()
end, {
	desc = 'Open a combined Aseprite/Godot/Redot/Unity/Unreal action menu',
})

vim.api.nvim_create_user_command('GamesDoctor', function()
	vim.cmd('checkhealth games')
end, {
	desc = "Report every engine's resolved binary/root (Aseprite/Godot/Redot/Unity/Unreal)",
})

vim.keymap.set('n', '<Space>gd', function()
	vim.cmd('checkhealth games')
end, {
	desc = "Games: report every engine's resolved binary/root",
})

vim.api.nvim_create_user_command('Tic80Run', function(cmd_opts)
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

vim.api.nvim_create_user_command('Tic80Stop', function()
	vim.cmd('delcommand Tic80Stop')
	load_games()
	vim.cmd('Tic80Stop')
end, {
	desc = 'TIC-80: stop the running cart',
})

vim.api.nvim_create_user_command('Tic80Watch', function()
	vim.cmd('delcommand Tic80Watch')
	load_games()
	vim.cmd('Tic80Watch')
end, {
	desc = 'TIC-80: toggle auto-restart on save',
})

require('launcher').setup()
require('plugin') -- self-wires via setup_plugins() at require time
require('perf').setup() -- event-loop lag sampler, autocmd cost tracker (:PerfLag, :PerfAutocmd)
require('comms').setup() -- mail, clients
require('research') -- self-wires at require time
require('tools').setup() -- also wires tools.video (:VideoTokens)
require('types') -- annotation modules only

-- config.data is optional: wire it when present.
local ok_data, config_data = pcall(require, 'config.data')
if ok_data and type(config_data) == 'table' and type(config_data.setup) == 'function' then
	config_data.setup()
end

-- Linters stay deferred until the first buffer read (startup performance).
vim.api.nvim_create_autocmd('BufReadPre', {
	once = true,
	group = vim.api.nvim_create_augroup('DiverDeferLinters', { clear = true }),
	callback = function()
		local ok, linters = pcall(require, 'linters')
		if ok and type(linters) == 'table' and type(linters.setup) == 'function' then
			pcall(linters.setup)
		end
		local ok2, core_lint = pcall(require, 'config.core.lint')
		if ok2 and type(core_lint) == 'table' and type(core_lint.setup) == 'function' then
			pcall(core_lint.setup)
		end
	end,
})
require('utils.options').setup_late()
require('ai').setup() -- last; also wires ai.herd.personas
