-- /qompassai/Diver/lua/ai/a2a/tasks.lua
-- Qompass AI A2A Task Supervisor (Tiger Style)
---@module 'ai.a2a.tasks'
-- Owns the local lifecycle of every agent task Neovim dispatches: a
-- bounded number run concurrently, overflow waits in a FIFO queue,
-- every task carries a timeout and a generation token so stale
-- callbacks from canceled tasks are ignored, and a subscriber list
-- lets the monitor UI stay live. This is the piece that makes many
-- async agents manageable instead of a pile of orphaned curl calls.

local uv = vim.uv

local agent_card = require('ai.a2a.agent_card')
local client = require('ai.a2a.client')

local M = {}

local DEFAULT_TIMEOUT_MS = 600000
local MAX_ARTIFACTS_PER_TASK = 64
local MAX_CONCURRENT_TASKS = 8
local MAX_EVENTS_PER_TASK = 512
local MAX_QUEUE_LEN = 64
local MAX_RETAINED_TASKS = 128

---@class A2aTask
---@field id integer Local task id.
---@field agent string Directory name or card name.
---@field card A2aAgentCard
---@field state string One of the A2A task states.
---@field remote_id? string Remote task id, once known.
---@field message string The prompt text sent.
---@field events table[] Bounded ring of raw stream events.
---@field artifacts table[] Bounded list of produced artifacts.
---@field error? string Failure or cancel reason.
---@field created_ms integer uv.now() at submit.
---@field generation integer Bumped on cancel; stale callbacks bail.
---@field started boolean True once dispatched (not merely queued).
---@field dialect? string Wire dialect in use ('0.3' or '1.0'), set at dispatch.
---@field torn boolean True once teardown ran.
---@field handle any? Stream proc handle, while streaming.
---@field timer any? Timeout timer, while running.
---@field on_event? fun(task: A2aTask, event: table)
---@field on_done? fun(task: A2aTask)
---@field timeout_ms integer

local TERMINAL = { canceled = true, completed = true, failed = true, rejected = true }

local TRANSITIONS = {
    ['auth-required'] = {
        canceled = true,
        completed = true,
        failed = true,
        ['input-required'] = true,
        rejected = true,
        working = true,
    },
    ['input-required'] = {
        ['auth-required'] = true,
        canceled = true,
        completed = true,
        failed = true,
        rejected = true,
        working = true,
    },
    submitted = {
        ['auth-required'] = true,
        canceled = true,
        completed = true,
        failed = true,
        ['input-required'] = true,
        rejected = true,
        working = true,
    },
    working = {
        ['auth-required'] = true,
        canceled = true,
        completed = true,
        failed = true,
        ['input-required'] = true,
        rejected = true,
        working = true,
    },
}

-- A2A v1.0 task states (TASK_STATE_* in the specification's data
-- model) mapped onto the local state vocabulary the supervisor,
-- fan-out, and the monitor UI already use. A wire state with no
-- entry here (TASK_STATE_UNSPECIFIED, or anything unknown) maps to
-- nil and is ignored, exactly like an unknown v0.3 state — never
-- guessed into a local state.
local STATE_FROM_V1 = {
    TASK_STATE_AUTH_REQUIRED = 'auth-required',
    TASK_STATE_CANCELED = 'canceled',
    TASK_STATE_COMPLETED = 'completed',
    TASK_STATE_FAILED = 'failed',
    TASK_STATE_INPUT_REQUIRED = 'input-required',
    TASK_STATE_REJECTED = 'rejected',
    TASK_STATE_SUBMITTED = 'submitted',
    TASK_STATE_WORKING = 'working',
}

---@type table<integer, A2aTask>
local tasks = {}
local queue = {}
local subscribers = {}
local running = 0
local next_id = 1

---@param event table
local function notify(event)
    for _, fn in ipairs(subscribers) do
        pcall(fn, event)
    end
end

---@param task A2aTask
---@param new_state string
local function set_state(task, new_state)
    if task.state == new_state then
        return
    end
    local allowed = TRANSITIONS[task.state]
    if allowed and allowed[new_state] then
        task.state = new_state
        notify({ type = 'state', id = task.id, state = new_state })
    end
    -- Unknown or illegal transitions are ignored: remote agents vary,
    -- and a stray state must never corrupt the supervisor.
