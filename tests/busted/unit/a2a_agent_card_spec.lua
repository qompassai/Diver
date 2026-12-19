-- tests/busted/unit/a2a_agent_card_spec.lua
-- Spec for ai.a2a.agent_card: validation, registration, fetching —
-- and the interface selection stamped onto the card.
-- Run from repo root: busted --run=unit tests/busted/unit/a2a_agent_card_spec.lua

local stub = require('helpers.a2a_stub')
stub.install()

local agent_card = require('ai.a2a.agent_card')
local cjson = require('cjson')

local function card_v1(name, extra_iface)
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
    return { name = name, supportedInterfaces = { iface }, version = '1.0.0' }
end

describe('ai.a2a.agent_card', function()
    before_each(function()
        stub.install()
        stub.reset()
    end)

    after_each(function()
        stub.restore()
    end)

    describe('validation', function()
        it('validates and registers a 1.0 card, stamping dialect and tenant', function()
            local card = card_v1('spec-modern', { tenant = 'acme' })
            local ok, err = agent_card.register('spec-modern', card)
            assert(ok == true, 'expected register to succeed: ' .. tostring(err))
            local stored = agent_card.get('spec-modern')
            assert(stored ~= nil, 'expected the card in the directory')
            assert(stored.dialect == '1.0', 'expected dialect 1.0 stamped')
            assert(stored.tenant == 'acme', 'expected tenant stamped')
        end)

        it('registers a 0.3 card and stamps the 0.3 dialect', function()
            local card = { name = 'spec-legacy', url = 'https://agent.example.com/rpc', version = '0.3.0' }
            local ok, err = agent_card.register('spec-legacy', card)
            assert(ok == true, 'expected register to succeed: ' .. tostring(err))
            local stored = agent_card.get('spec-legacy')
            assert(stored ~= nil and stored.dialect == '0.3', 'expected dialect 0.3 stamped')
            assert(stored.tenant == nil, 'expected no tenant on a 0.3 card')
        end)

        it('fetches a card and stamps the selection', function()
            local served = card_v1('spec-fetched', { tenant = 'globex' })
            stub.route(function()
                return { stdout = cjson.encode(served) }
            end)
            local seen = {}
            agent_card.fetch('https://agent.example.com', function(ok, card, err)
                seen.ok, seen.card, seen.err = ok, card, err
            end)
            assert(seen.ok == true, 'expected fetch to succeed: ' .. tostring(seen.err))
            assert(seen.card.dialect == '1.0', 'expected dialect 1.0 stamped on fetch')
            assert(seen.card.tenant == 'globex', 'expected tenant stamped on fetch')
        end)
    end)

    describe('adversarial', function()
        it('rejects a card whose only interface has an unknown version', function()
            local ok, err = agent_card.register('spec-future', card_v1('spec-future', { protocolVersion = '2.0' }))
            assert(ok == false, 'expected register to refuse a 2.0-only card')
            assert(type(err) == 'string', 'expected a reason')
            assert(agent_card.get('spec-future') == nil, 'expected nothing in the directory')
        end)

        it('rejects a card whose interface omits protocolVersion', function()
            local card = {
                name = 'spec-versionless',
                supportedInterfaces = {
                    { protocolBinding = 'JSONRPC', url = 'https://agent.example.com/rpc' },
                },
                version = '1.0.0',
            }
            local ok = agent_card.register('spec-versionless', card)
            assert(ok == false, 'expected register to refuse a versionless interface')
        end)

        it('reports a fetched card that fails validation', function()
            stub.route(function()
                return { stdout = '{"supportedInterfaces":[],"version":"1.0.0"}' }
            end)
            local seen = {}
            agent_card.fetch('https://agent.example.com', function(ok, card, err)
                seen.ok, seen.card, seen.err = ok, card, err
            end)
            assert(seen.ok == false, 'expected fetch to report the invalid card')
            assert(seen.card == nil, 'expected no card for an invalid fetch')
            assert(type(seen.err) == 'string', 'expected a reason')
        end)
    end)
end)
