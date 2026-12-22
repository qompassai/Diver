-- /qompassai/Diver/lua/config/lang/erlang/lint.lua
-- Qompass AI Diver Erlang Linter Config
---@module 'config.lang.erlang.lint'
--
-- Erlang's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	erlang = { 'dialyzer' },
}
