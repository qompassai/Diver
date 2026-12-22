-- /qompassai/Diver/lua/config/lang/text/lint.lua
-- Qompass AI Diver Text Linter Config
---@module 'config.lang.text.lint'
--
-- Text's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	text = { 'alex', 'codespell', 'cspell', 'editorconfig_checker', 'typos', 'vale', 'write_good' },
}
