-- /qompassai/Diver/lua/plugin/init.lua
-- Qompass AI Diver Plugins Init
---@module 'plugin'
local add = vim.pack.add
local api = vim.api
local update = vim.pack.update

---@param x string
---@return string
local gh = function(x)
	return 'https://github.com/' .. x
end

local M = {}

vim.opt.packpath = vim.opt.runtimepath:get()

-- Every spec below sets all four vim.pack.Spec fields explicitly
-- (verified against runtime/lua/vim/pack.lua, NVIM v0.13.0-dev):
--   src     string (required)   clone URI
--   name    string              install directory name (defaults to repo basename)
--   version string|VersionRange branch, tag, or commit hash;
--                              nil tracks the repository's default branch
--   data    any                 arbitrary data, carried through untouched by vim.pack
--
-- NOTE: `branch`, `keys`, `hook`, and `update` are NOT vim.pack.Spec fields and
-- are silently ignored by vim.pack.add. Per-plugin setup lives in the
-- `plugin_setup` table below (keyed by spec src), keymaps are created with
-- vim.keymap.set, and branch pins are expressed with `version`.
-- Specs sort by src string, case-insensitively (S-14).
local plugins = {
	{
		src = gh('EdenEast/nightfox.nvim'),
		name = 'nightfox.nvim',
		version = 'main',
		data = nil,
	},
	{
		src = gh('folke/which-key.nvim'),
		name = 'which-key.nvim',
		version = 'main',
		data = nil,
	},
	{
		src = gh('nvim-neotest/neotest'),
		name = 'neotest',
		version = '27bf921498043f7ecd821d6db68d05de244bbd02',
		data = nil,
	},
	{
		src = gh('MisanthropicBit/neotest-busted'),
		name = 'neotest-busted',
		version = '9efddcee53d255cef8937541808eccd464772f80',
		data = nil,
	},
	{
		src = gh('nvim-neotest/nvim-nio'),
		name = 'nvim-nio',
		version = 'edcc181a875301dd21840189aa2f2f9ad69fc172',
		data = nil,
	},
	{
		src = gh('nvim-treesitter/nvim-treesitter'),
		name = 'nvim-treesitter',
		version = 'main',
		data = nil,
	},
	{
		src = gh('nvim-treesitter/nvim-treesitter-textobjects'),
		name = 'nvim-treesitter-textobjects',
		version = 'main',
		data = nil,
	},
	-- markdown-preview.nvim: restored from the live surface (migration
	-- step M-2) — buffer-local :MarkdownPreview* on markdown buffers.
	{
		src = gh('iamcco/markdown-preview.nvim'),
		name = 'markdown-preview.nvim',
		version = 'master',
		data = nil,
	},
	-- octo.nvim and the three already-locked plugins it requires at load
	-- time (plenary, fzf-lua as its picker, nvim-web-devicons for the
	-- file panel). Their revisions are the nvim-pack-lock.json entries;
	-- version is omitted where the lock records none (default branch).
	{
		src = gh('ibhagwan/fzf-lua'),
		name = 'fzf-lua',
		version = nil,
		data = nil,
	},
	{
		src = gh('nvim-lua/plenary.nvim'),
		name = 'plenary.nvim',
		version = 'master',
		data = nil,
	},
	{
		src = gh('nvim-tree/nvim-web-devicons'),
		name = 'nvim-web-devicons',
		version = nil,
		data = nil,
	},
	{
		src = gh('pwntester/octo.nvim'),
		name = 'octo.nvim',
		version = 'master',
		data = nil,
	},
}

-- Lazy-loaded plugins: deferred until after startup to reduce init time.
local lazy_plugins = {
	{
		src = gh('vyfor/cord.nvim'),
		name = 'cord.nvim',
		version = 'master',
		data = {
			event = 'BufEnter',
			config = function()
				local opts = {}
				require('config.ui.themes').cord_setup(opts)
			end,
		},
	},
}

-- Post-install setup, keyed by spec src. Each entry runs after vim.pack.add
-- has loaded the plugin (see M.setup_plugins). Sorted alphabetically by src.
local plugin_setup = {}
plugin_setup[gh('iamcco/markdown-preview.nvim')] = function()
	-- The preview server is a prebuilt binary the plugin fetches on
	-- demand via mkdp#util#install(); vim.pack specs have no build hook,
	-- so fetch it here, once, on the first startup after the spec lands.
	local bin = vim.fn.stdpath('data') .. '/site/pack/core/opt/markdown-preview.nvim/app/bin/markdown-preview-linux'
	if vim.fn.filereadable(bin) == 0 then
		pcall(vim.fn['mkdp#util#install'], true)
	end
end

plugin_setup[gh('nvim-neotest/neotest')] = function()
	require('dev.neotest').setup()
end

plugin_setup[gh('nvim-treesitter/nvim-treesitter')] = function()
	require('config.core.tree').treesitter()
end

plugin_setup[gh('nvim-treesitter/nvim-treesitter-textobjects')] = function()
	require('config.core.tree').textobjects()
end

-- Octo's setup lives in dev.octo (config, D-1304 merge governance,
-- :OctoMerge, <leader>o* browse maps). It is driven from here, not from
-- dev.setup(): init.lua runs dev.setup() before require('plugin'), when
-- octo is not on the runtimepath yet.
plugin_setup[gh('pwntester/octo.nvim')] = function()
	require('dev.octo').setup()
end

