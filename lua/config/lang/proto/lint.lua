-- /qompassai/Diver/lua/config/lang/proto/lint.lua
-- Qompass AI Diver Proto Linter Config
---@module 'config.lang.proto.lint'
--
-- Proto's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	proto = { 'buf_lint', 'protolint' },
}
