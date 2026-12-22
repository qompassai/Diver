-- /qompassai/Diver/lua/config/lang/shader/format.lua
-- Qompass AI Diver Shader Formatter Config
---@module 'config.lang.shader.format'
--
-- Shader's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['glsl'] = { 'clang_format' },
	['wgsl'] = { 'wgslfmt' },
}
