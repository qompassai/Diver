-- /qompassai/Diver/lua/config/lang/puppet/lint.lua
-- Qompass AI Diver Puppet Linter Config
---@module 'config.lang.puppet.lint'
--
-- Puppet's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	puppet = { 'puppet_lint' },
}
