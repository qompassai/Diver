-- /qompassai/Diver/lsp/cds_ls.lua
-- Qompass AI Core Data Services (CDS) LSP Spec
---@type vim.lsp.Config
return {
	cmd = { ---@type string[]
		'cds-lsp',
		'--stdio',
	},
	filetypes = { ---@type string[]
		'cds',
	},
	root_markers = {
		'db',
		'package.json',
		'srv',
	},
	init_options = {
		provideFormatter = true,
	},
	settings = {
		cds = {
			validate = true,
		},
	},
}
