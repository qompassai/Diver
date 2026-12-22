-- /qompassai/Diver/lua/config/lang/php/scip.lua
-- Qompass AI Diver Php SCIP Indexer
---@module 'config.lang.php.scip'
--
-- The php SCIP indexer definition, consumed by dev.scip.config.

local fs = vim.fs
local utils = require('dev.scip.utils')

---Build command-line arguments for scip-php.
---
---scip-php discovers Composer/project configuration from the working
---directory supplied by the native SCIP runner, so no additional arguments
---are required for the normal project-indexing case.
---
---@param _context ScipContext SCIP indexing context.
---@return string[] args Arguments passed to scip-php.
local function args(_context)
	return {}
end

---Resolve the scip-php executable for the current project.
---
---Composer projects may install scip-php locally under `vendor/bin`.
---The project-local executable is preferred so the indexer version follows
---the project's dependency lockfile rather than an unrelated global version.
---
---If no project-local executable exists, the globally available `scip-php`
---command is used instead.
---
---@param context ScipContext SCIP indexing context.
---@return string command Resolved scip-php executable.
local function command(context)
	local local_command = fs.joinpath(context.root, 'vendor', 'bin', 'scip-php')

	if utils.path_exists(local_command) then
		return local_command
	end

	return 'scip-php'
end

---@type ScipIndexer
local indexer = {
	args = args,

	command = command,

	filetypes = {
		php = true,
	},

	markers = {
		'.git',
		'composer.json',
		'composer.lock',
	},
}
return indexer
