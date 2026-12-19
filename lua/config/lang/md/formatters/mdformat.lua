-- /qompassai/Diver/lua/config/lang/md/formatters/mdformat.lua
-- Qompass AI Diver Mdformat Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/md/formatters/mdformat.lua
---@module 'config.lang.md.formatters.mdformat'
---@source https://pypi.org/project/mdformat/
---
--- A tidy-up robot for Markdown that follows the CommonMark
--- rules. The lone `-` tells it to read the Markdown from
--- standard input and print the tidied result to standard output.

---@type FormatterSpec
return {
	cmd = 'mdformat',
	args = { '-' },
	mode = 'stdin',
	output = 'stdout',
	cwd = nil,
	env = {},
	root_markers = {},
	exit_codes = { 0 },
	allow_empty = false,
	automatic = true,
	extension = 'md',
	decode = nil,
	pre_transform = nil,
}
