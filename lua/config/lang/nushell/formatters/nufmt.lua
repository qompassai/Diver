-- /qompassai/Diver/lua/config/lang/nushell/formatters/nufmt.lua
-- Qompass AI Diver Nufmt Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/nushell/formatters/nufmt.lua
---@module 'config.lang.nushell.formatters.nufmt'
---@source https://github.com/nushell/nufmt
---
--- nufmt is the official Nushell code formatter. `--stdin` makes it
--- read Nushell source from stdin and print the formatted source to
--- stdout. (The older psychollama/nufmt redirect points here; this
--- is the canonical nushell/nufmt binary.)

---@type FormatterSpec
return {
	allow_empty = false,
	args = { '--stdin' },
	automatic = true,
	cmd = 'nufmt',
	exit_codes = { 0 },
	extension = 'nu',
	mode = 'stdin',
	output = 'stdout',
}
