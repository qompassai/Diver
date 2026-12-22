-- /qompassai/Diver/lua/config/lang/html/format.lua
-- Qompass AI Diver Html Formatter Config
---@module 'config.lang.html.format'
--
-- Html's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['html'] = { 'prettierd', 'prettier', 'superhtml' },
}
