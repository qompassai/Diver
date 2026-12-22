-- /qompassai/Diver/lua/config/lang/swagger/lint.lua
-- Qompass AI Diver Swagger Linter Config
---@module 'config.lang.swagger.lint'
--
-- Swagger's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	swagger = { 'lint_openapi', 'redocly', 'spectral', 'vacuum' },
}
