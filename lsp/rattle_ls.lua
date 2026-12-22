-- /qompassai/Diver/lsp/rattle_ls.lua
-- Qompass AI Diver Rattle LSP Config
---@source https://rattle.readthedocs.io/en/latest/guide/integrations.html
---@source https://rattle.readthedocs.io/en/latest/guide/commands.html
---
--- Rattle's language server (the `lsp` extra of rattle-lint) lints as
--- you type and serves Rattle's autofixes as code actions. It carries
--- no settings surface: configuration is Rattle's own hierarchical
--- [tool.rattle] discovery from each file, so -- deliberately -- no
--- --config is passed here. Measured against rattle 3.5.0, a config
--- only governs files inside its own directory tree, so pointing the
--- server at Diver's config of record (lua/config/lang/rattle/
--- pyproject.toml) would silently disable it for every real project;
--- that file instead anchors the tree it lives in and documents the
--- baseline the native linter enforces where a project has no Rattle
--- config of its own (see lua/config/lang/rattle/linters/rattle.lua).

---@type vim.lsp.Config
return {
	cmd = {
		'rattle',
		'lsp',
	},
	filetypes = {
		'python',
	},
	root_markers = {
		'pyproject.toml',
		'setup.py',
		'requirements.txt',
		'.git',
	},
}
