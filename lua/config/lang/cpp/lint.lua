-- /qompassai/Diver/lua/config/lang/cpp/lint.lua
-- Qompass AI Diver Cpp Linter Config
---@module 'config.lang.cpp.lint'
--
-- Cpp's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	cpp = { 'clangtidy', 'clazy', 'cppcheck', 'flawfinder' },
}