end

---@param agent string|table Directory name or inline card.
---@return A2aAgentCard?, string?
local function resolve_agent(agent)
    if type(agent) == 'string' then
        local card = agent_card.get(agent)
        if not card then
            return nil, 'unknown A2A agent: ' .. agent
        end
        return card
    end
    local ok, err = agent_card.validate(agent)
    if not ok then
        return nil, err
    end
    return agent
end

---@param task A2aTask
local function teardown(task)
    if task.torn then
        return
    end
    task.torn = true
    if task.handle then
        pcall(task.handle.kill, task.handle, 15)
        task.handle = nil
    end
    if task.timer then
        task.timer:stop()
        task.timer:close()
        task.timer = nil
    end
    if task.started and running > 0 then
        running = running - 1
    end
end

-- Forward declarations: pump and finish_task call start_task and
-- evict_finished, which are defined further down. The locals must be
-- declared before any function that references them.
local start_task, evict_finished

local function pump()
    while running < MAX_CONCURRENT_TASKS and #queue > 0 do
        local entry = table.remove(queue, 1)
        start_task(entry.task, entry.card)
    end
end

---@param task A2aTask
---@param state string Terminal state to record.
---@param err? string
local function finish_task(task, state, err)
    -- Guard on teardown, not on state: a stream event may already
    -- have moved the task to a terminal state before this runs, and
    -- the teardown, queue pump, and callbacks must still run exactly
    -- once.
    if task.torn then
        return
    end
    set_state(task, state)
    task.error = err
    teardown(task)
    pump()
    evict_finished()
    notify({ type = 'settled', id = task.id, state = task.state })
    local on_done = task.on_done
    task.on_done = nil
    if on_done then
        vim.schedule(function()
            on_done(task)
        end)
    end
end

---@class A2aEventFacts
---@field state? string Local state name, when the event carries one.
---@field artifacts table[] Artifacts carried by the event (may be empty).
---@field remote_id? string Remote task id, when the event carries one.

-- Stream events arrive in the dialect the agent speaks; these two
-- extractors are the only places that know either wire shape. Both
-- reduce an event to the facts the supervisor acts on, so the rest
-- of this module never branches on dialect.
---@param event table Raw stream event in the v0.3 shape.
---@return A2aEventFacts
local function facts_from_v03(event)
    local facts = { artifacts = {} }
    local node = event.status or (event.result and event.result.status)
    if type(node) == 'table' and type(node.state) == 'string' then
        facts.state = node.state
    end
    local artifact = event.artifact or (event.result and event.result.artifact)
    if type(artifact) == 'table' then
        facts.artifacts[1] = artifact
    end
    local remote = event.taskId
    local result_node = event.result
    if remote == nil and type(result_node) == 'table' then
        remote = result_node.taskId or result_node.id
    end
    if type(remote) == 'string' then
        facts.remote_id = remote
    end
    return facts
end

