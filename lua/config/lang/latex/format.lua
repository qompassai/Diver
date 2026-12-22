-- /qompassai/Diver/lua/config/lang/latex/format.lua
-- Qompass AI Diver Latex Formatter Config
---@module 'config.lang.latex.format'
--
-- Latex's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['latex'] = { 'latexindent', 'tex_fmt' },
	['tex'] = { 'latexindent', 'tex_fmt' },
}
