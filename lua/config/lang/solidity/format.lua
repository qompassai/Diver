-- /qompassai/Diver/lua/config/lang/solidity/format.lua
-- Qompass AI Diver Solidity Formatter Config
---@module 'config.lang.solidity.format'
--
-- Solidity's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['solidity'] = { 'forge_fmt', 'prettier' },
}
