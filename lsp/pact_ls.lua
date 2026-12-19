-- /qompassai/Diver/lsp/pact_ls.lua
-- Qompass AI Diver Pact LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'pact-lsp',
	},
	filetypes = {
		'pact',
	},
	root_markers = {
		'.git',
	},
	settings = {},
	on_attach = require('config.core.lsp').on_attach,
}
