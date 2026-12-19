-- /qompassai/Diver/lua/config/lang/bash/lint.lua
-- Qompass AI Diver Bash Linter Config
---@module 'config.lang.bash.lint'
--
-- Bash's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	bash = { 'bash', 'shellcheck' },
	sh = { 'checkbashisms', 'dash', 'ksh', 'shellcheck' },
}
