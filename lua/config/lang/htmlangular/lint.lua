-- /qompassai/Diver/lua/config/lang/htmlangular/lint.lua
-- Qompass AI Diver Htmlangular Linter Config
---@module 'config.lang.htmlangular.lint'
--
-- Htmlangular's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	htmlangular = { 'djlint' },
}
