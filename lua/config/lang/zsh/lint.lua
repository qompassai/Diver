-- /qompassai/Diver/lua/config/lang/zsh/lint.lua
-- Qompass AI Diver Zsh Linter Config
---@module 'config.lang.zsh.lint'
--
-- Zsh's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	zsh = { 'zsh' },
}
