-- /qompassai/Diver/lua/config/lang/latex/scip.lua
-- Qompass AI Diver Latex SCIP Indexer
---@module 'config.lang.latex.scip'
--
-- The latex SCIP indexer definition, consumed by dev.scip.config.

---Native SCIP indexer definition for LaTeX.
---
---No verified standard LaTeX-to-SCIP indexer is currently available.
---Existing LaTeX indexing utilities generally generate document indexes,
---rather than SCIP code-intelligence indexes.
---
---This definition is disabled until a compatible `scip-latex` executable is
---installed or implemented.
---@type ScipIndexer
local indexer = {
	args = {
		'index',
		'.',
	},

	command = 'scip-latex',

	enabled = true,

	filetypes = {
		bib = true,
		latex = true,
		plaintex = true,
		tex = true,
	},

	markers = {
		'.git',
		'.latexmkrc',
		'latexmkrc',
		'texmf.cnf',
	},
}

return indexer
