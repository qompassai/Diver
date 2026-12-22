-- /qompassai/Diver/lua/config/lang/ledger/format.lua
-- Qompass AI Diver Ledger Formatter Config
---@module 'config.lang.ledger.format'
--
-- Ledger's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['ledger'] = { 'hledger_fmt' },
}
