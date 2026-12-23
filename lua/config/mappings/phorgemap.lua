-- /qompassai/Diver/lua/config/mappings/phorgemap.lua
-- Qompass AI Diver Config Mappings Phorgemap
-- Phorge owns leader n n (new project), leader n d (the Phlow
-- front-end dashboard), and leader n P (pick a wannier template
-- and hand it to Phlow); <leader>np stays navmap's "Find project" —
-- creation and the runtime front-end sit beside finding in the
-- n family.
---@module 'config.mappings.phorgemap'
local core = require('config.mappings._core')
local M = {}
local OWNER = 'phorgemap'

function M.setup(_opts)
	M.teardown()
	-- Wiring the mappings loads phorge itself, so the project loader
	-- is live from startup, not only after the first panel open.
	local ok, phorge = pcall(require, 'project.phorge')
	if ok and type(phorge.setup) == 'function' then
		pcall(phorge.setup)
	end
	local maps = {
		{
			lhs = '<leader>nn',
			rhs = function()
				local loaded, phorge_module = pcall(require, 'project.phorge')
				if loaded and type(phorge_module.open) == 'function' then
					phorge_module.open()
				else
					core.notify('Phorge is unavailable')
				end
			end,
			desc = 'New project (Phorge)',
		},
		{
			lhs = '<leader>nd',
			rhs = function()
				local loaded, phorge_module = pcall(require, 'project.phorge')
				if loaded and type(phorge_module.open_phlow) == 'function' then
					phorge_module.open_phlow()
				else
					core.notify('Phorge is unavailable')
				end
			end,
			desc = 'Phlow front-end (Phorge)',
		},
		{
			lhs = '<leader>nP',
			rhs = function()
				local loaded, phorge_module = pcall(require, 'project.phorge')
				if loaded and type(phorge_module.open_phlow_new) == 'function' then
					phorge_module.open_phlow_new()
				else
					core.notify('Phorge is unavailable')
				end
			end,
			desc = 'New project via Phlow (Phorge)',
		},
	}
	core.install(OWNER, 0, maps)
end

function M.teardown()
	core.teardown(OWNER)
end

return M
