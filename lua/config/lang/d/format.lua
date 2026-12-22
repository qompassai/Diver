-- /qompassai/Diver/lua/config/lang/d/format.lua
-- Qompass AI Diver D Formatter Config
---@module 'config.lang.d.format'
--
-- D's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['d'] = { 'dfmt' },
}
