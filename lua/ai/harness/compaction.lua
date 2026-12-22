-- /qompassai/Diver/lua/ai/harness/compaction.lua
-- Qompass AI Diver Agent Harness: run-context compaction (Tiger Style)
---@module 'ai.harness.compaction'
-- ----------------------------------------
-- When a run's recorded context approaches its token budget, the
-- oldest completed steps collapse into one bounded summary step,
-- buying headroom under the SAME hard cap: compaction never raises
-- a budget, never touches budget.used, and a run that still
-- exhausts its budget afterwards dies exactly the death budget.lua
-- always dealt. The shape mirrors the estate reference (phlow's
-- [context.compaction]): a named config — threshold fraction,
-- summary cap, minimum savings, minimum candidate steps — with
-- bounded values, unknown keys failing closed, and conservative
-- defaults (disabled until opted in).
--
-- Token counts are caller-measured: a step carries the token count
-- its producer measured, and this module never invents one. The one
-- count the module originates is the summary's own, returned by the
-- summariser the caller injects (the default summariser accounts
-- its text at SUMMARY_BYTES_PER_TOKEN bytes per token and says so).

local M = {}

---Largest summary the summariser may return, in tokens.
local SUMMARY_CAP_TOKENS_MAX = 65536
---Largest summary text, in bytes, whatever the token claim.
local SUMMARY_BYTES_MAX = 262144
---Largest candidate-step minimum / live-tail size the config accepts.
local STEPS_BOUND_MAX = 64
---The default summariser's stated accounting: bytes per token.
local SUMMARY_BYTES_PER_TOKEN = 4

---Default config values. Disabled: compaction is opt-in, exactly
---like the phlow reference; the numbers below are the conservative
---defaults a bare `enabled = true` acts on.
local DEFAULTS = {
	enabled = false,
	threshold_fraction = 0.75,
	summary_cap_tokens = 4096,
	min_savings_tokens = 512,
	min_candidate_steps = 2,
	live_tail_steps = 1,
}

---@class AiHarnessCompactionConfig
---@field enabled boolean
---@field threshold_fraction number
---@field summary_cap_tokens integer
---@field min_savings_tokens integer
---@field min_candidate_steps integer
---@field live_tail_steps integer

---Validate an integer-valued config field within [lo, hi].
---@param opts table
---@param key string
---@param lo integer
---@param hi integer
---@return integer? value
---@return string? err
local function int_field(opts, key, lo, hi)
	local value = opts[key]
	if value == nil then
		return DEFAULTS[key]
	end
	if type(value) ~= 'number' or value % 1 ~= 0 or value < lo or value > hi then
		return nil, string.format(
			'compaction.%s must be an integer in [%d, %d]',
			key,
			lo,
			hi
		)
	end
	return value
end

---Build a compaction config from operator opts. `nil` opts yields
---the defaults (disabled). Unknown keys fail closed: a misspelled
---key must never silently revert a guard to its default.
---@param opts? table
---@return AiHarnessCompactionConfig? config
---@return string? err
function M.new_config(opts)
	if opts == nil then
		local config = {}
		for key, value in pairs(DEFAULTS) do
			config[key] = value
		end
		return config
	end
	if type(opts) ~= 'table' then
		return nil, 'compaction opts must be a table when given'
	end
	for key in pairs(opts) do
		if DEFAULTS[key] == nil then
			return nil, 'unknown compaction key: ' .. tostring(key)
		end
	end
	local enabled = opts.enabled
	if enabled == nil then
		enabled = DEFAULTS.enabled
	end
	if type(enabled) ~= 'boolean' then
		return nil, 'compaction.enabled must be a boolean'
	end
	local threshold = opts.threshold_fraction
	if threshold == nil then
		threshold = DEFAULTS.threshold_fraction
	end
	if type(threshold) ~= 'number' or threshold <= 0 or threshold > 1 or threshold ~= threshold then
		return nil, 'compaction.threshold_fraction must be a number in (0, 1]'
	end
	local summary_cap, err = int_field(opts, 'summary_cap_tokens', 1, SUMMARY_CAP_TOKENS_MAX)
	if summary_cap == nil then
		return nil, err
	end
	local min_savings, savings_err = int_field(opts, 'min_savings_tokens', 0, SUMMARY_CAP_TOKENS_MAX)
	if min_savings == nil then
		return nil, savings_err
	end
	local min_candidates, candidates_err = int_field(opts, 'min_candidate_steps', 1, STEPS_BOUND_MAX)
	if min_candidates == nil then
		return nil, candidates_err
	end
	local live_tail, tail_err = int_field(opts, 'live_tail_steps', 0, STEPS_BOUND_MAX)
	if live_tail == nil then
		return nil, tail_err
	end
	return {
		enabled = enabled,
		threshold_fraction = threshold,
		summary_cap_tokens = summary_cap,
		min_savings_tokens = min_savings,
		min_candidate_steps = min_candidates,
		live_tail_steps = live_tail,
	}
