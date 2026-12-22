-- /qompassai/Diver/lua/config/lang/jinja2/lint.lua
-- Qompass AI Diver Jinja2 Linter Config
---@module 'config.lang.jinja2.lint'
--
-- Jinja2's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	jinja2 = { 'djlint' },
}
