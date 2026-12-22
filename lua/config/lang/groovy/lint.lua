-- /qompassai/Diver/lua/config/lang/groovy/lint.lua
-- Qompass AI Diver Groovy Linter Config
---@module 'config.lang.groovy.lint'
--
-- Groovy's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	groovy = { 'npm_groovy_lint' },
}
