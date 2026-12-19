-- /qompassai/Diver/lua/config/lang/php/format.lua
-- Qompass AI Diver Php Formatter Config
---@module 'config.lang.php.format'
--
-- Php's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['php'] = { 'phpcsfixer', 'mago_format', 'pint', 'phpcbf' },
}
