-- /qompassai/Diver/lua/config/lang/htmldjango/lint.lua
-- Qompass AI Diver Htmldjango Linter Config
---@module 'config.lang.htmldjango.lint'
--
-- Htmldjango's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	htmldjango = { 'djlint' },
}
