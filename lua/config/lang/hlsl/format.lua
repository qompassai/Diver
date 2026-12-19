-- /qompassai/Diver/lua/config/lang/hlsl/format.lua
-- Qompass AI Diver Hlsl Formatter Config
---@module 'config.lang.hlsl.format'
--
-- Hlsl's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['hlsl'] = { 'clang_format' },
}
