-- /qompassai/Diver/lua/config/lang/snakemake/lint.lua
-- Qompass AI Diver Snakemake Linter Config
---@module 'config.lang.snakemake.lint'
--
-- Snakemake's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	snakemake = { 'snakefmt', 'snakemake' },
}
