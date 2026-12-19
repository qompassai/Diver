-- /qompassai/Diver/lua/config/lang/bash/formatters/shellharden.lua
-- Qompass AI Diver shellharden Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/bash/formatters/shellharden.lua
---@module 'config.lang.bash.formatters.shellharden'
---@source https://github.com/anordal/shellharden
---
--- ELI5: Shellharden rewrites shell scripts so their quoting is
--- ShellCheck-clean (unquoted `$vars` become `"$vars"`). Passing `''`
--- as the file name means "read from stdin", and `--transform` prints
--- the rewritten script to stdout instead of changing files.
--- Marked manual, not automatic: it changes quoting, which can change
--- what a script does -- run it on purpose, not on every save.

---@type FormatterSpec
return {
	allow_empty = false,
	args = { '--transform', '' },
	automatic = false,
	cmd = 'shellharden',
	cwd = nil,
	decode = nil,
	env = {},
	exit_codes = { 0 },
	extension = 'sh',
	mode = 'stdin',
	output = 'stdout',
	pre_transform = nil,
	root_markers = { '.git' },
}
