-- /qompassai/Diver/lua/config/lang/make/format.lua
-- Qompass AI Diver Make Formatter Config
---@module 'config.lang.make.format'
--
-- Make's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['make'] = { 'mbake' },
}
