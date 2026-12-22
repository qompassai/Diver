-- /qompassai/lsp/crates_ls.lua
-- Qompass AI Diver Crates LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'crates-lsp',
	},
	filetypes = {
		'toml',
	},
	root_markers = {
		'Cargo.toml',
	},
	init_options = {
		files = {
			'Cargo.toml',
		},
		use_api = false,
		inlay_hints = true,
		up_to_date_hint = '✓',
		needs_update_hint = ' {}',
		diagnostics = true,
		unknown_dep_severity = 2,
		needs_update_severity = 3,
		up_to_date_severity = 4,
	},
	on_attach = function(client, bufnr)
		-- 0.14 Capability framework: live-probed 2026-12-18 advertising
		-- inlayHint; opt this server in per-server. Config on_attach
		-- runs after core's defensive global default, which stays off
		-- for unmeasured servers.
		vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
	end,
}
