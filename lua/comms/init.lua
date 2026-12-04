#!/usr/bin/env lua
-- /qompassai/Diver/lua/comms/init.lua
-- Qompass AI Diver Email Utils
---@module 'comms'
local M = {} ---@version JIT
M.clients = require('comms.clients')
M.mail = require('comms.mail')
M.mime = require('comms.mime')

---Initialize the email suite. Safe to call more than once.
---@param opts? table mail.setup options; opts.clients feeds clients.setup
function M.setup(opts)
	M.mail.setup(opts)
	M.clients.setup(opts ~= nil and opts.clients or nil)
end

return M
