-- /qompassai/Diver/lua/ai/harness/supervisor.lua
-- Qompass AI Diver Agent Harness: run lifecycle supervisor (Tiger Style)
---@module 'ai.harness.supervisor'
-- ----------------------------------------
-- Owns all asynchronous run work: structured parent/child ownership,
-- cooperative cancellation, per-run deadlines, concurrency limits, bounded
-- retry with backoff, idempotent finish, and generation tokens that discard
-- stale callbacks. No vim.wait() anywhere and no polling loop: supervision
-- is event-driven (sink-append wakes plus per-run one-shot libuv timers),
-- and tick() is retained as the deterministic test driver. Also owns
-- the tool dispatch path: the only route from a registered tool name to
-- its run function, gated by policy on every call.

local adapter = require('ai.harness.adapter')
local approval = require('ai.harness.approval')
local budget = require('ai.harness.budget')
local compaction = require('ai.harness.compaction')
local types = require('ai.harness.types')

local M = {}

local DEFAULT_BUDGET_LIMITS = {
	byte = 10000000,
	time_ms = 600000,
	token = 200000,
	tool_call = 200,
	turn = 50,
}
local DEFAULT_TIMEOUT_MS = 600000
local RETRY_ATTEMPTS_MAX = 4
local RETRY_BASE_MS = 1000
local RETRY_MAX_MS = 60000
local RUNS_MAX = 256
---Most context steps one run retains. Compactions shrink the list;
---a run that reaches the bound without compacting refuses new steps
---rather than growing without limit.
local STEPS_MAX = 512

---The libuv handle factory, or nil outside Neovim / in tests. Looked up
---on every call so tests can stub timer creation.
---@return table? uv
local function vim_uv()
	if vim == nil then
		return nil
	end
	return vim.uv or vim.loop
end

---Stop and close a timer handle; safe on nil and on closing handles.
---@param handle? table
local function cancel_timer(handle)
	if handle == nil then
		return
	end
	pcall(handle.stop, handle)
	pcall(handle.close, handle)
end

---Arm a one-shot timer that closes itself, runs `on_fire`, then wakes
---the supervisor. Returns nil when no timer facility exists (plain Lua,
---busted): supervision then advances only via explicit tick()/wake().
---@param sup table
---@param at integer|fun(): integer? deadline instant, or a getter for it
---@param reason string
---@param on_fire? fun()
---@return table? handle
local function new_oneshot(sup, at, reason, on_fire)
	local uv = vim_uv()
	if uv == nil or type(uv.new_timer) ~= 'function' then
		return nil
	end
	local function target_ns()
		if type(at) == 'function' then
			return at()
		end
		return at
	end
	if type(target_ns()) ~= 'number' then
		return nil
	end
	local handle = uv.new_timer()
	if handle == nil then
		return nil
	end
	-- libuv may deliver a timer slightly before the requested instant
	-- (the delay is floored to whole milliseconds, and the timer clock
	-- is not the hrtime clock), so an early delivery re-arms for the
	-- remainder instead of waking early: a one-shot that fired before
	-- its instant would otherwise be spent with nothing re-armed.
	local fire, deliver
	fire = function()
		local target = target_ns()
		local remaining_ns = type(target) == 'number' and (target - types.now_ns()) or 0
		if remaining_ns > 0 then
			handle:start(math.max(1, math.ceil(remaining_ns / 1000000)), 0, deliver)
			return
		end
		cancel_timer(handle)
		if on_fire ~= nil then
			on_fire()
		end
		M.wake(sup, types.now_ns(), reason)
	end
	if vim ~= nil and type(vim.schedule_wrap) == 'function' then
		deliver = vim.schedule_wrap(fire)
	elseif vim ~= nil and type(vim.schedule) == 'function' then
		deliver = function()
			vim.schedule(fire)
		end
	else
		deliver = fire
	end
	local delay_ms = math.max(0, math.floor((target_ns() - types.now_ns()) / 1000000))
	handle:start(delay_ms, 0, deliver)
	return handle
end

