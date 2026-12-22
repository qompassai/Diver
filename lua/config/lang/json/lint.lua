-- /qompassai/Diver/lua/config/lang/json/lint.lua
-- Qompass AI Diver Json Linter Config
---@module 'config.lang.json.lint'
--
-- Json's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	json = { 'biome', 'jq', 'json_tool', 'spectral', 'v8r' },
}
