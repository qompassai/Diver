-- tests/busted/unit/a2a_client_spec.lua
-- Spec for ai.a2a.client: dialect selection, wire shapes, headers.
-- Run from repo root: busted --run=unit tests/busted/unit/a2a_client_spec.lua

local stub = require('helpers.a2a_stub')
stub.install()

local cjson = require('cjson')
local client = require('ai.a2a.client')

local CARD_V03 = {
    name = 'legacy',
    url = 'https://agent.example.com/rpc',
    version = '0.3.0',
}

local function card_v1(extra_iface)
    local iface = {
        protocolBinding = 'JSONRPC',
        protocolVersion = '1.0',
        url = 'https://agent.example.com/rpc',
    }
    if extra_iface then
        for key, value in pairs(extra_iface) do
            iface[key] = value
        end
    end
    return { name = 'modern', supportedInterfaces = { iface }, version = '1.0.0' }
end

---@param call A2aStubCall
---@param needle string
---@return boolean
local function argv_has(call, needle)
    for _, arg in ipairs(call.argv) do
        if arg == needle then
            return true
        end
    end
    return false
end

---@return table body JSON-RPC body of the most recent call.
local function last_body()
    local calls = stub.calls()
    return cjson.decode(calls[#calls].stdin)
end

describe('ai.a2a.client', function()
    before_each(function()
        stub.install()
        stub.reset()
    end)

    after_each(function()
        stub.restore()
    end)

    describe('validation', function()
        it('selects the 0.3 dialect for a top-level url card', function()
            local info = client.endpoint_info(CARD_V03)
            assert(info ~= nil and info.version == '0.3', 'expected dialect 0.3')
            assert(info.url == 'https://agent.example.com/rpc', 'expected the card url')
            assert(client.dialect(CARD_V03) == '0.3', 'expected dialect() 0.3')
        end)

        it('selects the 1.0 dialect from protocolVersion', function()
            local info = client.endpoint_info(card_v1())
            assert(info ~= nil and info.version == '1.0', 'expected dialect 1.0')
            assert(client.dialect(card_v1()) == '1.0', 'expected dialect() 1.0')
        end)

        it('prefers the first supported interface in card order', function()
            local dual = {
                name = 'dual',
                supportedInterfaces = {
                    { protocolBinding = 'GRPC', protocolVersion = '1.0', url = 'https://a.example.com' },
                    { protocolBinding = 'JSONRPC', protocolVersion = '0.3', url = 'https://b.example.com' },
                    { protocolBinding = 'JSONRPC', protocolVersion = '1.0', url = 'https://c.example.com' },
                },
                version = '1.0.0',
            }
            local info = client.endpoint_info(dual)
            assert(info ~= nil and info.version == '0.3', 'expected the first supported interface to win')
            assert(info.url == 'https://b.example.com', 'expected the first supported interface url')
        end)

        it('carries the declared tenant through selection', function()
            local info = client.endpoint_info(card_v1({ tenant = 'acme' }))
            assert(info ~= nil and info.tenant == 'acme', 'expected tenant acme')
        end)

        it('card_endpoint still returns the bare URL for both card shapes', function()
            assert(client.card_endpoint(CARD_V03) == 'https://agent.example.com/rpc')
            assert(client.card_endpoint(card_v1()) == 'https://agent.example.com/rpc')
        end)

        it('sends a 1.0 message in the PascalCase shape', function()
            stub.route(function()
                return { stdout = '{"jsonrpc":"2.0","id":1,"result":{"task":{}}}' }
            end)
            local seen = {}
            client.message_send(card_v1({ tenant = 'acme' }), 'hello', {}, function(ok, result, err)
                seen.ok, seen.result, seen.err = ok, result, err
            end)
            assert(seen.ok == true, 'expected send to succeed: ' .. tostring(seen.err))
            local call = stub.calls()[1]
            assert(argv_has(call, 'A2A-Version: 1.0'), 'expected the 1.0 version header')
            local body = last_body()
            assert(body.method == 'SendMessage', 'expected SendMessage, got ' .. tostring(body.method))
            assert(body.params.message.role == 'ROLE_USER', 'expected ROLE_USER')
            assert(body.params.message.kind == nil, 'expected no kind tag on the message')
            assert(body.params.message.parts[1].text == 'hello', 'expected the text part')
            assert(body.params.message.parts[1].kind == nil, 'expected no kind tag on the part')
            assert(body.params.tenant == 'acme', 'expected the tenant echoed into params')
        end)

        it('sends a 0.3 message in the legacy shape', function()
            stub.route(function()
                return { stdout = '{"jsonrpc":"2.0","id":1,"result":{}}' }
            end)
            local seen = {}
            client.message_send(CARD_V03, 'hello', {}, function(ok, result, err)
                seen.ok, seen.result, seen.err = ok, result, err
            end)
            assert(seen.ok == true, 'expected send to succeed: ' .. tostring(seen.err))
            local call = stub.calls()[1]
            assert(argv_has(call, 'A2A-Version: 0.3'), 'expected the 0.3 version header')
            local body = last_body()
            assert(body.method == 'message/send', 'expected message/send')
            assert(body.params.message.kind == 'message', 'expected the kind tag')
            assert(body.params.message.role == 'user', 'expected the lowercase role')
            assert(body.params.message.parts[1].kind == 'text', 'expected the part kind tag')
            assert(body.params.tenant == nil, 'expected no tenant for a 0.3 card')
        end)

        it('gets and cancels a 1.0 task with PascalCase methods', function()
            stub.route(function()
                return { stdout = '{"jsonrpc":"2.0","id":1,"result":{}}' }
            end)
            client.task_get(card_v1(), 'task-7', function() end)
            local body = last_body()
            assert(body.method == 'GetTask', 'expected GetTask')
            assert(body.params.id == 'task-7', 'expected the task id param')
            client.task_cancel(card_v1(), 'task-7', function() end)
            body = last_body()
            assert(body.method == 'CancelTask', 'expected CancelTask')
            assert(body.params.id == 'task-7', 'expected the task id param')
        end)

        it('gets a 0.3 task with the legacy method', function()
            stub.route(function()
                return { stdout = '{"jsonrpc":"2.0","id":1,"result":{}}' }
            end)
            client.task_get(CARD_V03, 'task-7', function() end)
            local body = last_body()
            assert(body.method == 'tasks/get', 'expected tasks/get')
            assert(body.params.id == 'task-7', 'expected the task id param')
        end)
    end)

    describe('adversarial', function()
        it('fails closed when the only interface speaks an unknown version', function()
            local card = card_v1({ protocolVersion = '2.0' })
            local info, err = client.endpoint_info(card)
            assert(info == nil, 'expected no endpoint for version 2.0')
            assert(type(err) == 'string', 'expected a reason')
            assert(client.dialect(card) == nil, 'expected no dialect for version 2.0')
        end)

        it('fails closed when protocolVersion is absent', function()
            local card = {
                name = 'versionless',
                supportedInterfaces = {
                    { protocolBinding = 'JSONRPC', url = 'https://agent.example.com/rpc' },
                },
                version = '1.0.0',
            }
            local info = client.endpoint_info(card)
            assert(info == nil, 'expected no endpoint without a protocol version')
        end)

        it('fails closed when protocolVersion is not a string', function()
            local card = card_v1({ protocolVersion = 1.0 })
            local info = client.endpoint_info(card)
            assert(info == nil, 'expected no endpoint for a numeric protocol version')
        end)

        it('applies the URL policy to interface URLs', function()
            local card = card_v1({ url = 'http://agent.example.com/rpc' })
            local info, err = client.endpoint_info(card)
            assert(info == nil, 'expected plain http off loopback to be rejected')
            assert(type(err) == 'string', 'expected a reason')
        end)

        it('omits the tenant param when the interface declares none', function()
            stub.route(function()
                return { stdout = '{"jsonrpc":"2.0","id":1,"result":{"task":{}}}' }
            end)
            client.message_send(card_v1(), 'hello', {}, function() end)
            local body = last_body()
            assert(body.method == 'SendMessage', 'expected SendMessage')
            assert(body.params.tenant == nil, 'expected no tenant param to be invented')
        end)

        it('refuses a stream to an endpoint-less card without spawning', function()
            local card = card_v1({ protocolVersion = '2.0' })
            local done = {}
            local handle = client.message_stream(card, 'hello', function() end, function(ok, err)
                done.ok, done.err = ok, err
            end)
            assert(handle == nil, 'expected no stream handle')
            assert(done.ok == false, 'expected on_done to report failure')
            assert(#stub.calls() == 0, 'expected no HTTP call to be spawned')
        end)
    end)
end)
