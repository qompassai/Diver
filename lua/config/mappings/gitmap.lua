-- /qompassai/Diver/lua/config/mappings/gitmap.lua
-- Qompass AI Diver Config Mappings Gitmap
---@module 'config.mappings.gitmap'
-- One owner for git workflow: hunks, blame, history, conflict resolution.
-- SPDX-License-Identifier: Apache-2.0
local core = require('config.mappings._core')
local M = {}
local OWNER = 'gitmap'

function M.setup()
	core.install(OWNER, 0, {
		{
			lhs = ']h',
			desc = 'Next git hunk',
			rhs = core.command('GitHunkNext'),
		},
		{
			lhs = '[h',
			desc = 'Previous git hunk',
			rhs = core.command('GitHunkPrev'),
		},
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
			lhs = '<Leader>gn',
			desc = 'Next merge conflict',
			rhs = core.command('GitConflictNext'),
		},
		{
			lhs = '<Leader>go',
			desc = 'Resolve conflict: ours',
			rhs = core.command('GitConflictOurs'),
		},
		{
			lhs = '<Leader>gp',
			desc = 'Git permalink',
			rhs = core.command('GitPermalink'),
		},
		{
			lhs = '<Leader>gR',
			desc = 'Reset git hunk',
			rhs = core.command('GitHunkReset'),
		},
		{
			lhs = '<Leader>gs',
			desc = 'Git status picker',
			rhs = core.command('NativeFzfGitStatus'),
		},
		{
			lhs = '<Leader>gS',
			desc = 'Stage git hunk',
			rhs = core.command('GitHunkStage'),
		},
		{
			lhs = '<Leader>gt',
			desc = 'Resolve conflict: theirs',
			rhs = core.command('GitConflictTheirs'),
		},
	})
end

function M.teardown()
	core.teardown(OWNER)
end
M.setup_gitmap = M.setup
return M
