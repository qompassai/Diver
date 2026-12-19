-- /qompassai/Diver/lua/config/lang/gdscript/format.lua
-- Qompass AI Diver Gdscript Formatter Config
---@module 'config.lang.gdscript.format'
--
-- Gdscript's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['gdscript'] = { 'gdformat' },
}
