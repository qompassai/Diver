-- /qompassai/Diver/lsp/styleable_ls.lua
-- Qompass AI Diver Styleable LSP Spec
---@type vim.lsp.Config
return {
	cmd = {
		'stylable-ls',
		'--stdio',
	},
	filetypes = {
		'css',
		'styl',
		'stylable',
	},
	root_markers = {
		'package.json',
		'.git',
	},
	settings = {},
}
