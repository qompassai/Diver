-- /qompassai/Diver/lua/config/lang/kcl/format.lua
-- Qompass AI Diver Kcl Formatter Config
---@module 'config.lang.kcl.format'
--
-- Kcl's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['kcl'] = { 'kcl_fmt' },
}
