-- /qompassai/Diver/lua/config/lang/ruby/scip.lua
-- Qompass AI Diver Ruby SCIP Indexer
---@module 'config.lang.ruby.scip'
--
-- The ruby SCIP indexer definition, consumed by dev.scip.config.

local fs = vim.fs
local utils = require('dev.scip.utils')
---Build scip-ruby arguments for the current project.
---
---Projects containing `sorbet/config` already provide Sorbet's input paths and
---configuration, so no explicit project path is needed.
---
---Projects without `sorbet/config` fall back to indexing the current project
---directory using `.`.
---
---@param context ScipContext SCIP indexing context.
---@return string[] args Arguments passed to scip-ruby.
local function args(context)
	local sorbet_config = fs.joinpath(context.root, 'sorbet', 'config')

	if utils.path_exists(sorbet_config) then
		return {}
	end

	return {
		'.',
	}
end

---@type ScipIndexer
local indexer = {
	args = args,
	command = 'scip-ruby',

	filetypes = {
		ruby = true,
	},
	markers = {
		'.git',
		'.ruby-version',
		'Gemfile',
		'Gemfile.lock',
		'Rakefile',
		'sorbet',
	},
}

return indexer
