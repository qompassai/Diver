-- /qompassai/Diver/lua/config/lang/ansible/lint.lua
-- Qompass AI Diver Ansible Linter Config
---@module 'config.lang.ansible.lint'
--
-- Ansible's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	ansible = { 'ansible_lint' },
}
