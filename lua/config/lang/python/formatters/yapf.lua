-- /qompassai/Diver/lua/config/lang/python/formatters/yapf.lua
-- Qompass AI Diver Formatters Yapf
-- ~/.config/nvim/lua/config/lang/python/formatters/yapf.lua
-- yapf formatter
---@module 'config.lang.python.formatters.yapf'

---@source https://github.com/google/yapf

-- yapf is Google's Python formatter. When no files are named it
-- reads Python source from stdin and prints the formatted source
-- to stdout, so the adapter needs no extra arguments. (The linked
-- source is a mirror of google/yapf.)
---@type FormatterSpec
return {
	allow_empty = false,
	args = {},
	automatic = true,
	cmd = 'yapf',
	cwd = nil,
	decode = nil,
	description = 'Google Python formatter; no files means stdin in, formatted stdout out',
	env = {},
	exit_codes = { 0 },
	extension = nil,
	filetypes = { 'python' },
	mode = 'stdin',
	output = 'stdout',
	pre_transform = nil,
	root_markers = {},
}
