-- /qompassai/Diver/lua/config/lang/verilog/format.lua
-- Qompass AI Diver Verilog Formatter Config
---@module 'config.lang.verilog.format'
--
-- Verilog's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['verilog'] = { 'verible_verilog_format' },
}
