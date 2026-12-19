-- /qompassai/Diver/lua/config/lang/json5/lint.lua
-- Qompass AI Diver Json5 Linter Config
---@module 'config.lang.json5.lint'
--
-- Json5's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	json5 = { 'json5' },
}
