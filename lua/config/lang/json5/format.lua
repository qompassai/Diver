-- /qompassai/Diver/lua/config/lang/json5/format.lua
-- Qompass AI Diver Json5 Formatter Config
---@module 'config.lang.json5.format'
--
-- Json5's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['json5'] = { 'prettierd', 'prettier' },
}
