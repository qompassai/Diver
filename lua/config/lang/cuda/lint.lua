-- /qompassai/Diver/lua/config/lang/cuda/lint.lua
-- Qompass AI Diver Cuda Linter Config
---@module 'config.lang.cuda.lint'
--
-- Cuda's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	cuda = { 'nvcc' },
}
