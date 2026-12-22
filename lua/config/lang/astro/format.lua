-- /qompassai/Diver/lua/config/lang/astro/format.lua
-- Qompass AI Diver Astro Formatter Config
---@module 'config.lang.astro.format'
--
-- Astro's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['astro'] = { 'prettierd', 'prettier' },
}