---Cancel every timer tracked on a run. Called on terminal entry: a
---leaked libuv handle keeps the event loop alive, so terminal runs must
---hold zero live handles.
---@param run AiHarnessRun
local function cancel_run_timers(run)
	if run._timers == nil then
		return
	end
	for _, handle in ipairs(run._timers) do
		cancel_timer(handle)
	end
	run._timers = {}
end

---Arm a one-shot tracked on the run (deadline, retry). The handle
---removes itself from the tracking table when it fires.
---@param sup table
---@param run AiHarnessRun
---@param at_ns integer?|fun(): integer?
---@param reason string
local function schedule_run_oneshot(sup, run, at_ns, reason)
	if type(at_ns) ~= 'number' and type(at_ns) ~= 'function' then
		return
	end
	if run._timers == nil then
		run._timers = {}
	end
	local handle
	handle = new_oneshot(sup, at_ns, reason, function()
		for i, tracked in ipairs(run._timers) do
			if tracked == handle then
				table.remove(run._timers, i)
				break
			end
		end
	end)
	if handle ~= nil then
		run._timers[#run._timers + 1] = handle
	end
end

---Ask for a supervision pass without running one inline. The pass is
---armed as a zero-delay one-shot, so it runs on a later event-loop turn,
---never inside the append that requested it (a pass interleaved into a
---half-finished lifecycle operation could, for example, time out a run
---between its queued and running transitions). Appends that land during
---a pass only set the pending flag (the pass earns one trailing pass);
---appends outside a pass coalesce into the one armed pass. Without a
---timer facility (plain Lua, busted) the request is dropped and tests
---drive wake()/tick() directly, per the Phase 2 spec.
---@param sup table
local function request_wake(sup)
	if sup._waking then
		sup._wake_pending = true
		return
	end
	if sup._wake_scheduled then
		return
	end
	local uv = vim_uv()
	if uv == nil or type(uv.new_timer) ~= 'function' then
		return
	end
	local handle = uv.new_timer()
	if handle == nil then
		return
	end
	sup._wake_scheduled = true
	local function fire()
		cancel_timer(handle)
		sup._wake_scheduled = false
		M.wake(sup, types.now_ns(), 'sink')
	end
	if vim ~= nil and type(vim.schedule_wrap) == 'function' then
		handle:start(0, 0, vim.schedule_wrap(fire))
	else
		handle:start(0, 0, fire)
	end
end

---@class AiHarnessRun
---@field id string
---@field parent_id? string
---@field root_id string
---@field workflow string
---@field adapter string
---@field workspace string
---@field goal string
---@field state string
---@field attempt integer
---@field created_ns integer
---@field deadline_ns? integer
---@field budget AiHarnessBudget
---@field extensions table
---@field _terminal_emitted boolean
---@field acceptance? table
---@field children string[]
---@field generation integer
---@field handle? table
---@field retry_at_ns? integer
---@field _timers table[]
---@field steps table[] recorded context steps (compaction input)
---@field compaction table compaction state (count, saved, last receipt)
---@field compaction_enabled boolean whether compaction can fire for this run
---@field ttft? table first-token stats over model completions

---Create a supervisor. `opts.registry` and `opts.sink` are required;
---policy/approvals/store/telemetry are optional collaborators.
---`opts.compaction` is the compaction config (see
---ai.harness.compaction; absent = disabled defaults) and
---`opts.compaction_summarise` an optional summariser override; a
---malformed compaction config fails construction, closed.
---@param opts table
---@return table? sup
---@return string? err
function M.new(opts)
	if type(opts) ~= 'table' then
		return nil, 'supervisor opts must be a table'
	end
	if type(opts.registry) ~= 'table' then
		return nil, 'supervisor opts.registry is required'
	end
	if type(opts.sink) ~= 'table' then
		return nil, 'supervisor opts.sink is required'
	end
	local compaction_config, compaction_err = compaction.new_config(opts.compaction)
	if compaction_config == nil then
		return nil, compaction_err
	end
	if opts.compaction_summarise ~= nil and type(opts.compaction_summarise) ~= 'function' then
		return nil, 'supervisor opts.compaction_summarise must be a function when given'
	end
	local sup = {
		_wake_pending = false,
		_wake_scheduled = false,
		_waking = false,
		compaction = compaction_config,
		compaction_summarise = opts.compaction_summarise,
		default_timeout_ms = opts.default_timeout_ms or DEFAULT_TIMEOUT_MS,
		last_seq = 0,
		last_tick_ns = types.now_ns(),
		policy = opts.policy,
		registry = opts.registry,
		run_count = 0,
		runs = {},
		runs_max = opts.runs_max or RUNS_MAX,
		sink = opts.sink,
		store = opts.store,
		telemetry = opts.telemetry,
		wake_count = 0,
	}
	if opts.approvals ~= nil then
		sup.approvals = opts.approvals
	else
		-- The supervisor's own queue arms an expiry one-shot per request
		-- and cancels it on decision (Decision 3).
		sup.approvals = approval.new({
			on_decide = function(entry)
				cancel_timer(entry._timer)
				entry._timer = nil
			end,
			on_request = function(entry)
				local handle
				handle = new_oneshot(
					sup,
					function()
						return entry.deadline_ns
					end,
					'approval',
					function()
						if entry._timer == handle then
							entry._timer = nil
						end
					end
				)
				entry._timer = handle
			end,
		})
	end
	if type(sup.sink.on_append) == 'function' then
		sup.sink:on_append(function(_event)
			request_wake(sup)
		end)
	end
	return sup
end

---Move a run to a new state. Invalid transitions become diagnostic events,
---never silent mutations. Terminal states emit run.finished exactly once
---per attempt.
---@param sup table
---@param run AiHarnessRun
---@param to string
---@param payload? table
---@return boolean|nil ok
---@return string? err
local function transition(sup, run, to, payload)
	if not types.can_transition(run.state, to) then
		sup.sink:append(run.id, 'diagnostic.observed', {
			kind = 'invalid_transition',
			from = run.state,
			to = to,
		}, { source = 'supervisor' })
		return nil, 'invalid transition ' .. run.state .. ' -> ' .. to
	end
	local from = run.state
	run.state = to
	if types.is_terminal(to) then
		cancel_run_timers(run)
	end
	sup.sink:append(run.id, 'run.state_changed', {
		from = from,
		to = to,
		attempt = run.attempt,
	}, { source = 'supervisor' })
	if types.is_terminal(to) and not run._terminal_emitted then
		run._terminal_emitted = true
		sup.sink:append(run.id, 'run.finished', {
			state = to,
			attempt = run.attempt,
			reason = payload ~= nil and payload.reason or nil,
		}, { source = 'supervisor' })
	end
	return true
end

---Create a run. The spec's workflow must resolve in the registry: an
---unknown workflow name fails closed and no run is created. Resolution
---is an existence check only; adapter selection is unchanged (the
---spec's adapter, never the workflow definition's, launches the run).
---@param sup table
---@param spec table
---@return AiHarnessRun? run
---@return string? err
function M.create(sup, spec)
	assert(sup ~= nil, 'supervisor required')
	local valid, err = types.validate_run_spec(spec)
	if not valid then
		return nil, err
	end
	local registry = require('ai.harness.registry')
	if registry.get_workflow(sup.registry, spec.workflow) == nil then
		return nil, 'unknown workflow: ' .. spec.workflow
	end
	if sup.run_count >= sup.runs_max then
		return nil, 'supervisor run bound exceeded'
	end
	local parent = nil
	if spec.parent_id ~= nil then
		parent = sup.runs[spec.parent_id]
		if parent == nil then
			return nil, 'unknown parent run: ' .. tostring(spec.parent_id)
		end
		if types.is_terminal(parent.state) then
			return nil, 'parent run is already terminal'
		end
	end
	local run_budget, budget_err = budget.new(spec.budget or DEFAULT_BUDGET_LIMITS)
	if run_budget == nil then
		return nil, budget_err
	end
	local now_ns = types.now_ns()
	local timeout_ms = spec.timeout_ms or sup.default_timeout_ms
	local run = {
		id = types.new_id('run'),
		parent_id = spec.parent_id,
		root_id = parent ~= nil and parent.root_id or nil,
		workflow = spec.workflow,
		adapter = spec.adapter,
		workspace = spec.workspace,
		goal = spec.goal,
		state = 'created',
		attempt = 1,
		created_ns = now_ns,
		deadline_ns = now_ns + math.floor(timeout_ms * 1000000),
		budget = run_budget,
		extensions = spec.extensions or {},
		acceptance = spec.acceptance,
		generation = 0,
		children = {},
		_terminal_emitted = false,
		_timers = {},
		steps = {},
		compaction = { count = 0, saved_tokens = 0, saved_bytes = 0, last = nil },
		compaction_enabled = sup.compaction.enabled,
		ttft = nil,
	}
	if run.root_id == nil then
		run.root_id = run.id
	end
	sup.runs[run.id] = run
	sup.run_count = sup.run_count + 1
	if parent ~= nil then
		parent.children[#parent.children + 1] = run.id
	end
	sup.sink:append(run.id, 'run.created', {
		workflow = run.workflow,
		parent_id = run.parent_id,
		workspace = run.workspace,
	}, { source = 'supervisor' })
	schedule_run_oneshot(sup, run, function()
		return run.deadline_ns
	end, 'deadline')
	---@cast run AiHarnessRun
	return run
end

---Launch a queued run through its adapter. Shared by start_run, resume,
---and retry promotion.
---@param sup table
---@param run AiHarnessRun
---@param adapter_name? string
---@return boolean|nil ok
---@return string? err
local function launch(sup, run, adapter_name)
	local registry = require('ai.harness.registry')
	local name = adapter_name or run.adapter
	local chosen
	if name ~= nil then
		chosen = registry.get_adapter(sup.registry, name)
		if chosen == nil then
			return nil, 'unknown adapter: ' .. tostring(name)
		end
	else
		local adapters = {}
		for _, adapter_n in ipairs(registry.list_adapters(sup.registry)) do
			adapters[adapter_n] = registry.get_adapter(sup.registry, adapter_n)
		end
		local negotiated, negotiate_err = adapter.negotiate(adapters, { cancellation = true })
		if negotiated == nil then
			return nil, negotiate_err
		end
		chosen = negotiated
		name = chosen.name
	end
	run.adapter = name
	-- Policy gate (Fix 3): classify risk from the adapter's probe
	-- attestation and consult policy before any start. Classification
	-- fails closed: only a probe that succeeds and attests
	-- remote == false classifies as 'process'; every other outcome
	-- (remote, raising probe, malformed caps, no probe) is 'network'.
	local policy_mod = require('ai.harness.policy')
	local probe_ok, caps = pcall(chosen.probe)
	local risk = 'network'
	if probe_ok and type(caps) == 'table' and caps.remote == false then
		risk = 'process'
	end
	local decision = policy_mod.decide(sup.policy, {
		adapter = name,
		paths = { run.workspace },
		risk = risk,
		workspace = run.workspace,
	})
	if decision.decision ~= 'allow' then
		transition(sup, run, 'failed', { reason = 'policy denied: ' .. decision.reason })
		return nil, 'policy denied: ' .. tostring(decision.reason)
	end
	local start_ok, handle, start_err = pcall(chosen.start, run, sup.sink)
	if not start_ok then
		handle, start_err = nil, handle
	end
	if handle == nil then
		transition(sup, run, 'failed', { reason = 'invalid_adapter: ' .. tostring(start_err) })
		return nil, tostring(start_err)
	end
	run.handle = handle
	local ok, trans_err = transition(sup, run, 'running')
	if not ok then
		return nil, trans_err
	end
	sup.sink:append(run.id, 'run.started', {
		adapter = name,
		attempt = run.attempt,
	}, { source = 'supervisor' })
	return true
end

---@param sup table
---@param run_id string
---@param adapter_name? string
---@return boolean|nil ok
---@return string? err
function M.start_run(sup, run_id, adapter_name)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	local ok, err = transition(sup, run, 'queued')
	if not ok then
		return nil, err
	end
	return launch(sup, run, adapter_name)
end

---@param sup table
---@param run AiHarnessRun
---@return boolean live
local function has_live_children(sup, run)
	for _, child_id in ipairs(run.children) do
		local child = sup.runs[child_id]
		if child ~= nil and not types.is_terminal(child.state) then
			return true
		end
	end
	return false
end

---Finish a run with a terminal outcome. A parent cannot finish while it
---owns live children.
---@param sup table
---@param run_id string
---@param outcome 'completed'|'failed'|'cancelled'|'timed_out'
---@param reason? string
---@return boolean|nil ok
---@return string? err
function M.finish(sup, run_id, outcome, reason)
	assert(sup ~= nil, 'supervisor required')
	if outcome ~= 'completed' and outcome ~= 'failed' and outcome ~= 'cancelled' and outcome ~= 'timed_out' then
		return nil, 'unknown outcome: ' .. tostring(outcome)
	end
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	if has_live_children(sup, run) then
		return nil, 'parent run owns live children'
	end
	if run.handle ~= nil and run.handle.closed ~= true then
		local adapter_mod = require('ai.harness.registry').get_adapter(sup.registry, run.adapter)
		if adapter_mod ~= nil then
			pcall(adapter_mod.close, run.handle)
		end
	end
	return transition(sup, run, outcome, { reason = reason })
end

---Cooperative cancellation: invalidate the generation so stale adapter
---callbacks are dropped, ask the adapter to cancel, then mark cancelled.
---@param sup table
---@param run_id string
---@param reason? string
---@return boolean|nil ok
---@return string? err
function M.cancel(sup, run_id, reason)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	if types.is_terminal(run.state) then
		return nil, 'run is already terminal: ' .. run.state
	end
	run.generation = run.generation + 1
	if run.handle ~= nil then
		local adapter_mod = require('ai.harness.registry').get_adapter(sup.registry, run.adapter)
		if adapter_mod ~= nil then
			pcall(adapter_mod.cancel, run.handle, reason or 'cancelled')
		end
	end
	return transition(sup, run, 'cancelled', { reason = reason })
end

---Re-queue a settled run for a fresh attempt. Attempt counter and
---generation advance; terminal-event guard resets for the new attempt.
---@param sup table
---@param run_id string
---@return boolean|nil ok
---@return string? err
function M.resume(sup, run_id)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	if not types.is_terminal(run.state) then
		return nil, 'resume requires a terminal run'
	end
	-- Validate before mutating (Fix 4): a run whose state cannot
	-- re-queue (completed) is rejected with its record untouched.
	if not types.can_transition(run.state, 'queued') then
		if run.state == 'completed' then
			return nil, 'completed runs are not resumable: re-run the spec with run() instead'
		end
		return nil, 'run cannot be resumed from state: ' .. run.state
	end
	run.attempt = run.attempt + 1
	run.generation = run.generation + 1
	run._terminal_emitted = false
	run.handle = nil
	local ok, err = transition(sup, run, 'queued')
	if not ok then
		return nil, err
	end
	schedule_run_oneshot(sup, run, function()
		return run.deadline_ns
	end, 'deadline')
	return launch(sup, run, run.adapter)
end

---Schedule a retry for a classified transient failure. Bounded attempts
---with exponential backoff and jitter; tick() promotes when due.
---@param sup table
---@param run_id string
---@param reason? string
---@return boolean|nil ok
---@return string? err
function M.retry_run(sup, run_id, reason)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	if run.attempt >= RETRY_ATTEMPTS_MAX then
		return nil, 'retry attempt ceiling exceeded'
	end
	local ok, err = transition(sup, run, 'retry_wait', { reason = reason })
	if not ok then
		return nil, err
	end
	run.attempt = run.attempt + 1
	local backoff_ms = math.min(RETRY_BASE_MS * (2 ^ (run.attempt - 2)), RETRY_MAX_MS)
	local jitter_ms = math.random(0, RETRY_BASE_MS)
	run.retry_at_ns = types.now_ns() + ((backoff_ms + jitter_ms) * 1000000)
	schedule_run_oneshot(sup, run, function()
		return run.retry_at_ns
	end, 'retry')
	return true
end

---Spawn a child run owned by `parent_id`.
---@param sup table
---@param parent_id string
---@param spec table
---@return AiHarnessRun? run
---@return string? err
function M.spawn_child(sup, parent_id, spec)
	assert(sup ~= nil, 'supervisor required')
	if type(spec) ~= 'table' then
		return nil, 'child spec must be a table'
	end
	spec.parent_id = parent_id
	return M.create(sup, spec)
end

---Consume budget for a run; emits budget.exhausted on overflow.
---@param sup table
---@param run_id string
---@param kind string
---@param amount number
---@return boolean|nil ok
---@return string? err
function M.consume(sup, run_id, kind, amount)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	local ok, err = budget.consume(run.budget, kind, amount)
	if not ok then
		sup.sink:append(run.id, 'budget.exhausted', { kind = kind }, { source = 'supervisor' })
		return nil, err
	end
	return true
end

---Record one context step on a run and, when compaction is enabled
---and the run's token budget is the measure, collapse the oldest
---completed steps if the context has reached the configured
---threshold. The step's token count is the caller's measurement;
---compaction buys headroom under the same hard token cap — it
---never touches budget.used and never raises the limit. A
---compaction emits context.truncated with its receipt, so the
---display and the event stream agree with the step list.
---@param sup table
---@param run_id string
---@param step table {id, content, tokens, bytes?, completed?, pinned?}
---@return boolean|nil ok
---@return table|string|nil receipt_or_err compaction receipt when one fired
function M.record_step(sup, run_id, step)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return nil, 'unknown run: ' .. tostring(run_id)
	end
	local clean, err = compaction.validate_step(step)
	if clean == nil then
		return nil, err
	end
	if #run.steps >= STEPS_MAX then
		return nil, 'run step bound exceeded'
	end
	run.steps[#run.steps + 1] = clean
	local token_limit = run.budget.limits.token
	if sup.compaction.enabled and token_limit ~= nil then
		local receipt = compaction.compact(
			run,
			token_limit,
			sup.compaction,
			sup.compaction_summarise or compaction.default_summarise
		)
		if receipt ~= nil then
			sup.sink:append(run.id, 'context.truncated', {
				at_step = receipt.at_step,
				candidates = receipt.candidates,
				saved_tokens = receipt.saved_tokens,
				saved_bytes = receipt.saved_bytes,
				summary_tokens = receipt.summary_tokens,
				summary_bytes = receipt.summary_bytes,
			}, { source = 'supervisor' })
			return true, receipt
		end
	end
	return true, nil
end

---Fold one model completion's first-token time into a run's TTFT
---stats. Called only when the completion payload carried a numeric
---ttft_ms — the provider path yielded a first-token timestamp for
---that call. Completions without one still count as completions,
---so the display can say how many calls went unmeasured.
---@param run AiHarnessRun
---@param ttft_ms number?
local function record_ttft(run, ttft_ms)
	if run.ttft == nil then
		run.ttft = { completions = 0, measured = 0, total_ms = 0, max_ms = nil, last_ms = nil }
	end
	local stats = run.ttft
	stats.completions = stats.completions + 1
	if type(ttft_ms) == 'number' then
		stats.measured = stats.measured + 1
		stats.total_ms = stats.total_ms + ttft_ms
		stats.last_ms = ttft_ms
		if stats.max_ms == nil or ttft_ms > stats.max_ms then
			stats.max_ms = ttft_ms
		end
	end
end

---Stale-callback guard for async adapter code.
---@param sup table
---@param run_id string
---@param generation integer
---@return boolean fresh
function M.check_generation(sup, run_id, generation)
	assert(sup ~= nil, 'supervisor required')
	local run = sup.runs[run_id]
	if run == nil then
		return false
	end
	return run.generation == generation
end

---@param sup table
---@param run_id string
---@return AiHarnessRun?
function M.get(sup, run_id)
	assert(sup ~= nil, 'supervisor required')
	return sup.runs[run_id]
end

---All runs, oldest first.
---@param sup table
---@return AiHarnessRun[]
function M.list(sup)
	assert(sup ~= nil, 'supervisor required')
	local out = {}
	for _, run in pairs(sup.runs) do
		out[#out + 1] = run
	end
	table.sort(out, function(a, b)
		return a.created_ns < b.created_ns
	end)
	return out
end

---@param t table
---@return string[] keys Keys in sorted order for deterministic iteration.
local function sorted_keys(t)
	local keys = {}
	for key in pairs(t) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return keys
end

---Validate dispatch args against a tool's input_schema. The schema maps
---field names to { type = ..., required = ... }; types are the Lua type
---names plus 'integer'. Unknown arguments are rejected: a misspelled
---field must fail here, never be silently dropped.
---@param name string
---@param def table
---@param args table
---@return boolean|nil ok
---@return string? err
local function validate_tool_args(name, def, args)
	local schema = def.input_schema
	for _, field in ipairs(sorted_keys(schema)) do
		local spec = schema[field]
		if type(spec) ~= 'table' or type(spec.type) ~= 'string' then
			return nil, 'tool ' .. name .. ' has a malformed input_schema at field: ' .. field
		end
		local value = args[field]
		if value == nil then
			if spec.required then
				return nil, 'missing required argument: ' .. field
			end
		elseif spec.type == 'integer' then
			if type(value) ~= 'number' or value % 1 ~= 0 then
				return nil, 'argument ' .. field .. ' must be an integer'
			end
		elseif type(value) ~= spec.type then
			return nil, 'argument ' .. field .. ' must be a ' .. spec.type
		end
	end
	for _, field in ipairs(sorted_keys(args)) do
		if schema[field] == nil then
			return nil, 'unknown argument: ' .. tostring(field)
		end
	end
	return true
end

---Names of all registered tools, in sorted order.
---@param sup table
---@return string[]
function M.list_tools(sup)
	assert(sup ~= nil, 'supervisor required')
	local registry = require('ai.harness.registry')
	return registry.list_tools(sup.registry)
end

---Dispatch one registered tool by name: the only path from a tool name
---to a side effect. Registry lookup, input_schema validation, then the
---policy gate; fail-closed at every step. An unknown tool, malformed
---args, a missing policy, a deny, or an approval decision all return a
---structured error and the tool's run is never invoked (approval routing
---belongs to run-scoped callers, not this synchronous path). A tool
---without a declared risk class is decided as 'process'.
---@param sup table
---@param name string
---@param args? table
---@return any result
---@return string? err
function M.dispatch_tool(sup, name, args)
	assert(sup ~= nil, 'supervisor required')
	if type(name) ~= 'string' or name == '' then
		return nil, 'tool name must be a non-empty string'
	end
	if args ~= nil and type(args) ~= 'table' then
		return nil, 'tool args must be a table when given'
	end
	args = args or {}
	local policy = require('ai.harness.policy')
	local registry = require('ai.harness.registry')
	local def = registry.get_tool(sup.registry, name)
	if def == nil then
		return nil, 'unknown tool: ' .. name
	end
	local valid, validation_err = validate_tool_args(name, def, args)
	if not valid then
		return nil, validation_err
	end
	local risk = type(def.risk) == 'string' and def.risk or 'process'
	local paths = nil
	if type(args.path) == 'string' then
		paths = { args.path }
	end
	local decision = policy.decide(sup.policy, { paths = paths, risk = risk, tool = name })
	if decision.decision == 'deny' then
		return nil, 'tool request denied by policy: ' .. decision.reason
	end
	if decision.decision ~= 'allow' then
		return nil, 'tool request requires approval: ' .. decision.reason
	end
	local ok, result, run_err = pcall(def.run, args)
	if not ok then
		return nil, 'tool run failed: ' .. tostring(result)
	end
	return result, run_err
end

---Drain new sink events: adapter completion reports finish their runs.
---@param sup table
---@return integer finished
local function drain_completions(sup)
	local finished = 0
	local events = sup.sink:events()
	for _, event in ipairs(events) do
		if event.seq > sup.last_seq then
			if event.kind == 'model.completed' and type(event.payload) == 'table' then
				local ttft_run = sup.runs[event.run_id]
				if ttft_run ~= nil then
					record_ttft(ttft_run, event.payload.ttft_ms)
				end
				local outcome = event.payload.outcome
				if outcome == 'completed' or outcome == 'failed' or outcome == 'cancelled' then
					local ok, _ = M.finish(sup, event.run_id, outcome, event.payload.error)
					if ok then
						finished = finished + 1
					end
				end
			elseif event.kind == 'budget.exhausted' then
				local ok, _ = M.finish(sup, event.run_id, 'failed', 'budget exhausted')
				if ok then
					finished = finished + 1
				end
			end
		end
		if event.seq > sup.last_seq then
			sup.last_seq = event.seq
		end
	end
	return finished
end

---Drive time-based supervision: deadlines, retry promotion, approval
---expiry, wall-time budget accounting, and adapter completion reports.
---@param sup table
---@param now_ns integer
---@return integer acted
function M.tick(sup, now_ns)
	assert(sup ~= nil, 'supervisor required')
	assert(type(now_ns) == 'number', 'now_ns required')
	local acted = 0
	local overdue = {}
	for _, entry in ipairs(approval.pending(sup.approvals)) do
		if now_ns >= entry.deadline_ns then
			overdue[#overdue + 1] = entry
		end
	end
	local expired = approval.sweep_expired(sup.approvals, now_ns)
	acted = acted + expired
	for _, entry in ipairs(overdue) do
		if entry.state == 'expired' then
			-- Expiry means denied, never a silent drop: one outcome
			-- event, and a run still waiting on the approval is
			-- settled (waiting_approval has no 'failed' edge, so the
			-- denial lands as cancelled with the reason recorded).
			sup.sink:append(entry.run_id, 'security.denied', {
				approval_id = entry.id,
				reason = 'approval expired',
				tool = entry.tool,
			}, { source = 'supervisor' })
			local waiting = sup.runs[entry.run_id]
			if waiting ~= nil and waiting.state == 'waiting_approval' then
				local ok, _ = transition(sup, waiting, 'cancelled', { reason = 'approval expired: denied' })
				if ok then
					acted = acted + 1
				end
			end
		end
	end
	local elapsed_ms = math.floor((now_ns - sup.last_tick_ns) / 1000000)
	sup.last_tick_ns = now_ns
	for _, run in pairs(sup.runs) do
		if not types.is_terminal(run.state) then
			if elapsed_ms > 0 then
				M.consume(sup, run.id, 'time_ms', elapsed_ms)
			end
			if run.deadline_ns ~= nil and now_ns >= run.deadline_ns then
				local ok, _ = M.finish(sup, run.id, 'timed_out', 'deadline exceeded')
				if ok then
					acted = acted + 1
				end
			elseif run.state == 'retry_wait' and run.retry_at_ns ~= nil and now_ns >= run.retry_at_ns then
				local ok, _ = transition(sup, run, 'queued')
				if ok then
					local launched, _ = launch(sup, run, run.adapter)
					if launched then
						acted = acted + 1
					end
				end
			end
		end
	end
	acted = acted + drain_completions(sup)
	return acted
end

---Event-driven supervision: run the tick body once under a reentrancy
---guard. A wake that lands during a pass sets the pending flag and earns
---exactly one trailing pass, so append storms coalesce instead of
---recursing. Sink appends and one-shot timers call this; tick() stays
---the deterministic test driver.
---@param sup table
---@param now_ns integer
---@param reason? string
---@return integer acted
function M.wake(sup, now_ns, reason)
	assert(sup ~= nil, 'supervisor required')
	assert(type(now_ns) == 'number', 'now_ns required')
	if sup._waking then
		sup._wake_pending = true
		return 0
	end
	sup._waking = true
	sup._last_wake_reason = reason
	sup.wake_count = sup.wake_count + 1
	local acted = M.tick(sup, now_ns)
	sup._waking = false
	if sup._wake_pending then
		sup._wake_pending = false
		sup.wake_count = sup.wake_count + 1
		acted = acted + M.tick(sup, now_ns)
	end
	return acted
end

return M
