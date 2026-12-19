-- /qompassai/Diver/lua/config/lang/yara/lint.lua
-- Qompass AI Diver Yara Linter Config
---@module 'config.lang.yara.lint'
--
-- Yara's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	yara = { 'yara' },
}
