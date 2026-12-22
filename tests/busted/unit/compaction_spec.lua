-- tests/busted/unit/compaction_spec.lua
-- Busted unit specs for ai.harness.compaction (Tiger Style) and its
-- supervisor wiring: the trigger fires at the configured threshold
-- and not before, the summary never exceeds its cap, a compaction
-- that would not save enough does not happen, the config fails
-- closed, and budget enforcement is unchanged after a compaction —
-- the token cap stays a hard cap and the run dies the same death.
-- 13 validation + 9 adversarial = 22 tests.
-- Run from repo root: busted --run=unit (or scripts/run-specs.sh).

local compaction = require('ai.harness.compaction')
local events = require('ai.harness.events')
local policy = require('ai.harness.policy')
local registry = require('ai.harness.registry')
local supervisor = require('ai.harness.supervisor')
local types = require('ai.harness.types')

---@return table config a small, fast config for module tests
local function test_config(overrides)
	local opts = {
		enabled = true,
		threshold_fraction = 0.75,
		summary_cap_tokens = 100,
		min_savings_tokens = 50,
		min_candidate_steps = 2,
		live_tail_steps = 1,
	}
	for key, value in pairs(overrides or {}) do
		opts[key] = value
	end
	return assert(compaction.new_config(opts))
end

---@param id string
---@param tokens number
---@param completed? boolean
---@return table step
local function step(id, tokens, completed)
	return {
		id = id,
		content = 'content of ' .. id,
		tokens = tokens,
		completed = completed ~= false,
	}
end

---@param steps table[]
---@return table run a bare run record for module-level compact()
local function bare_run(steps)
	local clean = {}
	for i, s in ipairs(steps) do
		clean[i] = assert(compaction.validate_step(s))
	end
	return {
		steps = clean,
		compaction = { count = 0, saved_tokens = 0, saved_bytes = 0, last = nil },
	}
end

describe('compaction config (validation)', function()
	it('defaults are conservative: disabled, 0.75 threshold, stated bounds', function()
		local config = assert(compaction.new_config(nil))
		assert.are.equal(false, config.enabled)
		assert.are.equal(0.75, config.threshold_fraction)
		assert.are.equal(4096, config.summary_cap_tokens)
		assert.are.equal(512, config.min_savings_tokens)
		assert.are.equal(2, config.min_candidate_steps)
		assert.are.equal(1, config.live_tail_steps)
	end)

	it('accepts a fully specified config verbatim', function()
		local config = test_config()
		assert.are.equal(true, config.enabled)
		assert.are.equal(100, config.summary_cap_tokens)
	end)
end)

describe('compaction config (adversarial)', function()
	it('fails closed on an unknown key', function()
		local config, err = compaction.new_config({ threshhold_fraction = 0.5 })
		assert.is_nil(config)
		assert.are.equal('unknown compaction key: threshhold_fraction', err)
	end)

	it('rejects a threshold outside (0, 1]', function()
		assert.is_nil(compaction.new_config({ threshold_fraction = 0 }))
		assert.is_nil(compaction.new_config({ threshold_fraction = 1.5 }))
		assert.is_not_nil(compaction.new_config({ threshold_fraction = 1 }))
	end)

	it('rejects out-of-bound integers', function()
		assert.is_nil(compaction.new_config({ summary_cap_tokens = 0 }))
		assert.is_nil(compaction.new_config({ summary_cap_tokens = 65537 }))
		assert.is_nil(compaction.new_config({ min_candidate_steps = 0 }))
		assert.is_nil(compaction.new_config({ min_candidate_steps = 1.5 }))
		assert.is_nil(compaction.new_config({ live_tail_steps = -1 }))
	end)

	it('rejects a non-boolean enabled and non-table opts', function()
		assert.is_nil(compaction.new_config({ enabled = 'yes' }))
		assert.is_nil(compaction.new_config('enabled'))
	end)
end)

describe('compaction steps (validation)', function()
	it('defaults bytes to the content length and flags to false', function()
		local clean = assert(compaction.validate_step({ id = 'a', content = 'hello', tokens = 7 }))
		assert.are.equal(5, clean.bytes)
		assert.are.equal(false, clean.completed)
		assert.are.equal(false, clean.pinned)
	end)
end)

