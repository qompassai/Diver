-- /qompassai/Diver/lua/config/lang/js/format.lua
-- Qompass AI Diver Js Formatter Config
---@module 'config.lang.js.format'
--
-- Js's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['javascript'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
	['javascriptreact'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
	['typescriptreact'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
}
