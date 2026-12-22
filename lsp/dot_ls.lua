-- /qompassai/Diver/lsp/dot_ls.lua
-- Qompass AI Dot Language Server LSP Config
return ---@type vim.lsp.Config
{
	cmd = {
		'dot-language-server',
		'--stdio',
	},
	filetypes = {
		'dot',
	},
	root_markers = {
		'.git',
	},
	on_attach = function(client, bufnr)
		-- 0.14 Capability framework: live-probed 2026-12-18 advertising
		-- documentColor; opt this server in per-server. Config on_attach
		-- runs after core's defensive global default, which stays off
		-- for unmeasured servers.
		vim.lsp.document_color.enable(true, { bufnr = bufnr })
	end,
}
