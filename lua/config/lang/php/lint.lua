-- /qompassai/Diver/lua/config/lang/php/lint.lua
-- Qompass AI Diver Php Linter Config
---@module 'config.lang.php.lint'
--
-- Php's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	php = { 'mago_analyze', 'php', 'phpcs', 'phpinsights', 'phpmd', 'phpstan', 'psalm' },
}
