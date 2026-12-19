-- tests/busted/helpers/a2a_stub.lua
-- Scripted vim surface for the ai.a2a specs (Tiger Style).
-- The shared busted helper installs only a minimal G.vim; the A2A
-- modules need more of it (vim.json, vim.system, vim.uv timers).
-- This helper fills those in through _G — visibly, never by editing
-- the shared helper — and scripts every HTTP call: specs register a
-- handler that inspects the captured call and returns the response,
-- so no spec ever touches the network. install() runs before any
-- ai.a2a module is required; restore() puts the shared stub back.

local cjson = require('cjson')

-- The stub has to be installed through _G: a plain `vim = ...`
-- assignment in a spec is invisible to modules loaded afterwards.
-- One explicit touch here; everything below goes through the alias.
local G = _G

local M = {}

---@class A2aStubCall
---@field argv string[]
---@field stdin? string

---@type A2aStubCall[]
local calls = {}
local handler = nil
local now_ms = 0
local saved = nil

---@param argv string[]
---@param opts table
---@param on_exit fun(result: table)
---@return table handle
local function fake_system(argv, opts, on_exit)
    opts = opts or {}
    local call = { argv = argv, stdin = opts.stdin }
    calls[#calls + 1] = call
    local spec = { code = 0, stdout = '{}', stderr = '' }
    if handler then
        spec = handler(call) or spec
    end
    if type(opts.stdout) == 'function' then
        for _, chunk in ipairs(spec.chunks or {}) do
            opts.stdout(nil, chunk)
        end
        if spec.hold then
            -- Stream stays open: the exit callback fires only when
            -- the handle is killed, like a real long-lived stream.
            return {
                kill = function()
                    on_exit({ code = 143, signal = 15, stderr = '', stdout = '' })
                end,
            }
        end
        on_exit({ code = spec.code or 0, signal = 0, stderr = spec.stderr or '', stdout = '' })
    else
        on_exit({ code = spec.code or 0, signal = 0, stderr = spec.stderr or '', stdout = spec.stdout or '{}' })
    end
    return { kill = function() end }
end

---@return table timer
local function fake_timer()
    local timer = { callback = nil }
    function timer:start(_timeout_ms, _repeat_ms, callback)
        self.callback = callback
        return 0
    end
    function timer:stop()
        self.callback = nil
        return 0
    end
    function timer:close()
        self.callback = nil
        return 0
    end
    return timer
end

--- Extend the shared vim stub with the A2A surface. Call before requiring any
--- ai.a2a module; pair with restore() when the spec is done.
function M.install()
    assert(type(G.vim) == 'table', 'busted helper stub must be loaded first')
    if saved == nil then
        saved = {
            json = G.vim.json,
            new_timer = G.vim.uv.new_timer,
            now = G.vim.uv.now,
            system = G.vim.system,
        }
    end
    G.vim.json = { decode = cjson.decode, encode = cjson.encode }
    G.vim.system = fake_system
    G.vim.uv.new_timer = fake_timer
    G.vim.uv.now = function()
        now_ms = now_ms + 1
        return now_ms
    end
end

--- Remove the scripted handler and every captured call.
function M.reset()
    calls = {}
    handler = nil
end

--- Put the shared helper stub back the way install() found it.
function M.restore()
    if saved ~= nil then
        G.vim.json = saved.json
        G.vim.system = saved.system
        G.vim.uv.new_timer = saved.new_timer
        G.vim.uv.now = saved.now
        saved = nil
    end
    M.reset()
end

---@param fn fun(call: A2aStubCall): table? Response script for subsequent calls.
function M.route(fn)
    handler = fn
end

---@return A2aStubCall[]
function M.calls()
    return calls
end

return M
