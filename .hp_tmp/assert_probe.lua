-- Scratch: does LuaLS resolve the luassert meta library in this config?
local la = require('luassert')
la.is_bogus_via_require(true) -- undefined-field here => require('luassert') resolved
---@type luassert
local typed = nil
typed.is_true(true) -- no diagnostic expected if the luassert class is known
typed.is_bogus_via_class(true) -- undefined-field here => class luassert is known
assert.is_true(true) -- undefined-field here => global assert is not bound to luassert
