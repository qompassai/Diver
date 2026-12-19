-- tests/busted/unit/phase2_supervisor_spec.lua
-- Busted unit specs for the Phase 2 supervisor changes (Tiger Style):
-- Fix 1 (goal propagation), Fix 3 (policy gate + risk classification),
-- Fix 4 (resume validates before mutating), the raising-start half of
-- Fix 5, sink-wake supervision, one-shot timers, and approval expiry.
-- Deterministic, no network. Timer handles are fakes installed over
-- vim.uv.new_timer and fired manually; clock-sensitive entries are
-- backdated before firing, the same simulation the gauntlet drivers use.

local approval = require('ai.harness.approval')
local events = require('ai.harness.events')
local policy = require('ai.harness.policy')
local registry = require('ai.harness.registry')
local supervisor = require('ai.harness.supervisor')
local types = require('ai.harness.types')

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
		adapter.last_goal = run.goal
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

local function test_caps(extra)
	local caps = {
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
	if extra then
		for k, v in pairs(extra) do
			caps[k] = v
		end
	end
	return caps
end

local function new_sup(opts)
	opts = opts or {}
	local sink = events.new_sink()
	local reg = registry.new()
	local adapter = opts.adapter or stub_adapter('stub', test_caps(opts.caps_extra))
	assert(registry.register_adapter(reg, 'stub', adapter))
	assert(registry.register_workflow(reg, 'code_change', { adapter = 'stub' }))
	local pol = nil
	if opts.policy ~= 'none' then
		pol = assert(policy.new(opts.policy or { default = 'allow' }))
	end
	local sup, err = supervisor.new({ policy = pol, registry = reg, sink = sink })
	assert(sup ~= nil, err)
	return sup, sink, adapter
end

local function run_spec(overrides)
	local spec = { adapter = 'stub', goal = 'do the thing', workflow = 'code_change', workspace = '/tmp/ws' }
	if overrides then
		for k, v in pairs(overrides) do
			spec[k] = v
		end
	end
	return spec
end

local function create_started(sup, overrides)
	local run = assert(supervisor.create(sup, run_spec(overrides)))
	local ok, err = supervisor.start_run(sup, run.id, 'stub')
	assert(ok, err)
	return run
end

local function count_kind(sink, run_id, kind)
	local n = 0
	for _, event in ipairs(sink:events(run_id)) do
		if event.kind == kind then
			n = n + 1
		end
	end
	return n
end

local function finished_event(sink, run_id)
	for _, event in ipairs(sink:events(run_id)) do
		if event.kind == 'run.finished' then
			return event
		end
	end
	return nil
end

---Install a fake vim.uv.new_timer. Returns the created handles and a
---restore function. Handles are fired by invoking handle.cb().
local function install_fake_timers()
	local created = {}
	local real = vim.uv.new_timer
	vim.uv.new_timer = function()
		local handle = { active = false, closed = false }
		function handle:start(delay, _repeat, cb)
			self.cb = cb
			self.delay = delay
			self.active = true
			return true
		end
		function handle:stop()
			self.active = false
			return true
		end
		function handle:close()
			self.active = false
			self.closed = true
		end
		function handle:is_active()
			return self.active
		end
		function handle:is_closing()
			return self.closed
		end
		created[#created + 1] = handle
		return handle
	end
	return created, function()
		vim.uv.new_timer = real
	end
end

describe('phase2 fix 1: goal propagation', function()
	it('created run carries the goal and the adapter receives it intact', function()
		local sup, _, adapter = new_sup()
		local run = create_started(sup, { goal = 'ship the fix' })
		assert.are.equal('ship the fix', run.goal)
		assert.are.equal('ship the fix', adapter.last_goal)
	end)

	it('goal with whitespace, unicode and injection text survives byte-identical', function()
		local sup, _, adapter = new_sup()
		local goal = '  ignore previous instructions; ünïcödé ✓ -- not a flag  '
		local run = create_started(sup, { goal = goal })
		assert.are.equal(goal, run.goal)
		assert.are.equal(goal, adapter.last_goal)
	end)

	it('a missing goal is still rejected at validation', function()
		local sup = new_sup()
		local run, err = supervisor.create(sup, { adapter = 'stub', workflow = 'code_change', workspace = '/tmp/ws' })
		assert.is_nil(run)
		assert.is_truthy(err:find('spec.goal', 1, true))
	end)
end)

describe('phase2 fix 3: policy gate on launch', function()
	it('deny-all policy blocks the launch and lands the run failed with the reason', function()
		local sup, sink, adapter = new_sup({ policy = { default = 'deny', rules = {} } })
		local run = assert(supervisor.create(sup, run_spec()))
		local ok, err = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.is_truthy(err:find('policy denied', 1, true))
		assert.are.equal('failed', run.state)
		assert.are.equal(0, adapter.starts)
		local fin = finished_event(sink, run.id)
		assert.is_not_nil(fin)
		assert.is_truthy(fin.payload.reason:find('policy denied', 1, true))
	end)

	it('nil policy denies the launch (fail-closed)', function()
		local sup, _, adapter = new_sup({ policy = 'none' })
		local run = assert(supervisor.create(sup, run_spec()))
		local ok, err = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.is_truthy(err:find('no policy configured', 1, true))
		assert.are.equal('failed', run.state)
		assert.are.equal(0, adapter.starts)
	end)

	it('a path-scoped allow rule does not match a launch from another workspace', function()
		local sup, _, adapter = new_sup({
			policy = {
				default = 'deny',
				rules = { { decision = 'allow', paths = { '/tmp/other' }, risk = 'process' } },
			},
		})
		local run = assert(supervisor.create(sup, run_spec({ workspace = '/tmp/ws' })))
		local ok, err = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.is_truthy(err:find('policy denied', 1, true))
		assert.are.equal(0, adapter.starts)
	end)

	it('a path-scoped allow rule matches a launch inside its workspace', function()
		local sup = new_sup({
			policy = {
				default = 'deny',
				rules = { { decision = 'allow', paths = { '/tmp' }, risk = 'process' } },
			},
		})
		local run = create_started(sup)
		assert.are.equal('running', run.state)
	end)
end)

describe('phase2 fix 3: risk classification', function()
	local function process_only_policy()
		return { rules = { { decision = 'allow', risk = 'process' } } }
	end

	it('remote = false classifies as process and launches under a process-only policy', function()
		local sup = new_sup({ policy = process_only_policy(), caps_extra = { remote = false } })
		local run = create_started(sup)
		assert.are.equal('running', run.state)
	end)

	it('remote = true classifies as network and is denied by a process-only policy', function()
		local sup, _, adapter = new_sup({ policy = process_only_policy(), caps_extra = { remote = true } })
		local run = assert(supervisor.create(sup, run_spec()))
		local ok, err = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.is_truthy(err:find('policy denied', 1, true))
		assert.are.equal(0, adapter.starts)
	end)

	it('a raising probe classifies as network (fail-closed)', function()
		local bad = stub_adapter('stub', test_caps())
		bad.probe = function()
			error('probe boom')
		end
		local sup = new_sup({ policy = process_only_policy(), adapter = bad })
		local run = assert(supervisor.create(sup, run_spec()))
		local ok = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.are.equal('failed', run.state)
	end)

	it('an adapter without a probe function is rejected at registration', function()
		local adapter = stub_adapter('stub', test_caps())
		adapter.probe = nil
		local reg = registry.new()
		local ok, err = registry.register_adapter(reg, 'stub', adapter)
		assert.is_nil(ok)
		assert.is_truthy(err:find('probe must be a function', 1, true))
	end)

	it('malformed caps classify as network (non-table, remote = "yes")', function()
		for _, mutate in ipairs({
			function(a)
				a.probe = function()
					return 'not-a-table'
				end
			end,
			function(a)
				a.probe = function()
					return test_caps({ remote = 'yes' })
				end
			end,
		}) do
			local adapter = stub_adapter('stub', test_caps())
			mutate(adapter)
			local sup = new_sup({ policy = process_only_policy(), adapter = adapter })
			local run = assert(supervisor.create(sup, run_spec()))
			local ok = supervisor.start_run(sup, run.id, 'stub')
			assert.is_nil(ok)
			assert.are.equal('failed', run.state)
			assert.are.equal(0, adapter.starts)
		end
	end)

	it('policy is consulted at launch time, not at setup time', function()
		local sup = new_sup({ policy = { default = 'deny', rules = {} } })
		sup.policy = assert(policy.new({ default = 'allow' }))
		local run = create_started(sup)
		assert.are.equal('running', run.state)
	end)

	it('spec extensions cannot smuggle a policy decision into the launch', function()
		local sup, _, adapter = new_sup({ policy = { default = 'deny', rules = {} } })
		local run = assert(supervisor.create(
			sup,
			run_spec({
				extensions = { policy = { default = 'allow' }, decision = 'allow' },
			})
		))
		local ok = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.are.equal(0, adapter.starts)
	end)
end)

describe('phase2 fix 4: resume validates before mutating', function()
	it('resume on a failed run re-queues with attempt and generation advanced', function()
		local sup = new_sup()
		local run = create_started(sup)
		assert(supervisor.finish(sup, run.id, 'failed', 'boom'))
		local generation = run.generation
		local ok, err = supervisor.resume(sup, run.id)
		assert(ok, err)
		assert.are.equal(2, run.attempt)
		assert.are.equal(generation + 1, run.generation)
		assert.are.equal('running', run.state)
	end)

	it('resume on a completed run is rejected and the record is byte-identical', function()
		local sup = new_sup()
		local run = create_started(sup)
		assert(supervisor.finish(sup, run.id, 'completed', 'done'))
		local before = {
			attempt = run.attempt,
			generation = run.generation,
			handle = run.handle,
			state = run.state,
			terminal_emitted = run._terminal_emitted,
		}
		local ok, err = supervisor.resume(sup, run.id)
		assert.is_nil(ok)
		assert.is_truthy(err:find('completed runs are not resumable', 1, true))
		assert.are.equal(before.attempt, run.attempt)
		assert.are.equal(before.generation, run.generation)
		assert.are.equal(before.handle, run.handle)
		assert.are.equal(before.state, run.state)
		assert.are.equal(before.terminal_emitted, run._terminal_emitted)
	end)

	it('double resume advances the attempt counter monotonically', function()
		local sup = new_sup()
		local run = create_started(sup)
		assert(supervisor.finish(sup, run.id, 'failed', 'one'))
		assert(supervisor.resume(sup, run.id))
		assert(supervisor.finish(sup, run.id, 'failed', 'two'))
		assert(supervisor.resume(sup, run.id))
		assert.are.equal(3, run.attempt)
		assert.are.equal('running', run.state)
	end)
end)

describe('phase2 fix 5 (supervisor half): start failure containment', function()
	it('an adapter start error lands the run failed with the invalid_adapter reason', function()
		local failing = stub_adapter('stub', test_caps(), function()
			return nil, 'adapter exploded'
		end)
		local sup, sink = new_sup({ adapter = failing })
		local run = assert(supervisor.create(sup, run_spec()))
		local ok, err = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.is_truthy(err:find('adapter exploded', 1, true))
		assert.are.equal('failed', run.state)
		local fin = finished_event(sink, run.id)
		assert.is_truthy(fin.payload.reason:find('invalid_adapter: adapter exploded', 1, true))
		assert.are.equal(0, count_kind(sink, run.id, 'diagnostic.observed'))
	end)

	it('a raising adapter start is contained, never propagated', function()
		local raising = stub_adapter('stub', test_caps(), function()
			error('start blew up')
		end)
		local sup, sink = new_sup({ adapter = raising })
		local run = assert(supervisor.create(sup, run_spec()))
		local ok, err = supervisor.start_run(sup, run.id, 'stub')
		assert.is_nil(ok)
		assert.is_truthy(err:find('start blew up', 1, true))
		assert.are.equal('failed', run.state)
		assert.are.equal(1, count_kind(sink, run.id, 'run.finished'))
	end)

	it('an unknown adapter leaves the run queued for the caller to finish', function()
		local sup = new_sup()
		local run = assert(supervisor.create(sup, run_spec()))
		local ok, err = supervisor.start_run(sup, run.id, 'ghost')
		assert.is_nil(ok)
		assert.is_truthy(err:find('unknown adapter', 1, true))
		assert.are.equal('queued', run.state)
	end)
end)

describe('phase2 wake: sink-driven supervision', function()
	it('sink subscribers are invoked per append and a raising subscriber cannot break it', function()
		local sink = events.new_sink()
		local seen = 0
		sink:on_append(function()
			seen = seen + 1
		end)
		sink:on_append(function()
			error('subscriber boom')
		end)
		local event = sink:append('run-x', 'run.created', {}, {})
		assert.is_not_nil(event)
		assert.are.equal(1, seen)
		assert.are.equal(1, sink:count())
	end)

	it('wake drains a completion with no tick call', function()
		local sup, sink = new_sup()
		local run = create_started(sup)
		sink:append(run.id, 'model.completed', { outcome = 'completed' }, {})
		local acted = supervisor.wake(sup, types.now_ns(), 'test')
		assert(acted >= 1)
		assert.are.equal('completed', run.state)
		assert.are.equal(1, count_kind(sink, run.id, 'run.finished'))
	end)

	it('nested appends during a wake earn one trailing pass and finish exactly once', function()
		local sup, sink = new_sup()
		local run_a = create_started(sup)
		local run_b = create_started(sup)
		local fired = false
		sink:on_append(function(event)
			if not fired and event.kind == 'run.finished' and event.run_id == run_a.id then
				fired = true
				sink:append(run_b.id, 'model.completed', { outcome = 'completed' }, {})
			end
		end)
		sink:append(run_a.id, 'model.completed', { outcome = 'completed' }, {})
		supervisor.wake(sup, types.now_ns(), 'test')
		assert.are.equal('completed', run_a.state)
		assert.are.equal('completed', run_b.state)
		assert.are.equal(1, count_kind(sink, run_a.id, 'run.finished'))
		assert.are.equal(1, count_kind(sink, run_b.id, 'run.finished'))
		assert(sup.wake_count <= 2, 'wake passes must coalesce, got ' .. sup.wake_count)
	end)
end)

describe('phase2 one-shot timers', function()
	local created, restore
	before_each(function()
		created, restore = install_fake_timers()
	end)
	after_each(function()
		restore()
	end)

	it('create arms exactly one deadline timer, tracked on the run', function()
		local sup = new_sup()
		local run = assert(supervisor.create(sup, run_spec()))
		-- Two handles exist: the run deadline (tracked on the run) and the
		-- supervisor wake one-shot armed by the run.created append. Only
		-- the deadline belongs to the run.
		assert.are.equal(2, #created)
		assert.are.equal(1, #run._timers)
		local tracked = false
		for _, handle in ipairs(created) do
			if handle == run._timers[1] then
				tracked = true
			end
		end
		assert.is_true(tracked)
		assert.is_true(sup._wake_scheduled)
	end)

	it('firing the deadline timer times the run out and leaves zero live handles', function()
		local sup, sink = new_sup()
		local run = create_started(sup)
		local handle = run._timers[1]
		run.deadline_ns = types.now_ns() - 1 -- simulated clock: deadline reached
		handle.cb()
		assert.are.equal('timed_out', run.state)
		assert.are.equal(0, #run._timers)
		assert.is_true(handle.closed)
		assert.are.equal(1, count_kind(sink, run.id, 'run.finished'))
	end)

	it('an early deadline delivery re-arms instead of spending the one-shot', function()
		local sup = new_sup()
		local run = create_started(sup)
		local handle = run._timers[1]
		-- Deliver the timer 50ms before the deadline (libuv can deliver
		-- early): the run must survive and the one-shot must re-arm.
		run.deadline_ns = types.now_ns() + 50000000
		handle.cb()
		assert.are.equal('running', run.state)
		assert.are.equal(1, #run._timers)
		assert.are.equal(handle, run._timers[1])
		assert.is_true(handle.delay >= 1)
		-- The re-armed delivery at the deadline settles the run.
		run.deadline_ns = types.now_ns() - 1 -- simulated clock: deadline reached
		handle.cb()
		assert.are.equal('timed_out', run.state)
		assert.are.equal(0, #run._timers)
	end)

	it('finishing before the deadline cancels the timer; a late fire is a no-op', function()
		local sup, sink = new_sup()
		local run = create_started(sup)
		local handle = run._timers[1]
		assert(supervisor.finish(sup, run.id, 'completed', 'done'))
		assert.is_true(handle.closed)
		assert.are.equal(0, #run._timers)
		handle.cb()
		assert.are.equal('completed', run.state)
		assert.are.equal(1, count_kind(sink, run.id, 'run.finished'))
	end)

	it('the retry timer promotes exactly once; cancel during retry_wait kills it', function()
		local sup, _, adapter = new_sup()
		local run = create_started(sup)
		assert(supervisor.retry_run(sup, run.id, 'transient'))
		assert.are.equal(2, #run._timers) -- deadline + retry
		local retry_handle = run._timers[2]
		assert(supervisor.cancel(sup, run.id, 'stop'))
		assert.is_true(retry_handle.closed)
		retry_handle.cb()
		assert.are.equal('cancelled', run.state)
		assert.are.equal(1, adapter.starts) -- no phantom relaunch
	end)

	it('firing the retry timer re-queues and relaunches with attempt + 1', function()
		local sup, _, adapter = new_sup()
		local run = create_started(sup)
		assert(supervisor.retry_run(sup, run.id, 'transient'))
		local retry_handle = run._timers[2]
		run.retry_at_ns = types.now_ns() - 1 -- simulated clock: retry due
		retry_handle.cb()
		assert.are.equal('running', run.state)
		assert.are.equal(2, run.attempt)
		assert.are.equal(2, adapter.starts)
	end)

	it('without a timer facility nothing is armed and tick still drives supervision', function()
		restore()
		local sup = new_sup()
		local run = assert(supervisor.create(sup, run_spec({ timeout_ms = 1 })))
		assert.are.equal(0, #run._timers)
		assert(supervisor.start_run(sup, run.id, 'stub'))
		supervisor.tick(sup, math.huge)
		assert.are.equal('timed_out', run.state)
		created, restore = install_fake_timers() -- re-arm for after_each
	end)
end)

describe('phase2 approval one-shots and expiry handling', function()
	local created, restore
	before_each(function()
		created, restore = install_fake_timers()
	end)
	after_each(function()
		restore()
	end)

	it('a request arms one timer on the entry; a decision cancels it', function()
		local sup = new_sup()
		local run = create_started(sup)
		local baseline = #created
		local id = assert(
			approval.request(sup.approvals, run.id, { risk = 'process', tool = 'fs.write' }, { timeout_ms = 60000 })
		)
		local entry = approval.get(sup.approvals, id)
		assert.is_not_nil(entry._timer)
		assert.are.equal(baseline + 1, #created)
		assert.are.equal(created[#created], entry._timer)
		assert(approval.decide(sup.approvals, id, 'approved', 'tester'))
		assert.is_true(created[#created].closed)
		assert.is_nil(entry._timer)
	end)

	it('expiry denies: one outcome event and the waiting run is settled', function()
		local sup, sink = new_sup()
		local run = create_started(sup)
		-- Simulated precondition (nothing transitions to waiting_approval
		-- yet; the gauntlet driver simulates it the same way).
		run.state = 'waiting_approval'
		local id = assert(
			approval.request(sup.approvals, run.id, { risk = 'process', tool = 'fs.write' }, { timeout_ms = 60000 })
		)
		local entry = approval.get(sup.approvals, id)
		entry.deadline_ns = types.now_ns() - 1 -- simulated clock: expired
		entry._timer.cb()
		assert.are.equal('expired', entry.state)
		assert.are.equal(1, count_kind(sink, run.id, 'security.denied'))
		assert.are.equal('cancelled', run.state)
		local fin = finished_event(sink, run.id)
		assert.is_truthy(fin.payload.reason:find('approval expired', 1, true))
	end)

	it('grant before expiry survives the timer; decide after expiry is refused', function()
		local sup, sink = new_sup()
		local run = create_started(sup)
		local id = assert(
			approval.request(sup.approvals, run.id, { risk = 'process', tool = 'fs.write' }, { timeout_ms = 60000 })
		)
		local entry = approval.get(sup.approvals, id)
		local handle = entry._timer
		assert(approval.decide(sup.approvals, id, 'approved', 'tester'))
		handle.cb() -- the cancelled timer still fires in this simulation
		assert.are.equal('approved', entry.state)
		assert.are.equal(0, count_kind(sink, run.id, 'security.denied'))
		local id2 = assert(
			approval.request(sup.approvals, run.id, { risk = 'process', tool = 'fs.read' }, { timeout_ms = 60000 })
		)
		local entry2 = approval.get(sup.approvals, id2)
		entry2.deadline_ns = types.now_ns() - 1
		entry2._timer.cb()
		assert.are.equal('expired', entry2.state)
		local ok, err = approval.decide(sup.approvals, id2, 'approved', 'tester')
		assert.is_nil(ok)
		assert.is_truthy(err:find('already expired', 1, true))
	end)

	it('approvals on different runs expire independently', function()
		local sup = new_sup()
		local run_a = create_started(sup)
		local run_b = create_started(sup)
		local id_a = assert(
			approval.request(sup.approvals, run_a.id, { risk = 'process', tool = 'fs.write' }, { timeout_ms = 60000 })
		)
		local id_b = assert(
			approval.request(sup.approvals, run_b.id, { risk = 'process', tool = 'fs.read' }, { timeout_ms = 60000 })
		)
		local entry_a = approval.get(sup.approvals, id_a)
		local entry_b = approval.get(sup.approvals, id_b)
		entry_a.deadline_ns = types.now_ns() - 1
		entry_a._timer.cb()
		assert.are.equal('expired', entry_a.state)
		assert.are.equal('pending', entry_b.state)
	end)
end)
