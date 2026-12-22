-- /qompassai/Diver/lua/config/lang/csharp/lint.lua
-- Qompass AI Diver Csharp Linter Config
---@module 'config.lang.csharp.lint'
--
-- Csharp's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	cs = { 'csharpier' },
}
