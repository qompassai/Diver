-- /qompassai/Diver/lua/project/phorge/init.lua
-- Qompass AI Diver Phorge
---@module 'project.phorge'
-- Phorge: the project-creation panel. setup() wires the project
-- loader and the :PhorgeInfo command; open() loads the wannier
-- catalogue of record and opens the panel. All choices are
-- assisted through the config's own MCP client (see assists.lua);
-- generation writes repo-local configuration only and pushes
-- nothing.
--
-- Since 2026-12-18 Phorge is also Diver's front-end for Phlow, the
-- estate's agent runtime: lua/project/phorge/phlow.lua drives the
-- installed phlow binary's real surface (status, lane board, named
-- checks, run, tui) behind :Phorge / :PhorgeStatus / :PhorgeBoard /
-- :PhorgeCheck / :PhorgeRun / :PhorgeTui / :PhorgeConfig, and
-- M.open_phlow() is the front door (<leader>nd). The creation panel
-- below is unchanged and stays reachable as M.open() / :PhorgeNew
-- (<leader>nn). The versioned socket API ai.phlow speaks has no
-- endpoint in Phlow 1.0.0; phlow.lua names that gap rather than
-- faking a session surface.
--
-- Selection also reaches Phlow directly: M.open_phlow_new()
-- (:PhorgePhlowNew, <leader>nP) picks one entry from the full
-- wannier store catalogue and hands it to phlow_run through
-- the config's own MCP client (see handoff.lua).
-- SPDX-License-Identifier: Apache-2.0
local assists = require('project.phorge.assists')
local catalogue = require('project.phorge.catalogue')
local generate = require('project.phorge.generate')
local handoff = require('project.phorge.handoff')
local loader = require('project.phorge.loader')
local panel = require('project.phorge.panel')
local writing = require('project.phorge.writing')
local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local fn = vim.fn

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local ACCOUNT_BY_LANE = { ntranch = 'ntranch', qompass = 'qompassai' }

local config = nil ---@type table|nil
local setup_done = false

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Default configuration; every path expandable and overridable.
---@return table
local function defaults()
	local home = fn.expand('~')
	return {
		lane_roots = {
			ntranch = home .. '/.GH/NTRanch',
			qompass = home .. '/.GH/Qompass',
		},
		ref = 'origin/main',
		skill_dirs = {
			home .. '/.config/nvim/.agents/skills',
			home .. '/.config/nvim/skills',
			home .. '/.agents/skills',
			home .. '/.claude/skills',
		},
		wannier_dir = home .. '/.GH/Qompass/wannier',
	}
end

---Run generation for one confirmed panel selection.
---@param selection table Panel selection (see panel.lua).
local function run_generation(selection)
	assert(config ~= nil, 'forge setup must run before generation')
	local lane_root = config.lane_roots[selection.lane]
	local target = lane_root .. '/' .. selection.name
	local function on_result(result, err)
		if result == nil then
			vim.notify('Phorge: generation failed: ' .. tostring(err), vim.log.levels.ERROR)
			return
		end
		local note = ('Phorge: created %s (%d files)'):format(result.target, result.files)
		if #result.spine_missing > 0 then
			note = note
				.. ('; CELL DEFECT — spine paths missing: %s'):format(table.concat(result.spine_missing, ', '))
		end
		vim.notify(note, vim.log.levels.INFO)
	end
	if selection.writing ~= nil then
		local spec = selection.writing
		local keymaps = loader.keymap_set(
			fn.stdpath('config'),
			writing.format_language(spec.format),
			spec.journal_key or spec.funder
		)
		generate.generate_writing({
			account = ACCOUNT_BY_LANE[selection.lane],
			degradations = selection.degradations,
			description = selection.description,
			keymaps = keymaps,
			lane = selection.lane,
			name = selection.name,
			sha = selection.sha,
			target_dir = target,
			writing = spec,
		}, on_result)
		return
	end
	local cell = selection.cell
	local keymaps = loader.keymap_set(fn.stdpath('config'), cell.language, cell.framework)
	local opts = {
		account = ACCOUNT_BY_LANE[selection.lane],
		cell = cell,
		degradations = selection.degradations,
		description = selection.description,
		keymaps = keymaps,
		lane = selection.lane,
		mcps = selection.mcps,
		name = selection.name,
		sha = selection.sha,
		skills = selection.skills,
		target_dir = target,
		wannier_dir = config.wannier_dir,
	}
	generate.generate(opts, on_result)
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Open the forge panel.
function M.open()
	if config == nil then
		M.setup()
	end
	assert(config ~= nil, 'forge configuration missing')
	local loaded, err = catalogue.load(config.wannier_dir, config.ref)
	if loaded == nil then
		vim.notify('Phorge: catalogue unavailable: ' .. tostring(err), vim.log.levels.ERROR)
		return
	end
	local state = panel.new_state(loaded.cells, loaded.sha)
	local lane_roots = { config.lane_roots.qompass, config.lane_roots.ntranch }
	local ctx = {
		assists = {
			check_name = function(name, callback)
				assists.check_name(name, lane_roots, callback)
			end,
			fetch_questions = function(cell, callback)
				catalogue.fetch_questions(config.wannier_dir, cell, callback)
			end,
			fetch_doc = function(cell, relpath, callback)
				catalogue.fetch_doc(config.wannier_dir, cell, relpath, callback)
			end,
			fetch_docs = function(cell, callback)
				catalogue.fetch_docs(config.wannier_dir, cell, callback)
			end,
			list_mcps = function(callback)
				assists.list_mcps(callback)
			end,
			list_skills = function(callback)
				assists.list_skills(config.skill_dirs, callback)
			end,
			search_official_mcps = function(query, callback)
				assists.search_official_mcps(query, callback)
			end,
		},
		on_generate = run_generation,
	}
	panel.open(state, ctx)
end

---Open the Phlow front-end dashboard (project.phorge.phlow).
---Phorge's front door since 2026-12-18; the creation panel
---(M.open) remains as the :PhorgeNew sub-surface.
function M.open_phlow()
	require('project.phorge.phlow').open_status()
end

---Pick one entry from the wannier store catalogue and hand
---the selection to Phlow (project.phorge.handoff).
---@param query? string Optional plain-text pre-filter.
function M.open_phlow_new(query)
	handoff.open(query)
end

---Wire the loader and commands. Idempotent.
---@param opts? table Overrides for the defaults.
function M.setup(opts)
	if setup_done then
		return
	end
	config = vim.tbl_deep_extend('force', defaults(), opts or {})
	loader.setup()
	vim.api.nvim_create_user_command('PhorgeInfo', function()
		vim.notify(loader.status())
	end, { desc = 'Show the active Phorge project' })
	-- The Phlow front-end registers its own :Phorge* commands; the
	-- creation panel gets a named alias so :Phorge itself can be the
	-- front door without losing the panel.
	require('project.phorge.phlow').setup(config.phlow or {})
	handoff.setup({ wannier_dir = config.wannier_dir })
	vim.api.nvim_create_user_command('PhorgeNew', function()
		M.open()
	end, { desc = 'Phorge: new project from the wannier catalogue' })
	setup_done = true
end

return M
