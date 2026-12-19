-- /qompassai/Diver/lua/config/lang/eelixir/format.lua
-- Qompass AI Diver Eelixir Formatter Config
---@module 'config.lang.eelixir.format'
--
-- Eelixir's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['eelixir'] = { 'mix_format' },
}
