-- /qompassai/Diver/lua/config/lang/md/lint.lua
-- Qompass AI Diver Md Linter Config
---@module 'config.lang.md.lint'
--
-- Md's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	markdown = { 'alex', 'cspell', 'markdown_table_formatter', 'markdownlint_cli2', 'panache', 'write_good' },
}
