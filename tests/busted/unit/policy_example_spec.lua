-- tests/busted/unit/policy_example_spec.lua
-- Busted unit specs for Decision 1's shipped opt-in (Tiger Style):
-- ai.harness.policy_example exists, is never loaded implicitly by the
-- setup path, and enables exactly observe + local_reversible when an
-- operator opts in with the documented one line. No network.

local policy = require('ai.harness.policy')

local function read_file(path)
	local fh = io.open(path, 'r')
	if fh == nil then
		return nil
	end
	local text = fh:read('*a')
	fh:close()
	return text
end

describe('policy_example opt-in', function()
	it('ships a deny-default policy allowing exactly observe and local_reversible', function()
		local example = require('ai.harness.policy_example')
		assert.are.equal('deny', example.default)
		assert.are.equal(2, #example.rules)
		local allowed = {}
		for _, rule in ipairs(example.rules) do
			assert.are.equal('allow', rule.decision)
			allowed[rule.risk] = true
		end
		assert.is_true(allowed.observe)
		assert.is_true(allowed.local_reversible)
		assert.is_true(policy.new(example) ~= nil)
	end)

	it('under the example, observe and local_reversible allow while network still denies', function()
		local example = assert(policy.new(require('ai.harness.policy_example')))
		assert.are.equal('allow', policy.decide(example, { risk = 'observe' }).decision)
		assert.are.equal('allow', policy.decide(example, { risk = 'local_reversible' }).decision)
		assert.are.equal('deny', policy.decide(example, { risk = 'network' }).decision)
		assert.are.equal('deny', policy.decide(example, { risk = 'process' }).decision)
		assert.are.equal('deny', policy.decide(example, { risk = 'irreversible' }).decision)
	end)

	it('the setup path never requires the example implicitly (regression guard)', function()
		for _, path in ipairs({
			'lua/ai/harness/init.lua',
			'lua/ai/harness/supervisor.lua',
			'lua/ai/harness/policy.lua',
		}) do
			local text = read_file(path)
			assert.is_not_nil(text, path)
			assert.is_nil(text:find("require('ai.harness.policy_example')", 1, true), path)
			assert.is_nil(text:find('require("ai.harness.policy_example")', 1, true), path)
		end
	end)

	it('the library default (no policy given) stays deny with zero rules', function()
		local fresh = assert(policy.new(nil))
		assert.are.equal('deny', fresh.default)
		assert.are.equal(0, #fresh.rules)
		assert.are.equal('deny', policy.decide(fresh, { risk = 'observe' }).decision)
	end)
end)
