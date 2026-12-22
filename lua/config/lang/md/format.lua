-- /qompassai/Diver/lua/config/lang/md/format.lua
-- Qompass AI Diver Md Formatter Config
---@module 'config.lang.md.format'
--
-- Md's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['markdown'] = { 'rumdl_fmt', 'prettierd', 'prettier', 'mdformat', 'panache' },
}
