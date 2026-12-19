-- /qompassai/Diver/lua/config/lang/vhdl/lint.lua
-- Qompass AI Diver Vhdl Linter Config
---@module 'config.lang.vhdl.lint'
--
-- Vhdl's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	vhdl = { 'ghdl', 'vsg' },
}
