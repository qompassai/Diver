-- tests/busted/unit/a2a_tasks_spec.lua
-- Spec for ai.a2a.tasks: dialect-aware result/stream handling in
-- the supervisor, incl. the fail-closed stream-close rule.
-- Run from repo root: busted --run=unit tests/busted/unit/a2a_tasks_spec.lua

local stub = require('helpers.a2a_stub')
stub.install()

local cjson = require('cjson')
local tasks = require('ai.a2a.tasks')

---@param streaming boolean
---@return table
local function card_v1(streaming)
    return {
        capabilities = { streaming = streaming },
        name = 'spec-v1-agent',
        supportedInterfaces = {
            { protocolBinding = 'JSONRPC', protocolVersion = '1.0', url = 'http://127.0.0.1:9101/rpc' },
        },
        version = '1.0.0',
    }
end

---@param streaming boolean
---@return table
local function card_v03(streaming)
    return {
        capabilities = { streaming = streaming },
        name = 'spec-v03-agent',
        url = 'http://127.0.0.1:9102/rpc',
        version = '0.3.0',
    }
end

---@param result table
---@return string json JSON-RPC success envelope.
local function envelope(result)
    return cjson.encode({ id = 1, jsonrpc = '2.0', result = result })
end

---@param result table
---@return string chunk One SSE event carrying the envelope.
local function sse(result)
    return 'data: ' .. envelope(result) .. '\n\n'
end

---@param card table
---@return integer id, table settled on_done capture.
local function submit(card)
    local settled = {}
    local id = tasks.submit({
        agent = card,
        message = 'do the thing',
        on_done = function(task)
            settled.task = task
        end,
    })
    assert(id ~= nil, 'expected submit to return a task id')
    return id, settled
end