---@param task_node table A v1.0 Task object.
---@param facts A2aEventFacts Facts table to fill in.
local function facts_from_v1_task(task_node, facts)
    if type(task_node.id) == 'string' then
        facts.remote_id = task_node.id
    end
    local status = task_node.status
    if type(status) == 'table' and type(status.state) == 'string' then
        facts.state = STATE_FROM_V1[status.state]
    end
    if type(task_node.artifacts) == 'table' then
        for _, artifact in ipairs(task_node.artifacts) do
            if type(artifact) == 'table' then
                facts.artifacts[#facts.artifacts + 1] = artifact
            end
        end
    end
end

-- A v1.0 stream event is the JSON-RPC envelope whose result is a
-- StreamResponse: exactly one of task, message, statusUpdate,
-- artifactUpdate. There is no `final` flag — whether the task is
-- done is read from the (mapped) state, and only from it.
---@param event table Raw stream event (v1.0 JSON-RPC envelope).
---@return A2aEventFacts
local function facts_from_v1(event)
    local facts = { artifacts = {} }
    local node = event.result
    if type(node) ~= 'table' then
        node = event
    end
    if type(node.task) == 'table' then
        facts_from_v1_task(node.task, facts)
    elseif type(node.statusUpdate) == 'table' then
        local update = node.statusUpdate
        if type(update.taskId) == 'string' then
            facts.remote_id = update.taskId
        end
        local status = update.status
        if type(status) == 'table' and type(status.state) == 'string' then
            facts.state = STATE_FROM_V1[status.state]
        end
    elseif type(node.artifactUpdate) == 'table' then
        local update = node.artifactUpdate
        if type(update.taskId) == 'string' then
            facts.remote_id = update.taskId
        end
        if type(update.artifact) == 'table' then
            facts.artifacts[1] = update.artifact
        end
    elseif type(node.message) == 'table' then
        if type(node.message.taskId) == 'string' then
            facts.remote_id = node.message.taskId
        end
    end
    return facts
end

-- Forward declarations are above; no duplicates here.
---@param task A2aTask
---@param event table
local function on_stream_event(task, event)
    if #task.events >= MAX_EVENTS_PER_TASK then
        table.remove(task.events, 1)
    end
    task.events[#task.events + 1] = event

    local facts
    if task.dialect == '1.0' then
        facts = facts_from_v1(event)
    else
        facts = facts_from_v03(event)
    end
    if facts.state then
        set_state(task, facts.state)
    end
    for _, artifact in ipairs(facts.artifacts) do
        if #task.artifacts >= MAX_ARTIFACTS_PER_TASK then
            table.remove(task.artifacts, 1)
        end
        task.artifacts[#task.artifacts + 1] = artifact
    end
    if facts.remote_id and not task.remote_id then
        task.remote_id = facts.remote_id
    end

    if task.on_event then
        task.on_event(task, event)
    end
    if TERMINAL[task.state] then
        finish_task(task, task.state, nil)
    end
end

---@param task A2aTask
---@param card A2aAgentCard
---@param alive fun(): boolean Generation-checked liveness probe.
local function dispatch_request(task, card, alive)
    task.dialect = client.dialect(card)
    local streaming = card.capabilities and card.capabilities.streaming
    if streaming == true then
        local handle = client.message_stream(card, task.message, function(event)
            if alive() then
                on_stream_event(task, event)
            end
        end, function(ok, err)
            if alive() then
                if ok then
                    -- Fail closed: a clean stream close is not a
                    -- terminal state. Settling 'completed' here let
                    -- a tolerant peer's silence — unknown states
                    -- ignored, no state ever read — masquerade as
                    -- success; the task is failed with the reason
                    -- stated, never completed.
                    finish_task(task, 'failed', 'stream closed without a terminal state')
                else
                    finish_task(task, 'failed', err)
                end
            end
        end)
        if handle then
            task.handle = handle
        else
            finish_task(task, 'failed', 'stream failed to start')
        end
    else
        client.message_send(card, task.message, {}, function(ok, result, err)
            if not alive() then
                return
            end
            if not ok then
                finish_task(task, 'failed', err)
                return
            end
            -- A v1.0 send result wraps its payload: exactly one of
            -- `task` (work was created) or `message` (a direct
            -- reply — the dispatch itself is the completed unit of
            -- work, settled like a v0.3 message result). A v1.0
            -- result with neither is malformed: fail closed rather
            -- than settle a success nothing supports.
            ---@type table?
            local node = result
            if task.dialect == '1.0' then
                node = nil
                if type(result) == 'table' then
                    if type(result.task) == 'table' then
                        node = result.task
                    elseif type(result.message) == 'table' then
                        node = {}
                    end
                end
                if node == nil then
                    finish_task(task, 'failed', 'malformed v1.0 send result: no task or message')
                    return
                end
            end
            if type(node) == 'table' then
                local rid = node.taskId or node.id
                if type(rid) == 'string' then
                    task.remote_id = rid
                end
                local status = node.status
                local state_ok = type(status) == 'table' and type(status.state) == 'string'
                if state_ok then
                    local state = status.state
                    if task.dialect == '1.0' then
                        state = STATE_FROM_V1[state]
                    end
                    if state then
                        set_state(task, state)
                    end
                end
                if type(node.artifacts) == 'table' then
                    for _, artifact in ipairs(node.artifacts) do
                        if #task.artifacts < MAX_ARTIFACTS_PER_TASK then
                            task.artifacts[#task.artifacts + 1] = artifact
                        end
                    end
                end
            end
            finish_task(task, 'completed', nil)
        end)
    end
end

start_task = function(task, card)
    task.started = true
    running = running + 1
    set_state(task, 'working')
    local gen = task.generation

    local function alive()
        local current = tasks[task.id]
        return current ~= nil and current.generation == gen and not TERMINAL[current.state]
    end

    local timer = uv.new_timer()
    if not timer then
        finish_task(task, 'failed', 'uv timer unavailable')
        return
    end
    task.timer = timer
    timer:start(task.timeout_ms, 0, function()
        vim.schedule(function()
            if alive() then
                M.cancel(task.id, 'timeout')
            end
        end)
    end)

    dispatch_request(task, card, alive)
    notify({ type = 'started', id = task.id })
end

evict_finished = function()
    local finished_ids = {}
    for id, task in pairs(tasks) do
        if TERMINAL[task.state] then
            finished_ids[#finished_ids + 1] = id
        end
    end
    if #finished_ids > MAX_RETAINED_TASKS then
        table.sort(finished_ids)
        for i = 1, #finished_ids - MAX_RETAINED_TASKS do
            tasks[finished_ids[i]] = nil
        end
    end
end

---@param id integer
---@param reason? string
---@return boolean True when a live task was canceled.
function M.cancel(id, reason)
    local task = tasks[id]
    if not task or TERMINAL[task.state] then
        return false
    end
    task.generation = task.generation + 1
    for i, entry in ipairs(queue) do
        if entry.task.id == id then
            table.remove(queue, i)
            break
        end
    end
    -- Best-effort remote cancel; the local state moves on regardless.
    if task.remote_id then
        client.task_cancel(task.card, task.remote_id, function() end)
    end
    finish_task(task, 'canceled', reason or 'canceled')
    return true
end

function M.cancel_all()
    local ids = {}
    for id, task in pairs(tasks) do
        if not TERMINAL[task.state] then
            ids[#ids + 1] = id
        end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        M.cancel(id, 'canceled')
    end
end

---@param id integer
---@return A2aTask?
function M.get(id)
    return tasks[id]
end

---@return A2aTask[] All known tasks, oldest first.
function M.list()
    local out = {}
    for _, task in pairs(tasks) do
        out[#out + 1] = task
    end
    table.sort(out, function(a, b)
        return a.id < b.id
    end)
    return out
end

---@param opts table Submit options: agent, message, on_event?,
---  on_done?, timeout_ms?
---@return integer? Local task id, or nil plus an error.
---@return string?
function M.submit(opts)
    assert(type(opts) == 'table', 'opts must be a table')
    assert(type(opts.message) == 'string' and opts.message ~= '', 'message must be nonempty')
    local card, err = resolve_agent(opts.agent)
    if not card then
        return nil, err
    end
    if running >= MAX_CONCURRENT_TASKS and #queue >= MAX_QUEUE_LEN then
        return nil, 'A2A task queue is full'
    end
    local id = next_id
    next_id = next_id + 1
    ---@type A2aTask
    local task = {
        id = id,
        agent = card.name,
        card = card,
        state = 'submitted',
        message = opts.message,
        events = {},
        artifacts = {},
        created_ms = uv.now(),
        generation = 1,
        started = false,
        torn = false,
        timeout_ms = opts.timeout_ms or DEFAULT_TIMEOUT_MS,
        on_event = opts.on_event,
        on_done = opts.on_done,
    }
    tasks[id] = task
    if running < MAX_CONCURRENT_TASKS then
        start_task(task, card)
    else
        queue[#queue + 1] = { task = task, card = card }
    end
    notify({ type = 'submitted', id = id })
    return id
end

---@param fn fun(event: table)
function M.subscribe(fn)
    assert(type(fn) == 'function', 'subscriber must be a function')
    subscribers[#subscribers + 1] = fn
end

---@param fn fun(event: table)
function M.unsubscribe(fn)
    for i, sub in ipairs(subscribers) do
        if sub == fn then
            table.remove(subscribers, i)
            return
        end
    end
end

return M
