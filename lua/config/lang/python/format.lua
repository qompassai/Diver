-- /qompassai/Diver/lua/config/lang/python/format.lua
-- Qompass AI Diver Python Formatter Config
---@module 'config.lang.python.format'
--
-- Python's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['python'] = { 'ruff_format', 'blackd', 'black', 'yapf', 'autopep8' },
}
