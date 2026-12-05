-- tests/busted/unit/phase2_a2a_spec.lua
-- Busted unit specs for Phase 2 Fix 2 (Tiger Style): the A2A adapter's
-- on_done honors the real ai.a2a.tasks contract (one argument, the task)
-- and derives the recorded outcome from task.state, fail-closed.
-- The transport is stubbed via package.preload, restored afterwards;
-- the adapter code under test is the real module. No network.

local a2a_adapter = require('ai.harness.adapters.a2a')
local events = require('ai.harness.events')

local captured = nil

local function install_transport()
	captured = nil
	package.preload['ai.a2a.tasks'] = function()
		return {
			submit = function(opts)
				captured = opts
				return 'task-1', nil
			end,
			cancel = function()
				return true
			end,
		}
	end
	package.preload['ai.a2a.client'] = function()
		return {}
	end
	package.loaded['ai.a2a.tasks'] = nil
	package.loaded['ai.a2a.client'] = nil
end

local function remove_transport()
	package.preload['ai.a2a.tasks'] = nil
	package.preload['ai.a2a.client'] = nil
	package.loaded['ai.a2a.tasks'] = nil
	package.loaded['ai.a2a.client'] = nil
end

local function start_and_capture()
	local sink = events.new_sink()
	local run = {
		extensions = { a2a = { agent = 'agent-card' } },
		goal = 'the goal text',
		id = 'run-a2a',
	}
	local handle, err = a2a_adapter.start(run, sink)
	assert(handle ~= nil, err)
	return sink, handle
end

local function completed_events(sink)
	local out = {}
	for _, event in ipairs(sink:events('run-a2a')) do
		if event.kind == 'model.completed' then
			out[#out + 1] = event
		end
	end
	return out
end

describe('phase2 fix 2: a2a on_done outcome mapping', function()
	before_each(install_transport)
	after_each(remove_transport)

	it('submits the run goal as the message', function()
		start_and_capture()
		assert.are.equal('the goal text', captured.message)
	end)

	it('completed maps to completed', function()
		local sink = start_and_capture()
		captured.on_done({ state = 'completed' })
		local evts = completed_events(sink)
		assert.are.equal(1, #evts)
		assert.are.equal('completed', evts[1].payload.outcome)
		assert.is_nil(evts[1].payload.error)
	end)

	it('failed maps to failed', function()
		local sink = start_and_capture()
		captured.on_done({ state = 'failed' })
		assert.are.equal('failed', completed_events(sink)[1].payload.outcome)
	end)

	it('canceled maps to cancelled', function()
		local sink = start_and_capture()
		captured.on_done({ state = 'canceled' })
		assert.are.equal('cancelled', completed_events(sink)[1].payload.outcome)
	end)

	it('rejected maps to failed, never completed', function()
		local sink = start_and_capture()
		captured.on_done({ state = 'rejected' })
		assert.are.equal('failed', completed_events(sink)[1].payload.outcome)
	end)

	it('a garbage or missing state maps to failed with the reason recorded', function()
		local sink = start_and_capture()
		captured.on_done({ state = 'submitted' })
		local evt = completed_events(sink)[1]
		assert.are.equal('failed', evt.payload.outcome)
		assert.is_truthy(evt.payload.error:find('unknown a2a task state: submitted', 1, true))
		local sink2 = start_and_capture()
		captured.on_done({})
		local evt2 = completed_events(sink2)[1]
		assert.are.equal('failed', evt2.payload.outcome)
		assert.is_truthy(evt2.payload.error:find('unknown a2a task state: nil', 1, true))
	end)

	it('a second on_done after close appends nothing', function()
		local sink, handle = start_and_capture()
		captured.on_done({ state = 'completed' })
		a2a_adapter.close(handle)
		captured.on_done({ state = 'failed' })
		assert.are.equal(1, #completed_events(sink))
	end)
end)
