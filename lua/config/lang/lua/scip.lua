-- /qompassai/Diver/lua/config/lang/lua/scip.lua
-- Qompass AI Diver Lua SCIP Indexer
---@module 'config.lang.lua.scip'
--
-- The lua SCIP indexer definition, consumed by dev.scip.config.

---Native SCIP indexer definition for Lua.
---
---There is currently no verified standard Lua SCIP indexer comparable to
---scip-go or scip-typescript. This definition is therefore disabled by
---default and serves as a registration point for a compatible external
---`scip-lua` executable.
---
---Enable this indexer only after installing or implementing a command that
---writes a valid SCIP index.
---@type ScipIndexer
local indexer = {
	args = {
		'index',
		'.',
	},

	command = 'scip-lua',

	enabled = true,
	filetypes = {
		lua = true,
	},

	markers = {
		'.git',
		'.luarc.json',
		'.luarc.jsonc',
		'lua',
		'rockspec',
	},
}

return indexer
