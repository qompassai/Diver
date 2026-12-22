-- /qompassai/Diver/lua/config/lang/java/format.lua
-- Qompass AI Diver Java Formatter Config
---@module 'config.lang.java.format'
--
-- Java's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['java'] = { 'google_java_format', 'clang_format' },
}
