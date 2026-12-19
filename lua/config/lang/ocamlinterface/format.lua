-- /qompassai/Diver/lua/config/lang/ocamlinterface/format.lua
-- Qompass AI Diver Ocamlinterface Formatter Config
---@module 'config.lang.ocamlinterface.format'
--
-- Ocamlinterface's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['ocamlinterface'] = { 'ocamlformat' },
}
