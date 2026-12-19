-- /qompassai/Diver/lua/config/core/dap/async.lua
-- Qompass AI Diver Async
-- /qompassai/lua/config/core/dap/async.lua
---@module 'config.core.dap.async'
local M = {}

--- Run `fn`, guaranteeing it executes inside a coroutine.
---
--- If the caller is already in a coroutine, `fn` runs inline; otherwise it
--- is wrapped in a fresh coroutine so `coroutine.yield` works inside it.
--- Errors are reported via `dap.utils.notify` with a traceback instead of
--- propagating: async event handlers must never take down the dispatcher.
--- Behavior is unchanged from upstream nvim-dap; only the contract is now
--- written down.
---@param fn fun(): nil
function M.run(fn)
	local co, is_main = coroutine.running()
	if co and not is_main then
		fn()
	else
		coroutine.wrap(function()
			xpcall(fn, function(err)
				local msg = debug.traceback(err, 2)
				require('config.core.dap.utils').notify(msg, vim.log.levels.ERROR)
			end)
		end)()
	end
end

return M
