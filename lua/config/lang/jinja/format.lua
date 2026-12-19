-- /qompassai/Diver/lua/config/lang/jinja/format.lua
-- Qompass AI Diver Jinja Formatter Config
---@module 'config.lang.jinja.format'
--
-- Jinja's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['jinja'] = { 'djlint' },
}
