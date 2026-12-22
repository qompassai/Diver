-- tests/busted/unit/arithmetic_spec.lua
-- Busted unit specs for ai.harness.arithmetic (Tiger Style): the
-- visible budget arithmetic — used / cap / percent / remaining per
-- budget kind in sorted kind order, with the hard-cap law stated in
-- the lines themselves, plus the compaction state and TTFT lines
-- the run record carries. 11 validation + 4 adversarial = 15 tests.
-- Run from repo root: busted --run=unit (or scripts/run-specs.sh).

local arithmetic = require('ai.harness.arithmetic')
local budget = require('ai.harness.budget')

---@param limits table<string, number>
---@param used table<string, number>?
---@return table run record in supervisor shape
local function make_run(limits, used)
	local b = assert(budget.new(limits))
	for kind, amount in pairs(used or {}) do
		assert(budget.consume(b, kind, amount))
	end
	return { id = 'run-1', state = 'running', budget = b }
end

---@param lines string[]
---@param needle string
---@return string?
local function find_line(lines, needle)
	for _, line in ipairs(lines) do
		if line:find(needle, 1, true) then
			return line
		end
	end
	return nil
end

describe('arithmetic lines (validation)', function()
	it('shows used, cap, percent, and remaining per kind', function()
		local run = make_run({ token = 200000, turn = 50 }, { token = 50000, turn = 5 })
		local lines = assert(arithmetic.lines(run))
		assert.are.equal('token: used 50000 of 200000 (25.0%), 150000 remaining', find_line(lines, 'token:'))
		assert.are.equal('turn: used 5 of 50 (10.0%), 45 remaining', find_line(lines, 'turn:'))
	end)

	it('orders kinds alphabetically for a stable display', function()
		local run = make_run({ turn = 50, byte = 1000, token = 100 }, {})
		local lines = assert(arithmetic.lines(run))
		local order = {}
		for _, line in ipairs(lines) do
			local kind = line:match('^(%a+): used')
			if kind ~= nil then
				order[#order + 1] = kind
			end
		end
		assert.are.same({ 'byte', 'token', 'turn' }, order)
	end)

	it('states the hard-cap law in the lines', function()
		local lines = assert(arithmetic.lines(make_run({ token = 100 }, {})))
		assert.is_truthy(find_line(lines, 'hard caps'))
	end)

	it('shows compaction as not enabled for a run without the opt-in', function()
		local lines = assert(arithmetic.lines(make_run({ token = 100 }, {})))
		assert.is_truthy(find_line(lines, 'Compaction: not enabled for this run'))
	end)

	it('shows an enabled run with no compaction yet', function()
		local run = make_run({ token = 100 }, {})
		run.compaction_enabled = true
		run.compaction = { count = 0, saved_tokens = 0, saved_bytes = 0, last = nil }
		local lines = assert(arithmetic.lines(run))
		assert.is_truthy(find_line(lines, 'Compaction: enabled; no compaction yet'))
	end)

	it('shows the compaction receipts after a compaction', function()
		local run = make_run({ token = 1000 }, {})
		run.compaction_enabled = true
		run.compaction = {
			count = 2,
			saved_tokens = 900,
			saved_bytes = 3600,
			last = {
				at_step = 'step-7',
				saved_tokens = 500,
				saved_bytes = 2000,
				summary_tokens = 100,
				summary_bytes = 400,
			},
		}
		local lines = assert(arithmetic.lines(run))
		assert.are.equal(
			'Compaction: 2 compaction(s), 900 tokens (3600 bytes) saved in total.',
			find_line(lines, 'Compaction:')
		)
		assert.are.equal(
			'Last compaction at step step-7: saved 500 tokens (2000 bytes); summary 100 tokens (400 bytes).',
			find_line(lines, 'Last compaction')
		)
	end)

	it('reports TTFT as not yet recorded before any completion', function()
		local lines = assert(arithmetic.lines(make_run({ token = 100 }, {})))
		assert.is_truthy(find_line(lines, 'TTFT / first-token timing: no model completion recorded'))
	end)

	it('reports TTFT as unmeasured when completions carried no first-token time', function()
		local run = make_run({ token = 100 }, {})
		run.ttft = { completions = 3, measured = 0, total_ms = 0, max_ms = nil, last_ms = nil }
		local lines = assert(arithmetic.lines(run))
		assert.is_truthy(find_line(lines, 'TTFT / first-token timing: unmeasured'))
		assert.is_truthy(find_line(lines, 'does not yield a first-token timestamp'))
	end)

	it('shows TTFT last, mean, and max over measured calls', function()
		local run = make_run({ token = 100 }, {})
		run.ttft = { completions = 3, measured = 2, total_ms = 300, max_ms = 200, last_ms = 200 }
		local lines = assert(arithmetic.lines(run))
		assert.are.equal(
			'TTFT / first-token timing: last 200 ms, mean 150 ms, max 200 ms over 2 measured call(s).',
			find_line(lines, 'TTFT')
		)
	end)

	it('headers the run id and state', function()
		local lines = assert(arithmetic.lines(make_run({ token = 100 }, {})))
		assert.are.equal('Budget arithmetic for run run-1 (state running):', lines[1])
	end)

	it('formats fractional cost with two decimals', function()
		local run = make_run({ cost = 2.75 }, { cost = 0.5 })
		local lines = assert(arithmetic.lines(run))
		assert.are.equal('cost: used 0.50 of 2.75 (18.2%), 2.25 remaining', find_line(lines, 'cost:'))
	end)
end)

describe('arithmetic lines (adversarial)', function()
	it('refuses a run with no budget', function()
		local lines, err = arithmetic.lines({ id = 'x', state = 'running' })
		assert.is_nil(lines)
		assert.are.equal('run has no budget to show', err)
	end)

	it('refuses a non-table run', function()
		local lines, err = arithmetic.lines(nil)
		assert.is_nil(lines)
		assert.are.equal('run has no budget to show', err)
	end)

	it('shows over-cap usage honestly: percent above 100, negative remaining', function()
		local b = assert(budget.new({ token = 100 }))
		b.used.token = 140 -- hand-forced past the cap; consume() would refuse
		local lines = assert(arithmetic.lines({ id = 'r', state = 'failed', budget = b }))
		assert.are.equal('token: used 140 of 100 (140.0%), -40 remaining', find_line(lines, 'token:'))
	end)

	it('survives a hand-built zero limit without dividing by zero', function()
		local b = { limits = { token = 0 }, used = { token = 0 } }
		local lines = assert(arithmetic.lines({ id = 'r', state = 'running', budget = b }))
		assert.are.equal('token: used 0 of 0 (0.0%), 0 remaining', find_line(lines, 'token:'))
	end)
end)
