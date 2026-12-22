-- /qompassai/Diver/lua/config/lang/ps1/format.lua
-- Qompass AI Diver Ps1 Formatter Config
---@module 'config.lang.ps1.format'
--
-- Ps1's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['ps1'] = { 'powershell_formatter' },
}
