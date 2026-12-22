-- /qompassai/Diver/lua/config/lang/cmake/lint.lua
-- Qompass AI Diver Cmake Linter Config
---@module 'config.lang.cmake.lint'
--
-- Cmake's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	cmake = { 'cmake_lint' },
}
