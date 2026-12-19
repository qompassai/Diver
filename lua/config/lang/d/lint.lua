-- /qompassai/Diver/lua/config/lang/d/lint.lua
-- Qompass AI Diver D Linter Config
---@module 'config.lang.d.lint'
--
-- D's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	d = { 'dscanner' },
}
