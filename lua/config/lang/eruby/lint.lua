-- /qompassai/Diver/lua/config/lang/eruby/lint.lua
-- Qompass AI Diver Eruby Linter Config
---@module 'config.lang.eruby.lint'
--
-- Eruby's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	eruby = { 'erb_lint', 'herb' },
}
