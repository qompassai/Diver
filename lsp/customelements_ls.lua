-- /qompassai/Diver/lsp/customelements_ls.lua
-- Qompass AI Custom Elements LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'custom-elements-languageserver',
		'--stdio',
	},
	filetypes = {},
	root_markers = {
		'tsconfig.json',
		'package.json',
		'jsconfig.json',
		'.git',
	},
	init_options = {
		hostInfo = 'neovim',
	},
	settings = {},
	on_attach = require('config.core.lsp').on_attach,
}