end

---Validate one step record. A step is
---{ id, content, tokens, bytes?, completed?, pinned? }: the token
---count is the producer's measurement (a non-negative number,
---required — this module never invents one), bytes default to the
---content length, and completed/pinned default to false.
---@param step table
---@return table? clean
---@return string? err
function M.validate_step(step)
	if type(step) ~= 'table' then
		return nil, 'step must be a table'
	end
	if step.id == nil or (type(step.id) ~= 'string' and type(step.id) ~= 'number') then
		return nil, 'step.id must be a string or number'
	end
	if type(step.content) ~= 'string' then
		return nil, 'step.content must be a string'
	end
	if type(step.tokens) ~= 'number' or step.tokens < 0 or step.tokens ~= step.tokens then
		return nil, 'step.tokens must be a non-negative number (caller-measured)'
	end
	local bytes = step.bytes
	if bytes == nil then
		bytes = #step.content
	end
	if type(bytes) ~= 'number' or bytes < 0 then
		return nil, 'step.bytes must be a non-negative number when given'
	end
	if step.completed ~= nil and type(step.completed) ~= 'boolean' then
		return nil, 'step.completed must be a boolean when given'
	end
	if step.pinned ~= nil and type(step.pinned) ~= 'boolean' then
		return nil, 'step.pinned must be a boolean when given'
	end
	return {
		id = step.id,
		content = step.content,
		tokens = step.tokens,
		bytes = bytes,
		completed = step.completed == true,
		pinned = step.pinned == true,
		summary = step.summary == true,
	}
end

---The candidate prefix: the contiguous run of oldest steps outside
---the live tail that are completed and unpinned. The scan stops at
---the first step that is not a candidate, so what collapses is
---always a prefix of the history and everything after it — the live
---tail included — survives verbatim and in order.
---@param steps table[]
---@param config AiHarnessCompactionConfig
---@return integer count
---@return integer tokens
---@return integer bytes
local function candidate_prefix(steps, config)
	local limit = #steps - config.live_tail_steps
	local count, tokens, bytes = 0, 0, 0
	for i = 1, limit do
		local step = steps[i]
		if not step.completed or step.pinned then
			break
		end
		count = count + 1
		tokens = tokens + step.tokens
		bytes = bytes + step.bytes
	end
	return count, tokens, bytes
end

---Evaluate whether a step list should compact against a token
---limit. Pure: no mutation. Fires only when ALL of these hold:
---fill >= threshold_fraction * limit (the same boundary the
---display shows), the candidate prefix has at least
---min_candidate_steps steps, and the worst-case savings — candidate
---tokens minus a summary AT the cap — still clears
---min_savings_tokens (so a compaction that happens is guaranteed
---to save at least the floor once its summary is within the cap).
---@param steps table[]
---@param token_limit number
---@param config AiHarnessCompactionConfig
---@return table decision {fires, reason, fill_tokens, trigger_tokens, candidate_count, candidate_tokens}
function M.evaluate(steps, token_limit, config)
	assert(type(steps) == 'table', 'steps required')
	assert(type(token_limit) == 'number' and token_limit > 0, 'token limit must be positive')
	assert(type(config) == 'table', 'compaction config required')
	local fill = 0
	for _, step in ipairs(steps) do
		fill = fill + step.tokens
	end
	local trigger = math.ceil(config.threshold_fraction * token_limit)
	local count, candidate_tokens = candidate_prefix(steps, config)
	local decision = {
		fires = false,
		fill_tokens = fill,
		trigger_tokens = trigger,
		candidate_count = count,
		candidate_tokens = candidate_tokens,
	}
	if fill < trigger then
		decision.reason = 'below threshold'
	elseif count < config.min_candidate_steps then
		decision.reason = 'too few candidate steps'
	elseif candidate_tokens - config.summary_cap_tokens < config.min_savings_tokens then
		decision.reason = 'savings below floor'
	else
		decision.fires = true
		decision.reason = 'threshold reached'
	end
	return decision
