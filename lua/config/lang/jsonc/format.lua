-- /qompassai/Diver/lua/config/lang/jsonc/format.lua
-- Qompass AI Diver Jsonc Formatter Config
---@module 'config.lang.jsonc.format'
--
-- Jsonc's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['jsonc'] = { 'biome', 'prettierd', 'prettier' },
}
