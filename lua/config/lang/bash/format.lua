-- /qompassai/Diver/lua/config/lang/bash/format.lua
-- Qompass AI Diver Bash Formatter Config
---@module 'config.lang.bash.format'
--
-- Bash's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['bash'] = { 'shfmt', 'shellcheck_braces' },
	['sh'] = { 'shfmt', 'shellcheck_braces' },
}
