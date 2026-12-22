-- /qompassai/Diver/lua/config/lang/markdown/mdx/lint.lua
-- Qompass AI Diver Markdown.mdx Linter Config
---@module 'config.lang.markdown.mdx.lint'
--
-- Markdown.mdx's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['markdown.mdx'] = { 'markdownlint_cli2', 'rumdl' },
}
