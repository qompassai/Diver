-- /qompassai/Diver/lua/config/lang/aiken/format.lua
-- Qompass AI Diver Aiken Formatter Config
---@module 'config.lang.aiken.format'
--
-- Aiken's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['aiken'] = { 'aiken_fmt' },
}
