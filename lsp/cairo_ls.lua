-- /qompassai/Diver/lsp/cairo_ls.lua
-- Qompass AI Cairo LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'scarb',
		'cairo-language-server',
		'/C',
		'--node-ipc',
	},
	filetypes = {
		'cairo',
	},
	root_markers = {
		'Scarb.toml',
		'cairo_project.toml',
		'.git',
	},
	init_options = {
		hostInfo = 'neovim',
	},
}
