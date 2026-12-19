-- /qompassai/Diver/lua/config/lang/rst/lint.lua
-- Qompass AI Diver Rst Linter Config
---@module 'config.lang.rst.lint'
--
-- Rst's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	rst = { 'rst_lint', 'rstcheck', 'sphinx_lint' },
}
