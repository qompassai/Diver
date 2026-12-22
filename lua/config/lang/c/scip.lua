-- /qompassai/Diver/lua/config/lang/c/scip.lua
-- Qompass AI Diver C SCIP Indexer
---@module 'config.lang.c.scip'
--
-- The clang SCIP indexer definition, consumed by dev.scip.config.

local utils = require('dev.scip.utils')

---Locate the compilation database used by scip-clang.
---
---The compilation database describes the exact compiler invocation for each
---translation unit and is required for accurate C/C++/Objective-C indexing.
---
---@param context ScipContext SCIP indexing context.
---@return string[] args Arguments passed to scip-clang.
local function args(context)
	return {
		'--compdb-path=' .. utils.compilation_database(context.root),
	}
end

---@type ScipIndexer
local indexer = {
	args = args,

	command = 'scip-clang',

	filetypes = {
		c = true,
		cpp = true,
		cuda = true,
		objc = true,
		objcpp = true,
	},

	markers = {
		'.git',
		'CMakeLists.txt',
		'compile_commands.json',
		'meson.build',
	},
}

return indexer
