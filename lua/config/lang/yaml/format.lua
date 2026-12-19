-- /qompassai/Diver/lua/config/lang/yaml/format.lua
-- Qompass AI Diver Yaml Formatter Config
---@module 'config.lang.yaml.format'
--
-- Yaml's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['yaml'] = { 'yamlfmt', 'prettierd', 'prettier' },
}
