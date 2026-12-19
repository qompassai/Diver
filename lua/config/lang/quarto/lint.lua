-- /qompassai/Diver/lua/config/lang/quarto/lint.lua
-- Qompass AI Diver Quarto Linter Config
---@module 'config.lang.quarto.lint'
--
-- Quarto's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	quarto = { 'markdownlint_cli2', 'panache', 'rumdl' },
}