end

---The default summariser: a deterministic bounded digest of the
---collapsed steps. Its token count is its text length accounted at
---SUMMARY_BYTES_PER_TOKEN bytes per token — the summariser's own
---stated accounting, not a measurement of any model's tokenizer.
---@param steps table[] the candidate steps being collapsed
---@return string text
---@return integer tokens
function M.default_summarise(steps)
	local first = steps[1]
	local last = steps[#steps]
	local function excerpt(step)
		local text = step.content:gsub('%s+', ' ')
		if #text > 60 then
			text = text:sub(1, 60) .. '...'
		end
		return text
	end
	local text = string.format(
		'[compacted summary of %d steps: %s ... %s]',
		#steps,
		excerpt(first),
		excerpt(last)
	)
	return text, math.ceil(#text / SUMMARY_BYTES_PER_TOKEN)
end

---Collapse a run's candidate prefix into one summary step, when
---the evaluation fires and the produced summary honours the cap
---and the savings floor. On any decline the run is NOT mutated.
---The budget is never touched: saved tokens are context headroom,
---not budget credit.
---@param run table run record (steps, compaction state)
---@param token_limit number the run's token budget limit
---@param config AiHarnessCompactionConfig
---@param summarise fun(steps: table[]): (string, number)
---@return table? receipt {at_step, candidates, saved_tokens, saved_bytes, summary_tokens, summary_bytes}
---@return string? reason decline reason when no compaction happened
function M.compact(run, token_limit, config, summarise)
	assert(type(run) == 'table' and type(run.steps) == 'table', 'run with steps required')
	assert(type(summarise) == 'function', 'summarise function required')
	local decision = M.evaluate(run.steps, token_limit, config)
	if not decision.fires then
		return nil, decision.reason
	end
	local count, candidate_tokens, candidate_bytes = candidate_prefix(run.steps, config)
	local candidates = {}
	for i = 1, count do
		candidates[i] = run.steps[i]
	end
	local text, summary_tokens = summarise(candidates)
	if type(text) ~= 'string' or type(summary_tokens) ~= 'number' then
		return nil, 'summariser returned a malformed summary'
	end
	if summary_tokens > config.summary_cap_tokens or #text > SUMMARY_BYTES_MAX then
		return nil, 'summary exceeds cap'
	end
	local saved_tokens = candidate_tokens - summary_tokens
	if saved_tokens < config.min_savings_tokens then
		return nil, 'savings below floor'
	end
	local saved_bytes = candidate_bytes - #text
	local summary_step = {
		id = 'summary-' .. tostring((run.compaction and run.compaction.count or 0) + 1),
		content = text,
		tokens = summary_tokens,
		bytes = #text,
		completed = true,
		pinned = true,
		summary = true,
	}
	local steps = { summary_step }
	for i = count + 1, #run.steps do
		steps[#steps + 1] = run.steps[i]
	end
	run.steps = steps
	if run.compaction == nil then
		run.compaction = { count = 0, saved_tokens = 0, saved_bytes = 0, last = nil }
	end
	run.compaction.count = run.compaction.count + 1
	run.compaction.saved_tokens = run.compaction.saved_tokens + saved_tokens
	run.compaction.saved_bytes = run.compaction.saved_bytes + saved_bytes
	local receipt = {
		at_step = candidates[#candidates].id,
		candidates = count,
		saved_tokens = saved_tokens,
		saved_bytes = saved_bytes,
		summary_tokens = summary_tokens,
		summary_bytes = #text,
	}
	run.compaction.last = receipt
	return receipt
end

return M
