-- /qompassai/Diver/lua/config/lang/clojure/lint.lua
-- Qompass AI Diver Clojure Linter Config
---@module 'config.lang.clojure.lint'
--
-- Clojure's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	clojure = { 'clj_kondo' },
}
