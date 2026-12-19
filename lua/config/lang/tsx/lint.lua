-- /qompassai/Diver/lua/config/lang/tsx/lint.lua
-- Qompass AI Diver Tsx Linter Config
---@module 'config.lang.tsx.lint'
--
-- Tsx's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	tsx = { 'biome', 'deno', 'eslint', 'oxlint', 'quick_lint_js' },
}
