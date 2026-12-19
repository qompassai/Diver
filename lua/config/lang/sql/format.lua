-- /qompassai/Diver/lua/config/lang/sql/format.lua
-- Qompass AI Diver Sql Formatter Config
---@module 'config.lang.sql.format'
--
-- Sql's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['sql'] = { 'sql-formatter', 'sqlfluff', 'sqruff', 'pg_format' },
}
