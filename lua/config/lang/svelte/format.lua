-- /qompassai/Diver/lua/config/lang/svelte/format.lua
-- Qompass AI Diver Svelte Formatter Config
---@module 'config.lang.svelte.format'
--
-- Svelte's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['svelte'] = { 'prettierd', 'prettier' },
}
