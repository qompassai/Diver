-- /qompassai/Diver/lua/config/lang/js/lint.lua
-- Qompass AI Diver Js Linter Config
---@module 'config.lang.js.lint'
--
-- Js's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	javascript = { 'biome', 'deno', 'eslint', 'oxlint', 'quick_lint_js' },
	javascriptreact = { 'biome', 'deno', 'eslint', 'oxlint', 'quick_lint_js' },
	typescriptreact = { 'biome', 'deno', 'eslint', 'oxlint', 'quick_lint_js' },
}
