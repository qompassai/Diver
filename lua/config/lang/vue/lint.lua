-- /qompassai/Diver/lua/config/lang/vue/lint.lua
-- Qompass AI Diver Vue Linter Config
---@module 'config.lang.vue.lint'
--
-- Vue's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	vue = { 'eslint', 'eslint_d' },
}
