-- /qompassai/Diver/lsp/blueprint_ls.lua
-- Qompass AI BluePrint Compiler LSP Spec
---@type vim.lsp.Config
return {
	cmd = {
		'blueprint-compiler',
		'lsp',
	},
	filetypes = {
		'blueprint',
	},
	root_markers = {
		'.git',
	},
	cmd_env = {
		GLOB_PATTERN = vim.env.GLOB_PATTERN or '*@(.blp)',
	},
}
