-- /qompassai/Diver/lua/config/lang/desktop/lint.lua
-- Qompass AI Diver Desktop Linter Config
---@module 'config.lang.desktop.lint'
--
-- Desktop's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	desktop = { 'desktopval' },
}
