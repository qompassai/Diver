-- /qompassai/Diver/lua/config/lang/crystal/lint.lua
-- Qompass AI Diver Crystal Linter Config
---@module 'config.lang.crystal.lint'
--
-- Crystal's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	crystal = { 'ameba' },
}
