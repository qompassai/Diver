-- /qompassai/Diver/lua/config/lang/beancount/format.lua
-- Qompass AI Diver Beancount Formatter Config
---@module 'config.lang.beancount.format'
--
-- Beancount's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['beancount'] = { 'bean_format' },
}
