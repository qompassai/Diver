-- /qompassai/Diver/lua/config/lang/bicep/format.lua
-- Qompass AI Diver Bicep Formatter Config
---@module 'config.lang.bicep.format'
--
-- Bicep's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['bicep'] = { 'bicep_format' },
}
