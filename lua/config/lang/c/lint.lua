-- /qompassai/Diver/lua/config/lang/c/lint.lua
-- Qompass AI Diver C Linter Config
---@module 'config.lang.c.lint'
--
-- C's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	c = { 'clangtidy', 'cppcheck', 'flawfinder' },
}
