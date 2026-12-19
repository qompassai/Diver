-- /qompassai/Diver/lua/config/mappings/gitmap.lua
-- Qompass AI Diver Config Mappings Gitmap
---@module 'config.mappings.gitmap'
-- One owner for git workflow: blame, history, status, GitHub lists.
-- SPDX-License-Identifier: Apache-2.0
local core = require('config.mappings._core')
local M = {}
local OWNER = 'gitmap'

function M.setup()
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
		{
			lhs = '<Leader>oi',
			desc = 'GitHub: list issues',
			rhs = core.command('GitHubIssues'),
		},
		{
			lhs = '<Leader>on',
			desc = 'GitHub: list notifications',
			rhs = core.command('GitHubNotifications'),
		},
		{
			lhs = '<Leader>op',
			desc = 'GitHub: list pull requests',
			rhs = core.command('GitHubPRs'),
		},
		{
			lhs = '<Leader>or',
			desc = 'GitHub: list repositories',
			rhs = core.command('GitHubRepos'),
		},
		{
			lhs = '<Leader>os',
			desc = 'GitHub: search GitHub',
			rhs = core.command('GitHubSearch'),
		},
	})
end

function M.teardown()
	core.teardown(OWNER)
end
M.setup_gitmap = M.setup
return M
