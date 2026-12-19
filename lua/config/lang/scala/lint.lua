-- /qompassai/Diver/lua/config/lang/scala/lint.lua
-- Qompass AI Diver Scala Linter Config
---@module 'config.lang.scala.lint'
--
-- Scala's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	scala = { 'scalafix', 'scalastyle' },
}