describe('compaction steps (adversarial)', function()
	it('refuses a step with no caller-measured token count', function()
		local clean, err = compaction.validate_step({ id = 'a', content = 'x' })
		assert.is_nil(clean)
		assert.is_truthy(err:find('tokens', 1, true))
	end)

	it('refuses negative tokens and non-string content', function()
		assert.is_nil(compaction.validate_step({ id = 'a', content = 'x', tokens = -1 }))
		assert.is_nil(compaction.validate_step({ id = 'a', content = 42, tokens = 1 }))
	end)
end)

describe('compaction evaluation (validation)', function()
	it('fires at the threshold and not one token before', function()
		local config = test_config()
		-- Limit 1000 at 0.75: the trigger is exactly 750 fill tokens.
		local below = bare_run({ step('a', 440), step('b', 299), step('tail', 10, false) })
		local decision = compaction.evaluate(below.steps, 1000, config)
		assert.are.equal(750, decision.trigger_tokens)
		assert.are.equal(false, decision.fires)
		assert.are.equal('below threshold', decision.reason)

		local at = bare_run({ step('a', 440), step('b', 300), step('tail', 10, false) })
		decision = compaction.evaluate(at.steps, 1000, config)
		assert.are.equal(true, decision.fires)
		assert.are.equal(750, decision.fill_tokens)
		assert.are.equal(2, decision.candidate_count)
	end)

	it('protects the live tail and stops the prefix at a pinned step', function()
		local config = test_config()
		local pinned = step('pin', 400)
		pinned.pinned = true
		local run = bare_run({ step('a', 400), pinned, step('b', 400), step('tail', 10, false) })
		local decision = compaction.evaluate(run.steps, 1000, config)
		-- Fill is past the trigger, but the candidate prefix is just
		-- step a: the pinned step ends the contiguous prefix.
		assert.are.equal(1, decision.candidate_count)
		assert.are.equal(false, decision.fires)
		assert.are.equal('too few candidate steps', decision.reason)
	end)

	it('refuses when the worst-case savings cannot clear the floor', function()
		local config = test_config({ min_savings_tokens = 701 })
		local run = bare_run({ step('a', 400), step('b', 400), step('tail', 10, false) })
		local decision = compaction.evaluate(run.steps, 1000, config)
		-- Candidates hold 800; a summary at the 100 cap leaves 700.
		assert.are.equal(false, decision.fires)
		assert.are.equal('savings below floor', decision.reason)
	end)
end)

