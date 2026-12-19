-- /qompassai/Diver/lua/config/lang/scheme/format.lua
-- Qompass AI Diver Scheme Formatter Config
---@module 'config.lang.scheme.format'
--
-- Scheme's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['scheme'] = { 'schemat' },
}
