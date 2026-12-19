-- /qompassai/Diver/lua/config/lang/go/scip.lua
-- Qompass AI Diver Go SCIP Indexer
---@module 'config.lang.go.scip'
--
-- The go SCIP indexer definition, consumed by dev.scip.config.

---scip-go discovers the Go module or workspace from its working directory,
---so no additional command-line arguments are required.
---@type string[]
local args = {}

---@type ScipIndexer
local indexer = {
	args = args,

	command = 'scip-go',

	filetypes = {
		go = true,
		gomod = true,
		gosum = true,
		gowork = true,
	},

	markers = {
		'.git',
		'go.mod',
		'go.work',
	},
}

return indexer