describe('compaction collapse (validation)', function()
	it('collapses the prefix into one pinned summary step and keeps the tail', function()
		local config = test_config()
		local run = bare_run({ step('a', 400), step('b', 400), step('tail', 10, false) })
		local receipt = assert(compaction.compact(run, 1000, config, compaction.default_summarise))
		assert.are.equal('b', receipt.at_step)
		assert.are.equal(2, receipt.candidates)
		assert.is_true(receipt.summary_tokens <= config.summary_cap_tokens)
		assert.are.equal(800 - receipt.summary_tokens, receipt.saved_tokens)
		assert.are.equal(2, #run.steps)
		assert.are.equal(true, run.steps[1].summary)
		assert.are.equal(true, run.steps[1].pinned)
		assert.are.equal('tail', run.steps[2].id)
		assert.are.equal(1, run.compaction.count)
		assert.are.equal(receipt.saved_tokens, run.compaction.saved_tokens)
		assert.are.equal(receipt, run.compaction.last)
	end)

	it('never re-compacts its own summary', function()
		local config = test_config()
		local run = bare_run({ step('a', 400), step('b', 400), step('tail', 10, false) })
		assert(compaction.compact(run, 1000, config, compaction.default_summarise))
		-- Push fill back over the trigger with fresh steps; the
		-- pinned summary heads the list, so the prefix is empty.
		run.steps[#run.steps + 1] = assert(compaction.validate_step(step('c', 700)))
		run.steps[#run.steps + 1] = assert(compaction.validate_step(step('d', 700, false)))
		local receipt, reason = compaction.compact(run, 1000, config, compaction.default_summarise)
		assert.is_nil(receipt)
		assert.are.equal('too few candidate steps', reason)
		assert.are.equal(1, run.compaction.count)
	end)
end)

describe('compaction collapse (adversarial)', function()
	it('declines a summariser that exceeds the cap, without mutating', function()
		local config = test_config()
		local run = bare_run({ step('a', 400), step('b', 400), step('tail', 10, false) })
		local receipt, reason = compaction.compact(run, 1000, config, function()
			return 'an enormous summary', config.summary_cap_tokens + 1
		end)
		assert.is_nil(receipt)
		assert.are.equal('summary exceeds cap', reason)
		assert.are.equal(3, #run.steps)
		assert.are.equal(0, run.compaction.count)
	end)

	it('declines below the threshold, without mutating', function()
		local config = test_config()
		local run = bare_run({ step('a', 100), step('b', 100), step('tail', 10, false) })
		local receipt, reason = compaction.compact(run, 1000, config, compaction.default_summarise)
		assert.is_nil(receipt)
		assert.are.equal('below threshold', reason)
		assert.are.equal(3, #run.steps)
	end)
end)

-- ---------------------------------------------------------------------------
-- Supervisor wiring
-- ---------------------------------------------------------------------------

local function stub_adapter(name)
	local gen = 0
	local adapter = {}
	adapter.name = name
	adapter.probe = function()
		return {
			available = true,
			streaming = false,
			cancellation = true,
			resume = false,
			permissions = false,
			artifacts = false,
			remote = false,
			tools = false,
			wired_start = true,
		}
	end
	adapter.start = function(run, _sink)
		gen = gen + 1
		return { adapter = name, generation = gen, run_id = run.id, closed = false }
	end
	adapter.cancel = function(_handle, _reason)
		return true
	end
	adapter.close = function(handle)
		handle.closed = true
	end
	return adapter
end

---@param compaction_opts? table
---@return table sup
---@return table sink
local function new_sup(compaction_opts)
	local sink = events.new_sink()
	local reg = registry.new()
	assert(registry.register_adapter(reg, 'stub', stub_adapter('stub')))
	assert(registry.register_workflow(reg, 'code_change', { adapter = 'stub' }))
	local sup = assert(supervisor.new({
		compaction = compaction_opts,
		policy = assert(policy.new({ default = 'allow' })),
		registry = reg,
		sink = sink,
	}))
	return sup, sink
end

---@param sup table
---@return table run a started run with a 1000-token budget
local function started_run(sup)
	local run = assert(supervisor.create(sup, {
		adapter = 'stub',
		budget = { token = 1000 },
		goal = 'compact me',
		workflow = 'code_change',
		workspace = '/tmp',
	}))
	assert(supervisor.start_run(sup, run.id, 'stub'))
	return run
end

describe('supervisor compaction wiring (validation)', function()
	it('compacts through record_step at the threshold and emits the receipt event', function()
		local sup, sink = new_sup({
			enabled = true,
			threshold_fraction = 0.75,
			summary_cap_tokens = 100,
			min_savings_tokens = 50,
			min_candidate_steps = 2,
			live_tail_steps = 1,
		})
		local run = started_run(sup)
		local ok, receipt = supervisor.record_step(sup, run.id, step('a', 440))
		assert.is_true(ok)
		assert.is_nil(receipt)
		ok, receipt = supervisor.record_step(sup, run.id, step('b', 300))
		assert.is_true(ok)
		assert.is_nil(receipt, 'one candidate outside the tail: no compaction yet')
		ok, receipt = supervisor.record_step(sup, run.id, step('tail', 10, false))
		assert.is_true(ok)
		assert.is_not_nil(receipt, 'fill 750 hits the trigger: compaction fires')
		assert.are.equal(2, #run.steps)
		assert.are.equal(1, run.compaction.count)
		-- The budget is untouched: compaction bought context
		-- headroom, not budget credit.
		assert.are.equal(0, run.budget.used.token)
		assert.are.equal(1000, run.budget.limits.token)
		local found = false
		for _, event in ipairs(sink:events()) do
			if event.kind == 'context.truncated' and event.run_id == run.id then
				found = true
				assert.are.equal(receipt.saved_tokens, event.payload.saved_tokens)
				assert.are.equal(receipt.summary_tokens, event.payload.summary_tokens)
			end
		end
		assert.is_true(found, 'a context.truncated event carries the receipt')
	end)

	it('does not compact one token below the threshold', function()
		local sup = new_sup({
			enabled = true,
			threshold_fraction = 0.75,
			summary_cap_tokens = 100,
			min_savings_tokens = 50,
			min_candidate_steps = 2,
			live_tail_steps = 1,
		})
		local run = started_run(sup)
		assert(supervisor.record_step(sup, run.id, step('a', 440)))
		assert(supervisor.record_step(sup, run.id, step('b', 299)))
		local ok, receipt = supervisor.record_step(sup, run.id, step('tail', 10, false))
		assert.is_true(ok)
		assert.is_nil(receipt)
		assert.are.equal(3, #run.steps)
		assert.are.equal(0, run.compaction.count)
	end)

	it('keeps budget enforcement identical after a compaction: the run dies the same death', function()
		local sup = new_sup({
			enabled = true,
			threshold_fraction = 0.75,
			summary_cap_tokens = 100,
			min_savings_tokens = 50,
			min_candidate_steps = 2,
			live_tail_steps = 1,
		})
		local run = started_run(sup)
		assert(supervisor.record_step(sup, run.id, step('a', 440)))
		assert(supervisor.record_step(sup, run.id, step('b', 300)))
		local _, receipt = supervisor.record_step(sup, run.id, step('tail', 10, false))
		assert.is_not_nil(receipt)
		-- The full cap is still consumable, and one token past it
		-- still exhausts — compaction raised nothing.
		assert.is_true(supervisor.consume(sup, run.id, 'token', 1000))
		local ok, err = supervisor.consume(sup, run.id, 'token', 1)
		assert.is_nil(ok)
		assert.are.equal('budget exhausted: token', err)
		supervisor.wake(sup, types.now_ns())
		assert.are.equal('failed', run.state)
		local finished = false
		for _, event in ipairs(sup.sink:events()) do
			if event.kind == 'run.finished' and event.run_id == run.id then
				finished = event.payload.reason == 'budget exhausted'
			end
		end
		assert.is_true(finished, 'the run finishes failed with the budget-exhausted reason')
	end)

	it('records TTFT from completions that carry a first-token time', function()
		local sup, sink = new_sup(nil)
		local run = started_run(sup)
		sink:append(run.id, 'model.completed', { outcome = 'completed', ttft_ms = 120 }, { source = 'adapter' })
		supervisor.wake(sup, types.now_ns())
		assert.are.equal('completed', run.state)
		assert.are.equal(1, run.ttft.completions)
		assert.are.equal(1, run.ttft.measured)
		assert.are.equal(120, run.ttft.last_ms)
		assert.are.equal(120, run.ttft.max_ms)
	end)

	it('counts completions without a first-token time as unmeasured', function()
		local sup, sink = new_sup(nil)
		local run = started_run(sup)
		sink:append(run.id, 'model.completed', { outcome = 'completed' }, { source = 'adapter' })
		supervisor.wake(sup, types.now_ns())
		assert.are.equal(1, run.ttft.completions)
		assert.are.equal(0, run.ttft.measured)
		assert.is_nil(run.ttft.last_ms)
	end)
end)

describe('supervisor compaction wiring (adversarial)', function()
	it('refuses a malformed compaction config at construction', function()
		local sink = events.new_sink()
		local reg = registry.new()
		assert(registry.register_adapter(reg, 'stub', stub_adapter('stub')))
		local sup, err = supervisor.new({
			compaction = { bogus_key = true },
			policy = assert(policy.new({ default = 'allow' })),
			registry = reg,
			sink = sink,
		})
		assert.is_nil(sup)
		assert.are.equal('unknown compaction key: bogus_key', err)
	end)

	it('never compacts when disabled, however full the context', function()
		local sup = new_sup(nil)
		local run = started_run(sup)
		assert(supervisor.record_step(sup, run.id, step('a', 5000)))
		assert(supervisor.record_step(sup, run.id, step('b', 5000)))
		local ok, receipt = supervisor.record_step(sup, run.id, step('tail', 10, false))
		assert.is_true(ok)
		assert.is_nil(receipt)
		assert.are.equal(0, run.compaction.count)
		assert.are.equal(false, run.compaction_enabled)
	end)
end)
