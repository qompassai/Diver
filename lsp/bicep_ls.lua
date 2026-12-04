-- /qompassai/Diver/lsp/bicep_ls.lua
-- Qompass AI Bicep LSP Spec
vim.cmd([[ autocmd BufNewFile,BufRead *.bicep set filetype=bicep ]])
---@type vim.lsp.Config
return {
	cmd = {
		'dotnet',
		'bicep-langserver',
	},
	filetypes = {
		'bicep',
		'bicep-params',
	},
	root_markers = {
		'.git',
	},
	init_options = {},
}
