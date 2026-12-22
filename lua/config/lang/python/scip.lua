-- /qompassai/Diver/lua/config/lang/python/scip.lua
-- Qompass AI Diver Python SCIP Indexer
---@module 'config.lang.python.scip'
--
-- The python SCIP indexer definition, consumed by dev.scip.config.

--- Arguments passed to scip-python.
---
--- `index` selects SCIP indexing mode.
--- `.` indexes the project rooted at the cwd selected by the SCIP framework.
---@type string[]
local args = {
	'index',
	'.',
}

---@type ScipIndexer
local indexer = {
	args = args,
	command = 'scip-python',

	filetypes = {
		python = true,
	},

	markers = {
		'.git',
		'Pipfile',
		'poetry.lock',
		'pyproject.toml',
		'pyrightconfig.json',
		'requirements.txt',
		'setup.cfg',
		'setup.py',
		'uv.lock',
	},
}

return indexer
