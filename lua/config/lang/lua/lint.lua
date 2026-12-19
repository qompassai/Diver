-- /qompassai/Diver/lua/config/lang/lua/lint.lua
-- Qompass AI Diver Lua Linter Config
---@module 'config.lang.lua.lint'
--
-- Lua's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	lua = { 'luacheck', 'selene' },
}
