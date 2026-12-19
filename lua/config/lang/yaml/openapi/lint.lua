-- /qompassai/Diver/lua/config/lang/yaml/openapi/lint.lua
-- Qompass AI Diver Yaml.openapi Linter Config
---@module 'config.lang.yaml.openapi.lint'
--
-- Yaml.openapi's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['yaml.openapi'] = { 'lint_openapi', 'redocly', 'spectral', 'vacuum' },
}
