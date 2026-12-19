-- /qompassai/Diver/lua/ai/harness/policy_example.lua
-- Qompass AI Diver Agent Harness: documented opt-in policy example (Tiger Style)
---@module 'ai.harness.policy_example'
-- One-line opt-in for local low-risk work. Deliberately NOT the default:
-- `local_reversible` is the adapter's claim about its own behavior, and
-- Phase 2 has no workspace snapshotting to make "reversible" a mechanism
-- rather than a promise. Enabling this is the operator trusting the
-- adapter, so the trust must be explicit.
--
-- Enable with:
--   require('ai.harness').setup({ policy = require('ai.harness.policy_example') })

return {
	default = 'deny',
	rules = {
		{ decision = 'allow', risk = 'observe' },
		{ decision = 'allow', risk = 'local_reversible' },
	},
}
