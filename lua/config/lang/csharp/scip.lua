-- /qompassai/Diver/lua/config/lang/csharp/scip.lua
-- Qompass AI Diver Csharp SCIP Indexer
---@module 'config.lang.csharp.scip'
--
-- The dotnet SCIP indexer definition, consumed by dev.scip.config.

---@type ScipIndexer

local indexer = {
	args = {
		'index',
	},
	command = 'scip-dotnet',
	filetypes = {
		cs = true,
		fsharp = true,
		vb = true,
	},
	markers = {
		'.git',
		'Directory.Build.props',
		'Directory.Build.targets',
		'Directory.Packages.props',
		'global.json',
	},
}

return indexer
