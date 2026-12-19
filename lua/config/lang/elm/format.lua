-- /qompassai/Diver/lua/config/lang/elm/format.lua
-- Qompass AI Diver Elm Formatter Config
---@module 'config.lang.elm.format'
--
-- Elm's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['elm'] = { 'elm_format' },
}
