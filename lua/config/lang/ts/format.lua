-- /qompassai/Diver/lua/config/lang/ts/format.lua
-- Qompass AI Diver Ts Formatter Config
---@module 'config.lang.ts.format'
--
-- Ts's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['typescript'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
}
