-- /qompassai/Diver/lua/config/lang/gdscript/lint.lua
-- Qompass AI Diver Gdscript Linter Config
---@module 'config.lang.gdscript.lint'
--
-- Gdscript's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	gdscript = { 'gdlint', 'gdscript_linter' },
}
