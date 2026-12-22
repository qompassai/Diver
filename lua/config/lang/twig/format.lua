-- /qompassai/Diver/lua/config/lang/twig/format.lua
-- Qompass AI Diver Twig Formatter Config
---@module 'config.lang.twig.format'
--
-- Twig's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['twig'] = { 'twig_cs_fixer', 'prettier' },
}
