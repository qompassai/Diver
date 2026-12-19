-- /qompassai/Diver/lua/config/lang/yaml/ansible/lint.lua
-- Qompass AI Diver Yaml.ansible Linter Config
---@module 'config.lang.yaml.ansible.lint'
--
-- Yaml.ansible's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['yaml.ansible'] = { 'ansible_lint' },
}
