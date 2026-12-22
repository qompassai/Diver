-- /qompassai/Diver/lua/config/lang/haskell/lint.lua
-- Qompass AI Diver Haskell Linter Config
---@module 'config.lang.haskell.lint'
--
-- Haskell's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	haskell = { 'hlint' },
}
