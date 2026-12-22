-- tests/busted/unit/ai_agents_spec.lua
-- Spec for ai.agents: the harness section's pure surface (harness
-- table, path resolution, settings validation/merge, picker line
-- formatting, completion). Probing, launching, and the settings
-- record's file I/O are vim-coupled and are probed in the live
-- editor, not here.
-- 10 validation + 6 adversarial = 16 tests.
-- Run from repo root: busted --run=unit tests/busted/unit/ai_agents_spec.lua

local agents = require('ai.agents')

describe('ai.agents validation', function()
	it('lists exactly the four harness ids, sorted', function()
		assert.are.same({ 'claude-code', 'codex', 'opencode', 'openshell' }, agents.harness_ids())
	end)

	it('returns harness records by id', function()
		local codex = agents.get('codex')
		assert.is_not_nil(codex)
		assert.are.equal('codex', codex.bin)
		assert.are.equal('Codex', codex.label)
		assert.are.equal('claude', agents.get('claude-code').bin)
		assert.are.equal('openshell', agents.get('openshell').bin)
	end)

	it('resolves config paths under a home', function()
		local resolved, err = agents.resolve('opencode', '/home/test')
		assert.is_nil(err)
		assert.are.equal('/home/test/.config/opencode', resolved.config_home)
		assert.are.equal('/home/test/.config/opencode/opencode.jsonc', resolved.config_file)
		local claude = agents.resolve('claude-code', '/home/test')
		assert.are.equal('/home/test/.config/claude/settings.json', claude.config_file)
		local codex = agents.resolve('codex', '/home/test')
		assert.are.equal('/home/test/.codex/config.toml', codex.config_file)
		local shell = agents.resolve('openshell', '/home/test')
		assert.are.equal('/home/test/.config/openshell/gateway.toml', shell.config_file)
	end)

	it('gives every harness a distinct config file', function()
		local seen = {}
		for _, id in ipairs(agents.harness_ids()) do
			local resolved = agents.resolve(id, '/home/test')
			assert.is_nil(seen[resolved.config_file])
			seen[resolved.config_file] = true
		end
		assert.are.equal(4, #agents.harness_ids())
	end)

	it('validates an empty settings record to the defaults', function()
		local record, err = agents.validate_settings({})
		assert.is_nil(err)
		assert.are.same({ active = 'claude-code', launch = 'split' }, record)
	end)

	it('validates a full settings record verbatim', function()
		local record, err = agents.validate_settings({ active = 'codex', launch = 'tab' })
		assert.is_nil(err)
		assert.are.same({ active = 'codex', launch = 'tab' }, record)
	end)

	it('merges a partial override over a base record', function()
		local record, err = agents.merge_settings({ active = 'codex', launch = 'split' }, { launch = 'tab' })
		assert.is_nil(err)
		assert.are.same({ active = 'codex', launch = 'tab' }, record)
	end)

	it('formats picker lines with presence and the active marker', function()
		local resolved = agents.resolve('codex', '/home/test')
		local missing = agents.format_harness_line(resolved, { present = false }, 'claude-code')
		assert.is_not_nil(missing:find('MISSING', 1, true))
		assert.are.equal(' ', missing:sub(1, 1))
		local present = agents.format_harness_line(resolved, { present = true, version = 'codex-cli 0.179.0' }, 'codex')
		assert.is_not_nil(present:find('codex-cli 0.179.0', 1, true))
		assert.are.equal('*', present:sub(1, 1))
	end)

	it('exposes the default settings and the record path', function()
		assert.are.same({ active = 'claude-code', launch = 'split' }, agents.settings())
		assert.is_not_nil(agents.settings_path():find('/ai/agents.json', 1, true))
	end)

	it('completes harness ids by prefix', function()
		assert.are.same({ 'claude-code', 'codex' }, agents.complete_harness('c'))
		assert.are.same({ 'opencode', 'openshell' }, agents.complete_harness('open'))
		assert.are.same({ 'openshell' }, agents.complete_harness('opensh'))
		assert.are.equal(4, #agents.complete_harness(''))
	end)
end)

describe('ai.agents adversarial', function()
	it('returns nil for unknown or mistyped harness ids', function()
		assert.is_nil(agents.get('nope'))
		assert.is_nil(agents.get(42))
		assert.is_nil(agents.get(nil))
	end)

	it('refuses to resolve an unknown harness, naming it', function()
		local resolved, err = agents.resolve('nope', '/home/test')
		assert.is_nil(resolved)
		assert.is_not_nil(err:find('unknown harness: nope', 1, true))
	end)

	it('rejects off-shape settings records', function()
		local record, err = agents.validate_settings('nope')
		assert.is_nil(record)
		assert.is_not_nil(err)
		record, err = agents.validate_settings({ active = 'nope' })
		assert.is_nil(record)
		assert.is_not_nil(err:find('known harness', 1, true))
		record, err = agents.validate_settings({ launch = 'window' })
		assert.is_nil(record)
		assert.is_not_nil(err:find('"split" or "tab"', 1, true))
		record, err = agents.validate_settings({ active = 42 })
		assert.is_nil(record)
		assert.is_not_nil(err)
	end)

	it('rejects non-table merge inputs', function()
		local record, err = agents.merge_settings(nil, {})
		assert.is_nil(record)
		assert.is_not_nil(err)
		record, err = agents.merge_settings({}, 'nope')
		assert.is_nil(record)
		assert.is_not_nil(err)
	end)

	it('rejects wrong-typed config values', function()
		assert.has_error(function()
			agents.setup_config({ float_width = 'wide' })
		end)
		assert.has_error(function()
			agents.setup_config({ select_impl = 42 })
		end)
		local merged = agents.setup_config(nil)
		assert.are.equal(100, merged.float_width)
		assert.is_nil(merged.select_impl)
	end)

	it('completes the dispatcher by position', function()
		assert.are.same({ 'use' }, agents.complete_dispatcher('u', 'AiAgent u'))
		assert.are.same({ 'claude-code', 'codex' }, agents.complete_dispatcher('c', 'AiAgent use c'))
		assert.are.same({}, agents.complete_dispatcher('', 'AiAgent status x'))
		assert.are.same({ 'config', 'launch', 'status', 'use' }, agents.complete_dispatcher('', 'AiAgent '))
	end)
end)
