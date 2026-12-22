-- /qompassai/Diver/lua/config/mappings/harnessmap.lua
-- Qompass AI Diver Config Mappings Harnessmap
-- The AI section's keys: harness pick/launch/configure/status under
-- <Leader>a, delegating to the :AiAgent* commands ai.agents
-- registers. One owner for the agent-harness CLIs (Claude Code,
-- Codex, OpenCode, OpenShell). <Leader>a is the Owner-designated AI
-- home (2026-12-18 consolidation; it already held ai.media's
-- ai/am/at/av). The h-second-letters carried over where free
-- (ah/al/au); c and s shifted case (aC/aS) because <Leader>ac and
-- <Leader>as are Android's global clean / capture-screen keys and
-- Android is not AI surface. ACP's protocol surface keeps its own
-- commands and is not bound here.
---@module 'config.mappings.harnessmap'
local core = require('config.mappings._core')
local M = {}
local OWNER = 'harnessmap'

function M.setup()
	core.install(OWNER, 0, {
		{
			lhs = '<Leader>aC',
			desc = 'AI agents: configure active harness',
			rhs = core.command('AiAgentConfig'),
		},
		{
			lhs = '<Leader>ah',
			desc = 'AI agents: pick + launch',
			rhs = core.command('AiAgents'),
		},
		{
			lhs = '<Leader>al',
			desc = 'AI agents: launch active harness',
			rhs = core.command('AiAgentLaunch'),
		},
		{
			lhs = '<Leader>aS',
			desc = 'AI agents: status',
			rhs = core.command('AiAgentStatus'),
		},
		{
			lhs = '<Leader>au',
			desc = 'AI agents: set active harness',
			rhs = core.command('AiAgentUse'),
		},
	})
end

function M.teardown()
	core.teardown(OWNER)
end
M.setup_harnessmap = M.setup
return M
