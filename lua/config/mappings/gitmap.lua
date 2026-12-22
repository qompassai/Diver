-- /qompassai/Diver/lua/config/mappings/gitmap.lua
-- Qompass AI Diver Config Mappings Gitmap
---@module 'config.mappings.gitmap'
-- One owner for git workflow: blame, history, status everywhere;
-- GitHub lists only inside a git work tree, installed per buffer.
-- SPDX-License-Identifier: Apache-2.0
local core = require('config.mappings._core')
local M = {}
local OWNER = 'gitmap'

-- GitHub lists act on the repo at hand, so their keys exist only in
-- buffers whose directory sits inside a git work tree (Owner ruling
-- 2026-12-19). GitHub search carries no key: the config's find surface
-- (live ripgrep + fzf) serves it; :GitHubSearch stays defined.
-- <Leader>fr is an f-family alias for the repositories list, riding
-- the same gate (Owner addition 2026-12-19).
local GITHUB_MAPS = {
	{
		lhs = '<Leader>gi',
		desc = 'GitHub: list issues',
		rhs = core.command('GitHubIssues'),
	},
	{
		lhs = '<Leader>gn',
		desc = 'GitHub: list notifications',
		rhs = core.command('GitHubNotifications'),
	},
	{
		lhs = '<Leader>gp',
		desc = 'GitHub: list pull requests',
		rhs = core.command('GitHubPRs'),
	},
	{
		lhs = '<Leader>gr',
		desc = 'GitHub: list repositories',
		rhs = core.command('GitHubRepos'),
	},
	{
		lhs = '<Leader>fr',
		desc = 'GitHub: list repositories',
		rhs = core.command('GitHubRepos'),
	},
}

-- Work-tree verdicts by directory: a session touches few directories,
-- and the cache resets rather than growing without bound.
local CACHE_MAX = 128
---@type table<string, boolean>
local work_tree_cache = {}

---@param dir string
---@return boolean
local function in_work_tree(dir)
	local cached = work_tree_cache[dir]
	if cached ~= nil then
		return cached
	end
	local ok, git = pcall(require, 'dev.git')
	local verdict = ok
		and type(git) == 'table'
		and type(git.in_repo) == 'function'
		and git.in_repo(dir)
		or false
	if vim.tbl_count(work_tree_cache) >= CACHE_MAX then
		work_tree_cache = {}
	end
	work_tree_cache[dir] = verdict
	return verdict
end

---@param bufnr integer
local function attach(bufnr)
	local name = vim.api.nvim_buf_get_name(bufnr)
	local dir = name ~= '' and vim.fn.fnamemodify(name, ':p:h') or vim.fn.getcwd()
	local maps = {}
	if in_work_tree(dir) then
		maps = GITHUB_MAPS
	end
	core.install(OWNER, bufnr, maps)
end

function M.setup()
	core.watch(OWNER, attach)
	core.install(OWNER, 0, {
		{
			lhs = '<Leader>gb',
			desc = 'Git blame',
			rhs = core.command('GitBlame'),
		},
		{
			lhs = '<Leader>gl',
			desc = 'Git log',
			rhs = core.command('GitLog'),
		},
		{
			lhs = '<Leader>gs',
			desc = 'Git status picker',
			rhs = core.command('NativeFzfGitStatus'),
		},
	})
end

function M.teardown()
	core.teardown(OWNER)
end
M.setup_gitmap = M.setup
return M
