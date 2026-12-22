-- /qompassai/Diver/lsp/html_ls.lua
-- Qompass AI HTML LSP Config
-- pnpm add -g vscode-langservers-extracted
---@type vim.lsp.Config
return {
	cmd = {
		'vscode-html-language-server',
		'--stdio',
	},
	filetypes = {
		'html',
		'templ',
	},
	root_markers = {
		'.git',
		'package.json',
		'package.json5',
	},
	init_options = {
		provideFormatter = true,
		embeddedLanguages = {
			css = true,
			javascript = true,
		},
		configurationSection = {
			'css',
			'html',
			'javascript',
		},
	},
	settings = {},
	on_attach = function(client, bufnr)
		-- 0.14 Capability framework: live-probed 2026-12-18 advertising
		-- documentColor; opt this server in per-server. Config on_attach
		-- runs after core's defensive global default, which stays off
		-- for unmeasured servers.
		vim.lsp.document_color.enable(true, { bufnr = bufnr })
	end,
}