function M.bootstrap()
	local ok, errors = M.validate_specs()
	if not ok then
		for _, err in ipairs(errors) do
			vim.notify(err, vim.log.levels.ERROR, {
				title = 'vim.pack spec validation',
			})
		end
		return
	end

	add(plugins, {
		confirm = false,
		load = true,
	})

	M.setup_plugins()
	-- Defer lazy plugins until after UI is ready (reduces startup time)
	vim.api.nvim_create_autocmd('VimEnter', {
		once = true,
		callback = function()
			vim.schedule(function()
				add(lazy_plugins, {
					confirm = false,
					load = true,
				})
				for _, spec in ipairs(lazy_plugins) do
					local setup = plugin_setup[spec.src]
					if type(setup) == 'function' then
						pcall(setup)
					end
					if spec.data and type(spec.data.config) == 'function' then
						pcall(spec.data.config)
					end
				end
			end)
		end,
		desc = 'Load deferred plugins after startup',
	})
end

function M.setup_plugins()
	for _, spec in ipairs(plugins) do
		local setup = plugin_setup[spec.src]
		if type(setup) == 'function' then
			local ok, err = pcall(setup)
			if not ok then
				vim.schedule(function()
					vim.notify('Plugin setup failed for ' .. spec.src .. ': ' .. tostring(err), vim.log.levels.ERROR, {
						title = 'vim.pack',
					})
				end)
			end
		end
	end
end

--- The deferred (lazy) spec list. Exported for tooling
--- (scripts/check_registries.lua reads the full declared plugin set
--- through the loader instead of parsing this file).
---@return table[]
function M.lazy_specs()
	return lazy_plugins
end

--- The plugin_setup table's source keys, sorted: which declared
--- plugins carry a post-install setup hook in this module.
---@return string[]
function M.setup_sources()
	local sources = {}
	for src in pairs(plugin_setup) do
		sources[#sources + 1] = src
	end
	table.sort(sources)
	return sources
end

---@return table[]
function M.specs()
	return plugins
end

--- Validate every spec in `plugins` and `lazy_plugins` against the real
--- vim.pack.Spec contract: src (required https URL), name (required string, S-14),
--- version (optional string or vim.VersionRange), data (anything).
---@return boolean ok
---@return string[] errors
function M.validate_specs()
	local errors = {}

	---@param spec table
	---@param i integer
	---@param label string
	local function check(spec, i, label)
		if type(spec) ~= 'table' then
			errors[#errors + 1] = ('%s[%d] is not a table'):format(label, i)
			return
		end
		if type(spec.src) ~= 'string' or spec.src == '' then
			errors[#errors + 1] = ('%s[%d] is missing a valid src'):format(label, i)
		elseif not spec.src:match('^https://') then
			errors[#errors + 1] = ('%s[%d].src is not a URL: %s'):format(label, i, spec.src)
		end
		if type(spec.name) ~= 'string' or spec.name == '' then
			errors[#errors + 1] = ('%s[%d].name must be an explicit non-empty string (S-14)'):format(label, i)
		end
		if spec.version ~= nil and type(spec.version) ~= 'string' and type(spec.version) ~= 'table' then
			errors[#errors + 1] = ('%s[%d].version has invalid type'):format(label, i)
		end
	end

	for i, spec in ipairs(plugins) do
		check(spec, i, 'plugins')
	end
	for i, spec in ipairs(lazy_plugins) do
		check(spec, i, 'lazy_plugins')
	end

	return #errors == 0, errors
end

api.nvim_create_user_command('PackAdd', function(opts)
	if opts.args == '' then
		vim.notify('Usage: :PackAdd <github-user>/<repo>', vim.log.levels.WARN)
		return
	end
	local repo = opts.args
	local spec = {
		src = gh(repo),
	}
	if type(spec.src) ~= 'string' or spec.src == '' then
		vim.notify('PackAdd failed: invalid src for ' .. repo, vim.log.levels.ERROR)
		return
	end
	local ok, err = pcall(function()
		add({
			spec,
		}, {
			confirm = false,
			load = true,
		})
	end)
	if not ok then
		vim.notify('PackAdd failed: ' .. tostring(err), vim.log.levels.ERROR)
		return
	end
	vim.notify('Plugin added: ' .. repo, vim.log.levels.INFO)
end, {
	nargs = 1,
	desc = 'Add a new plugin from GitHub',
})

api.nvim_create_user_command('PackUpdate', function()
	vim.notify('Opening plugin update confirmation buffer…', vim.log.levels.INFO)
	update()
	api.nvim_create_autocmd('BufWritePost', {
		pattern = '*',
		once = true,
		callback = function(ev)
			if ev.buf and vim.bo[ev.buf].buftype == 'acwrite' then
				vim.notify('Plugins updated successfully!', vim.log.levels.INFO)
			end
		end,
	})
end, {
	desc = 'Update all vim.pack plugins (interactive - :write to confirm)',
})

api.nvim_create_user_command('PackUpdateAuto', function()
	vim.notify('Updating plugins (auto-confirm)…', vim.log.levels.INFO)
	local ok, err = pcall(function()
		update(nil, { confirm = true })
	end)
	if ok then
		vim.notify('Plugins updated successfully!', vim.log.levels.INFO)
	else
		vim.notify('Plugin update failed: ' .. tostring(err), vim.log.levels.ERROR)
	end
end, {
	desc = 'Update all vim.pack plugins (auto-confirm, no interaction)',
})

M.bootstrap()
return M
