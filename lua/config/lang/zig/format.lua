-- /qompassai/Diver/lua/config/lang/zig/format.lua
-- Qompass AI Diver Zig Formatter Config
---@module 'config.lang.zig.format'
--
-- Zig's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['zig'] = { 'zig_fmt' },
}
