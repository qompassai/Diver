-- /qompassai/Diver/lua/config/lang/yaml/docker-compose/lint.lua
-- Qompass AI Diver Yaml.docker-compose Linter Config
---@module 'config.lang.yaml.docker-compose.lint'
--
-- Yaml.docker-compose's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['yaml.docker-compose'] = { 'docker_compose' },
}
