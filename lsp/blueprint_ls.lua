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
	on_attach = function(client, bufnr)
		-- 0.14 Capability framework: live-probed 2026-12-18 advertising
		-- inlayHint; opt this server in per-server. Config on_attach
		-- runs after core's defensive global default, which stays off
		-- for unmeasured servers.
		vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
	end,
}
