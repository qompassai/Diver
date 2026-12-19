-- /qompassai/Diver/lua/config/lang/dart/scip.lua
-- Qompass AI Diver Dart SCIP Indexer
---@module 'config.lang.dart.scip'
--
-- The dart SCIP indexer definition, consumed by dev.scip.config.

---Arguments used to invoke the globally installed scip_dart package.
---
---The final `.` instructs scip_dart to index the project represented by the
---SCIP context's working directory.
---
---@type string[]
local args = {
	'pub',
	'global',
	'run',
	'scip_dart',
	'.',
}

---@type ScipIndexer
local indexer = {
	args = args,
	command = 'dart',
	filetypes = {
		dart = true,
	},
	markers = {
		'.git',
		'analysis_options.yaml',
		'pubspec.yaml',
	},
}

return indexer
