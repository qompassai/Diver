-- /qompassai/Diver/lua/config/mappings/menumap.lua
-- Qompass AI Diver Config Mappings Menumap
---@module 'config.mappings.menumap'
-- The TUI menu (Owner ruling 2026-12-18): <leader>m, from anywhere,
-- opens a picker over the TUI registry below; the chosen TUI runs
-- in a near-fullscreen floating terminal (config.ui.float) and the
-- float closes back to the originating buffer when the TUI exits.
-- Also exposed as :TuiMenu, so the selector is not tied to the key.
-- Adding a TUI is a one-row change to M.registry: a display name,
-- an argv, and a working-directory behaviour --
--   root  the project root of the current buffer (fzf's markers),
--         falling back to the current directory
--   cwd   the current directory
--   none  directory-neutral; launched from the home directory
-- <leader>m census at install time: no exact <leader>m map existed
-- anywhere in the config. The one family occupant is <leader>md
-- (config.lang.lua's global "Modernize deprecated Neovim APIs",
-- installed when the Lua language module sets up). The Owner's
-- ruling makes <leader>m itself the menu, so the map is installed
-- with the installer's recorded override: <leader>md is NOT
-- removed or shadowed -- it still fires on its full sequence --
-- but once the Lua module has loaded, bare <leader>m resolves
-- after 'timeoutlen', the standard prefix behaviour. core.report()
-- carries the override record.
-- The Phlow row: crates/phlow-tuios in the phlow repo is a library
-- (the TUI daemon/protocol layer) with no binary of its own and no
-- built artefact on this machine; Phlow's TUI is the installed
-- binary's `tui` subcommand, the same route :PhorgeTui drives, so
-- the row points at /opt/phlow/bin/phlow -- the path that runs.
-- SPDX-License-Identifier: Apache-2.0
local api = vim.api
local fn = vim.fn
local core = require('config.mappings._core')
local platform = require('utils.platform')

-- Estate /opt path first, bare PATH name as fallback.
local phlow_bin = platform.find({ '/opt/phlow/bin/phlow', 'phlow' }) or '/opt/phlow/bin/phlow'

local M = {}
local OWNER = 'menumap'
local FLOAT_ID = 'tui-menu'

-- Project markers for the 'root' directory behaviour; the same set
-- config.nav.fzf roots its sessions by.
local ROOT_MARKERS = {
	'.git',
	'Cargo.toml',
	'flake.nix',
	'go.mod',
	'package.json',
	'pyproject.toml',
}

---@class TuiRegistryEntry
---@field name string display name in the picker
---@field cmd string[] argv, executed without a shell
---@field dir 'root'|'cwd'|'none' working-directory behaviour

---The TUI registry. One row per TUI; keep it alphabetical.
---@type TuiRegistryEntry[]
M.registry = {
	{ name = 'Bacon', cmd = { 'bacon' }, dir = 'root' },
	{ name = 'Btop', cmd = { 'btop' }, dir = 'none' },
	{ name = 'Dust', cmd = { 'dust' }, dir = 'cwd' },
	{ name = 'Htop', cmd = { 'htop' }, dir = 'none' },
	{ name = 'Lazygit', cmd = { 'lazygit' }, dir = 'root' },
	{ name = 'Ncdu', cmd = { 'ncdu' }, dir = 'cwd' },
	{ name = 'Phlow TUI', cmd = { phlow_bin, 'tui' }, dir = 'cwd' },
	{ name = 'Ranger', cmd = { 'ranger' }, dir = 'cwd' },
	{ name = 'Tig', cmd = { 'tig' }, dir = 'root' },
	{ name = 'Yazi', cmd = { 'yazi' }, dir = 'cwd' },
}

M.pure = {}

---Resolve a row's working directory from plain state.
---@param dir 'root'|'cwd'|'none'
---@param root string? project root of the current buffer
---@param cwd string current directory
---@param home string home directory
---@return string
function M.pure.resolve_dir(dir, root, cwd, home)
	if dir == 'root' then
		return root or cwd
	end
	if dir == 'none' then
		return home
	end
	return cwd
end

---Validate registry rows; returns true, or nil plus the first
---defect. Keeps a one-row addition from breaking the menu silently.
---@param registry TuiRegistryEntry[]
---@return boolean|nil ok, string? err
function M.pure.validate_registry(registry)
	if type(registry) ~= 'table' or #registry == 0 then
		return nil, 'registry must be a non-empty list'
	end
	local seen = {}
	for index, entry in ipairs(registry) do
		if type(entry) ~= 'table' or type(entry.name) ~= 'string' or entry.name == '' then
			return nil, ('row %d: name must be a non-empty string'):format(index)
		end
		if seen[entry.name] then
			return nil, ('row %d: duplicate name %q'):format(index, entry.name)
		end
		seen[entry.name] = true
		if type(entry.cmd) ~= 'table' or #entry.cmd == 0 then
			return nil, ('row %d (%s): cmd must be a non-empty argv'):format(index, entry.name)
		end
		for position, word in ipairs(entry.cmd) do
			if type(word) ~= 'string' or word == '' then
				return nil, ('row %d (%s): cmd word %d must be a non-empty string'):format(index, entry.name, position)
			end
		end
		if entry.dir ~= 'root' and entry.dir ~= 'cwd' and entry.dir ~= 'none' then
			return nil, ('row %d (%s): dir must be root, cwd, or none'):format(index, entry.name)
		end
	end
	return true
end

-- The float instance is built once, with function-valued cmd/cwd
-- (config.ui.float evaluates them at open time), so one instance
-- serves every row. `current` is the launch in flight.
local float_instance = nil
---@type { cmd: string[], cwd: string }?
local current = nil

---@param bufnr integer
---@return string?
local function project_root(bufnr)
	local name = api.nvim_buf_get_name(bufnr)
	local start = name ~= '' and vim.fs.dirname(name) or fn.getcwd()
	return vim.fs.root(start, ROOT_MARKERS)
end

---@param entry TuiRegistryEntry
local function launch(entry)
	if fn.executable(entry.cmd[1]) ~= 1 then
		core.notify(entry.name .. ' is not installed: ' .. entry.cmd[1])
		return
	end
	local origin_window = api.nvim_get_current_win()
	local origin_buffer = api.nvim_get_current_buf()
	current = {
		cmd = entry.cmd,
		cwd = M.pure.resolve_dir(entry.dir, project_root(origin_buffer), fn.getcwd(), fn.expand('~')),
	}
	if float_instance == nil then
		float_instance = require('config.ui.float').setup({
			cmd = function()
				return current.cmd
			end,
			cwd = function()
				return current.cwd
			end,
			window = { width = 0.95, height = 0.92, title = ' TUI menu ' },
		})
	end
	local ok, err = float_instance.open({ id = FLOAT_ID })
	if not ok then
		core.notify('TUI menu: ' .. tostring(err))
		return
	end
	-- One-shot semantics over the toggle machinery: when the TUI
	-- exits, close the float, wipe its buffer (so the next launch
	-- starts a fresh process), and land back on the origin buffer.
	local term = float_instance.terms[FLOAT_ID]
	if term and term.buf and api.nvim_buf_is_valid(term.buf) then
		local term_buffer = term.buf
		api.nvim_create_autocmd('TermClose', {
			buffer = term_buffer,
			once = true,
			callback = function()
				vim.schedule(function()
					float_instance.close(FLOAT_ID)
					if api.nvim_buf_is_valid(term_buffer) then
						api.nvim_buf_delete(term_buffer, { force = true })
					end
					if api.nvim_win_is_valid(origin_window) then
						api.nvim_set_current_win(origin_window)
					end
				end)
			end,
		})
	end
end

---Open the TUI selector (the <leader>m / :TuiMenu act).
function M.open()
	local bufnr = api.nvim_get_current_buf()
	local items = {}
	for _, entry in ipairs(M.registry) do
		items[#items + 1] = {
			label = entry.name,
			run = function()
				launch(entry)
			end,
		}
	end
	core.select(bufnr, items, 'TUI menu:')
end

function M.setup()
	M.teardown()
	core.install(OWNER, 0, {
		{
			lhs = '<Leader>m',
			desc = 'TUI menu',
			override = true,
			rhs = function()
				M.open()
			end,
		},
	})
	api.nvim_create_user_command('TuiMenu', function()
		M.open()
	end, { desc = 'Pick a TUI and run it in a floating terminal' })
end

function M.teardown()
	core.teardown(OWNER)
end

return M
