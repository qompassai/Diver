-- tests/busted/unit/phase2_init_spec.lua
-- Busted unit specs for the Phase 2 public-API changes (Tiger Style):
-- Fix 5 (M.run finishes only from queued) and Decision 1 wiring
-- (deny-all default posture at the library boundary). Deterministic,
-- no network. Harness state is saved and restored around every test:
-- the busted process is shared with the other spec files.

local harness = require('ai.harness')
local policy = require('ai.harness.policy')
local registry = require('ai.harness.registry')
local supervisor = require('ai.harness.supervisor')

local saved_state = nil

local function stub_adapter(name, caps, start_fn)
	local gen = 0
	local adapter = { starts = 0 }
	adapter.name = name
	adapter.probe = function()
		return caps
	end
	adapter.start = function(run, _sink)
		adapter.starts = adapter.starts + 1
		if start_fn ~= nil then
			return start_fn(run)
		end
		gen = gen + 1
		return { adapter = name, closed = false, generation = gen, run_id = run.id }
	end
	adapter.cancel = function(_handle, _reason)
		return true
	end
	adapter.close = function(handle)
		handle.closed = true
	end
	return adapter
end

local function test_caps()
	return {
		available = true,
		artifacts = false,
		cancellation = true,
		permissions = false,
		remote = false,
		resume = false,
		streaming = false,
		tools = false,
		wired_start = true,
	}
end

local function fresh_setup(policy_config)
	harness._state = nil
	assert(harness.setup({ policy = policy_config }))
	local reg = harness._state.registry
	if registry.get_adapter(reg, 'p2stub') == nil then
		assert(registry.register_adapter(reg, 'p2stub', stub_adapter('p2stub', test_caps())))
	end
	if registry.get_workflow(reg, 'p2_flow') == nil then
		assert(registry.register_workflow(reg, 'p2_flow', { adapter = 'p2stub' }))
	end
	return harness._state
end

local function spec(overrides)
	local s = { adapter = 'p2stub', goal = 'do the thing', workflow = 'p2_flow', workspace = '/tmp/ws' }
	if overrides then
		for k, v in pairs(overrides) do
			s[k] = v
		end
	end
	return s
end

local function count_kind(st, run_id, kind)
	local n = 0
	for _, event in ipairs(st.sink:events(run_id)) do
		if event.kind == kind then
			n = n + 1
		end
	end
	return n
end

local function count_invalid_transitions(st, run_id)
	local n = 0
	for _, event in ipairs(st.sink:events(run_id)) do
		if event.kind == 'diagnostic.observed' and event.payload.kind == 'invalid_transition' then
			n = n + 1
		end
	end
	return n
end

describe('phase2 fix 5: M.run failure paths', function()
	before_each(function()
		saved_state = harness._state
	end)
	after_each(function()
		harness._state = saved_state
	end)

	it('unknown adapter finishes from queued with the reason and no spurious diagnostic', function()
		local st = fresh_setup({ default = 'allow' })
		local before = st.supervisor.run_count
		local id, err = harness.run(spec({ adapter = 'ghost' }))
		assert.is_nil(id)
		assert.is_truthy(err:find('unknown adapter', 1, true))
		assert.are.equal(before + 1, st.supervisor.run_count)
		local run = supervisor.list(st.supervisor)[st.supervisor.run_count]
		assert.are.equal('failed', run.state)
		assert.are.equal(0, count_invalid_transitions(st, run.id))
		assert.are.equal(1, count_kind(st, run.id, 'run.finished'))
	end)

	it('a failure before queued leaves the run in created with no diagnostic', function()
		local st = fresh_setup({ default = 'allow' })
		-- Simulate the pre-queued failure exactly: start_run reports an
		-- error without moving the run (the shape Fix 5 guards against).
		local real_start_run = supervisor.start_run
		supervisor.start_run = function()
			return nil, 'simulated pre-queue failure'
		end
		local id, err = harness.run(spec())
		supervisor.start_run = real_start_run
		assert.is_nil(id)
		assert.is_truthy(err:find('simulated pre-queue failure', 1, true))
		local run = supervisor.list(st.supervisor)[st.supervisor.run_count]
		assert.are.equal('created', run.state)
		assert.are.equal(0, count_invalid_transitions(st, run.id))
		assert.are.equal(0, count_kind(st, run.id, 'run.finished'))
	end)

	it('a raising adapter start is contained by M.run and lands failed', function()
		harness._state = nil
		assert(harness.setup({ policy = { default = 'allow' } }))
		local reg = harness._state.registry
		assert(registry.register_adapter(
			reg,
			'raiser',
			stub_adapter('raiser', test_caps(), function()
				error('kaboom')
			end)
		))
		assert(registry.register_workflow(reg, 'raise_flow', { adapter = 'raiser' }))
		local st = harness._state
		local id, err = harness.run(spec({ adapter = 'raiser', workflow = 'raise_flow' }))
		assert.is_nil(id)
		assert.is_truthy(err:find('kaboom', 1, true))
		local run = supervisor.list(st.supervisor)[st.supervisor.run_count]
		assert.are.equal('failed', run.state)
		assert.are.equal(0, count_invalid_transitions(st, run.id))
	end)
end)

describe('phase2 decision 1: deny-all default posture', function()
	before_each(function()
		saved_state = harness._state
	end)
	after_each(function()
		harness._state = saved_state
	end)

	it('setup with no policy yields deny with exactly zero rules', function()
		harness._state = nil
		assert(harness.setup())
		assert.are.equal('deny', harness._state.policy.default)
		assert.are.equal(0, #harness._state.policy.rules)
	end)

	it('the default posture denies every launch', function()
		local st = fresh_setup(nil)
		local id, err = harness.run(spec())
		assert.is_nil(id)
		assert.is_truthy(err:find('policy denied', 1, true))
		local run = supervisor.list(st.supervisor)[st.supervisor.run_count]
		assert.are.equal('failed', run.state)
	end)

	it('decide fail-closes on nil policy and malformed requests', function()
		local denied = policy.decide(nil, { risk = 'process' })
		assert.are.equal('deny', denied.decision)
		assert.are.equal('no policy configured', denied.reason)
		local malformed = policy.decide(nil, 'not-a-table')
		assert.are.equal('deny', malformed.decision)
		local unknown = policy.decide(nil, { risk = 'bogus' })
		assert.are.equal('deny', unknown.decision)
	end)
end)
