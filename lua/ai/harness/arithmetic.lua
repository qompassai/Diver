-- /qompassai/Diver/lua/ai/harness/arithmetic.lua
-- Qompass AI Diver Agent Harness: visible budget arithmetic (Tiger Style)
---@module 'ai.harness.arithmetic'
-- ----------------------------------------
-- The display half of budget.lua: for one run, the numbers a user
-- needs to see BEFORE a budget ends the run — per budget kind, the
-- amount used, the cap, the percentage consumed, and the headroom
-- left. Pure computation over a run record; the commands layer
-- renders the lines into a scratch buffer.
--
-- Honesty contract: budgets are hard caps, compaction or not: at
-- 100% of any kind the supervisor emits budget.exhausted and the
-- run finishes 'failed' ("budget exhausted"). Compaction (see
-- ai.harness.compaction) collapses older steps into a bounded
-- summary as the context approaches the token cap — it buys
-- headroom under the same cap, never raises it — and the lines
-- below show its state from the run record itself: count, last
-- compaction point, tokens/bytes saved, summary size. TTFT is
-- shown from the run's recorded completions when the provider
-- path yielded a first-token time, and reported as unmeasured,
-- with the reason, when it did not. Nothing is estimated.

local M = {}

---Largest line count M.lines can return: header, the law lines, and
---one line per budget kind, with headroom over today's six kinds.
local LINES_MAX = 16

---Format a budget number: whole numbers without a fraction,
---anything else (cost) with two decimals.
---@param value number
---@return string
local function fmt_number(value)
	if value % 1 == 0 then
		return string.format('%.0f', value)
	end
	return string.format('%.2f', value)
end

---Percentage of `limit` consumed by `used`, one decimal place. A
---non-positive limit cannot occur in a budget built by budget.new;
---the guard keeps a hand-built run record from dividing by zero.
---@param used number
---@param limit number
---@return string
local function fmt_percent(used, limit)
	if limit <= 0 then
		return '0.0'
	end
	return string.format('%.1f', (used / limit) * 100)
end

---The compaction lines for one run, from the run's own compaction
---state: not enabled, enabled but not yet fired, or the receipts —
---how many compactions, where the last one landed, what it saved,
---and the size of the summary it left behind.
---@param run table run record (supervisor shape)
---@return string[]
function M.compaction_lines(run)
	local state = run.compaction
	if run.compaction_enabled ~= true then
		return { 'Compaction: not enabled for this run; the token budget is the only guard.' }
	end
	if type(state) ~= 'table' or state.count == 0 or state.last == nil then
		return {
			'Compaction: enabled; no compaction yet (older steps collapse into a',
			'bounded summary as the context approaches the token budget).',
		}
	end
	local last = state.last
	return {
		string.format(
			'Compaction: %d compaction(s), %s tokens (%s bytes) saved in total.',
			state.count,
			fmt_number(state.saved_tokens),
			fmt_number(state.saved_bytes)
		),
		string.format(
			'Last compaction at step %s: saved %s tokens (%s bytes); summary %s tokens (%s bytes).',
			tostring(last.at_step),
			fmt_number(last.saved_tokens),
			fmt_number(last.saved_bytes),
			fmt_number(last.summary_tokens),
			fmt_number(last.summary_bytes)
		),
	}
end

---The TTFT line for one run: last / mean / max over the model
---completions whose provider path yielded a first-token time, or
---the honest absence — no completion yet, or completions that
---carried no first-token time (the current provider paths yield
---none: their adapters do not stream token timings).
---@param run table run record (supervisor shape)
---@return string
function M.ttft_line(run)
	local stats = run.ttft
	if type(stats) ~= 'table' or stats.completions == 0 then
		return 'TTFT / first-token timing: no model completion recorded for this run yet.'
	end
	if stats.measured == 0 then
		return 'TTFT / first-token timing: unmeasured — the provider path does not yield a first-token timestamp.'
	end
	return string.format(
		'TTFT / first-token timing: last %s ms, mean %s ms, max %s ms over %d measured call(s).',
		fmt_number(stats.last_ms),
		fmt_number(stats.total_ms / stats.measured),
		fmt_number(stats.max_ms),
		stats.measured
	)
end

---The arithmetic lines for one run: header, the hard-cap law in
---plain words, then one line per limited budget kind, kinds sorted
---for a stable display. Returns (nil, err) when the run carries no
---budget to measure.
---@param run table run record (supervisor shape: id, state, budget)
---@return string[]? lines
---@return string? err
function M.lines(run)
	if type(run) ~= 'table' or type(run.budget) ~= 'table' then
		return nil, 'run has no budget to show'
	end
	local budget = run.budget
	local lines = {}
	lines[#lines + 1] = string.format(
		'Budget arithmetic for run %s (state %s):',
		tostring(run.id),
		tostring(run.state)
	)
	lines[#lines + 1] = 'Budgets are hard caps: at 100% of any kind the run ends (budget exhausted).'
	for _, line in ipairs(M.compaction_lines(run)) do
		lines[#lines + 1] = line
	end
	lines[#lines + 1] = M.ttft_line(run)
	local kinds = {}
	for kind in pairs(budget.limits or {}) do
		kinds[#kinds + 1] = kind
	end
	table.sort(kinds)
	for _, kind in ipairs(kinds) do
		local limit = budget.limits[kind]
		local used = (budget.used and budget.used[kind]) or 0
		lines[#lines + 1] = string.format(
			'%s: used %s of %s (%s%%), %s remaining',
			kind,
			fmt_number(used),
			fmt_number(limit),
			fmt_percent(used, limit),
			fmt_number(limit - used)
		)
	end
	assert(#lines <= LINES_MAX, 'arithmetic line bound exceeded')
	return lines
end

return M
