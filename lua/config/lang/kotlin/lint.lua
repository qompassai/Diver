-- /qompassai/Diver/lua/config/lang/kotlin/lint.lua
-- Qompass AI Diver Kotlin Linter Config
---@module 'config.lang.kotlin.lint'
--
-- Kotlin's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	kotlin = { 'android_lint', 'detekt', 'ktlint' },
}
