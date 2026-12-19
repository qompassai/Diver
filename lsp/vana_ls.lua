-- /qompassai/Diver/lsp/vana_ls.lua
-- Qompass AI Diver V-Lang LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'v-analyzer',
	},
	filetypes = {
		'v',
		'vsh',
		'vv',
	},
	root_markers = {
		'v.mod',
		'.git',
	},
	init_options = {},
	settings = {},
}
