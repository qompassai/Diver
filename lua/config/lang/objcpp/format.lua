-- /qompassai/Diver/lua/config/lang/objcpp/format.lua
-- Qompass AI Diver Objcpp Formatter Config
---@module 'config.lang.objcpp.format'
--
-- Objcpp's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['objcpp'] = { 'clang_format' },
}
