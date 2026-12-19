-- /qompassai/Diver/lsp/hypr_ls.lua
-- Qompass AI Diver HyprLS LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'hyprls',
	},
	filetypes = {
		'hyprlang',
		'hypr',
	},
	settings = {
		hyprls = {
			colorProvider = {
				enable = true,
			},
			completion = {
				enable = true,
				keywordSnippet = 'Both',
			},
			documentSymbol = {
				enable = true,
			},
			hover = {
				enable = true,
			},
			preferIgnoreFile = true,
			telemetry = {
				enable = false,
			},
		},
	},
	on_attach = require('config.core.lsp').on_attach,
	capabilities = require('config.core.lsp').capabilities,
}
