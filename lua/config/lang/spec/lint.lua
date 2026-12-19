-- /qompassai/Diver/lua/config/lang/spec/lint.lua
-- Qompass AI Diver Spec Linter Config
---@module 'config.lang.spec.lint'
--
-- Spec's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	spec = { 'rpmlint' },
}
