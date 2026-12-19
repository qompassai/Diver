-- /qompassai/Diver/lua/config/lang/prisma/lint.lua
-- Qompass AI Diver Prisma Linter Config
---@module 'config.lang.prisma.lint'
--
-- Prisma's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	prisma = { 'prisma_lint' },
}
