-- /qompassai/Diver/lua/config/lang/ocaml/format.lua
-- Qompass AI Diver Ocaml Formatter Config
---@module 'config.lang.ocaml.format'
--
-- Ocaml's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['ocaml'] = { 'ocamlformat' },
}
