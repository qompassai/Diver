-- /qompassai/Diver/lua/config/lang/html/lint.lua
-- Qompass AI Diver Html Linter Config
---@module 'config.lang.html.lint'
--
-- Html's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	html = { 'html_tidy', 'html_validate', 'markuplint', 'markuplint_cli2' },
}