describe('ai.a2a.tasks', function()
    before_each(function()
        stub.install()
        stub.reset()
    end)

    after_each(function()
        tasks.cancel_all()
        stub.restore()
    end)

    describe('validation', function()
        it('settles a 1.0 unary task from the wrapped task result', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendMessage' then
                    return {
                        stdout = envelope({ task = { id = 'r-1', status = { state = 'TASK_STATE_COMPLETED' } } }),
                    }
                end
            end)
            local id, settled = submit(card_v1(false))
            local task = tasks.get(id)
            assert(task.state == 'completed', 'expected completed, got ' .. task.state)
            assert(task.remote_id == 'r-1', 'expected the remote id from the wrapper')
            assert(settled.task ~= nil, 'expected on_done to fire')
        end)

        it('settles a 1.0 unary direct message reply as completed', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendMessage' then
                    return {
                        stdout = envelope({
                            message = { messageId = 'm-1', parts = { { text = 'hi' } }, role = 'ROLE_AGENT' },
                        }),
                    }
                end
            end)
            local id = submit(card_v1(false))
            local task = tasks.get(id)
            assert(task.state == 'completed', 'expected completed, got ' .. task.state)
            assert(task.remote_id == nil, 'expected no remote task for a direct reply')
        end)

        it('adopts a 1.0 unary failure state', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendMessage' then
                    return {
                        stdout = envelope({ task = { id = 'r-2', status = { state = 'TASK_STATE_FAILED' } } }),
                    }
                end
            end)
            local id = submit(card_v1(false))
            local task = tasks.get(id)
            assert(task.state == 'failed', 'expected failed, got ' .. task.state)
        end)

        it('streams a 1.0 task through wrapper events to completion', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendStreamingMessage' then
                    return {
                        chunks = {
                            sse({ task = { artifacts = {}, id = 'r-1', status = { state = 'TASK_STATE_WORKING' } } }),
                            sse({
                                artifactUpdate = {
                                    artifact = { artifactId = 'a-1', parts = { { text = 'out' } } },
                                    taskId = 'r-1',
                                },
                            }),
                            sse({ statusUpdate = { status = { state = 'TASK_STATE_COMPLETED' }, taskId = 'r-1' } }),
                        },
                    }
                end
            end)
            local id, settled = submit(card_v1(true))
            local task = tasks.get(id)
            assert(task.state == 'completed', 'expected completed, got ' .. task.state)
            assert(task.remote_id == 'r-1', 'expected the remote id')
            assert(#task.artifacts == 1, 'expected the streamed artifact')
            assert(settled.task ~= nil, 'expected on_done to fire')
        end)

        it('pauses on 1.0 input-required without settling', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendStreamingMessage' then
                    return {
                        chunks = {
                            sse({
                                statusUpdate = { status = { state = 'TASK_STATE_INPUT_REQUIRED' }, taskId = 'r-1' },
                            }),
                        },
                        hold = true,
                    }
                end
            end)
            local id, settled = submit(card_v1(true))
            local task = tasks.get(id)
            assert(task.state == 'input-required', 'expected input-required, got ' .. task.state)
            assert(settled.task == nil, 'expected no settle while input is required')
        end)

        it('keeps the 0.3 stream shape working', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'message/stream' then
                    return {
                        chunks = {
                            'data: ' .. cjson.encode({ status = { state = 'working' }, taskId = 'r-9' }) .. '\n\n',
                            sse({ status = { state = 'completed' } }),
                        },
                    }
                end
            end)
            local id = submit(card_v03(true))
            local task = tasks.get(id)
            assert(task.state == 'completed', 'expected completed, got ' .. task.state)
        end)

        it('keeps the 0.3 unary shape working', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'message/send' then
                    return { stdout = envelope({ id = 'r-9', status = { state = 'working' } }) }
                end
            end)
            local id = submit(card_v03(false))
            local task = tasks.get(id)
            assert(task.state == 'completed', 'expected completed, got ' .. task.state)
            assert(task.remote_id == 'r-9', 'expected the remote id')
        end)
    end)

    describe('adversarial', function()
        it('never completes a 1.0 stream that closes after only progress', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendStreamingMessage' then
                    return {
                        chunks = {
                            sse({ task = { artifacts = {}, id = 'r-1', status = { state = 'TASK_STATE_WORKING' } } }),
                        },
                    }
                end
            end)
            local id = submit(card_v1(true))
            local task = tasks.get(id)
            assert(task.state == 'failed', 'expected failed, got ' .. task.state)
            assert(
                task.error ~= nil and task.error:find('terminal') ~= nil,
                'expected the reason to name the missing terminal state'
            )
        end)

        it('never completes a 0.3 stream that closes with no events', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'message/stream' then
                    return { chunks = {} }
                end
            end)
            local id = submit(card_v03(true))
            local task = tasks.get(id)
            assert(task.state == 'failed', 'expected failed, got ' .. task.state)
        end)

        it('fails a malformed 1.0 unary result', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendMessage' then
                    return { stdout = envelope({}) }
                end
            end)
            local id = submit(card_v1(false))
            local task = tasks.get(id)
            assert(task.state == 'failed', 'expected failed, got ' .. task.state)
            assert(task.error ~= nil and task.error:find('malformed') ~= nil, 'expected the reason to say malformed')
        end)

        it('settles a 1.0 rejected task as rejected', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendStreamingMessage' then
                    return {
                        chunks = {
                            sse({ statusUpdate = { status = { state = 'TASK_STATE_REJECTED' }, taskId = 'r-1' } }),
                        },
                    }
                end
            end)
            local id, settled = submit(card_v1(true))
            local task = tasks.get(id)
            assert(task.state == 'rejected', 'expected rejected, got ' .. task.state)
            assert(settled.task ~= nil, 'expected on_done to fire for a terminal state')
        end)

        it('pauses on 1.0 auth-required as its own state', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendStreamingMessage' then
                    return {
                        chunks = {
                            sse({ statusUpdate = { status = { state = 'TASK_STATE_AUTH_REQUIRED' }, taskId = 'r-1' } }),
                        },
                        hold = true,
                    }
                end
            end)
            local id, settled = submit(card_v1(true))
            local task = tasks.get(id)
            assert(task.state == 'auth-required', 'expected auth-required, got ' .. task.state)
            assert(settled.task == nil, 'expected no settle while auth is required')
        end)

        it('ignores an unknown 1.0 state and fails the close', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendStreamingMessage' then
                    return {
                        chunks = {
                            sse({ statusUpdate = { status = { state = 'TASK_STATE_FROBBERED' }, taskId = 'r-1' } }),
                        },
                    }
                end
            end)
            local id = submit(card_v1(true))
            local task = tasks.get(id)
            assert(task.state == 'failed', 'expected failed, got ' .. task.state)
        end)

        it('surfaces a JSON-RPC error as a failed task', function()
            stub.route(function(call)
                local body = cjson.decode(call.stdin)
                if body.method == 'SendMessage' then
                    return {
                        stdout = '{"error":{"code":-32009,"message":"Version not supported"},"id":1,"jsonrpc":"2.0"}',
                    }
                end
            end)
            local id = submit(card_v1(false))
            local task = tasks.get(id)
            assert(task.state == 'failed', 'expected failed, got ' .. task.state)
            assert(task.error ~= nil and task.error:find('32009') ~= nil, 'expected the A2A error code in the reason')
        end)
    end)
end)
