-- /qompassai/Diver/lua/config/lang/dotenv/lint.lua
-- Qompass AI Diver Dotenv Linter Config
---@module 'config.lang.dotenv.lint'
--
-- Dotenv's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	dotenv = { 'betterleaks', 'detect_secrets', 'dotenv_linter', 'secretlint' },
}
