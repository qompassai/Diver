-- /qompassai/Diver/lua/config/lang/hcl/formatters/hclfmt.lua
-- Qompass AI Diver Hclfmt Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/hcl/formatters/hclfmt.lua
---@module 'config.lang.hcl.formatters.hclfmt'
---@source https://pkg.go.dev/github.com/haggishunk/hclfmt
---
--- A gofmt-like tidy-up robot for HCL (HashiCorp Configuration
--- Language) files. When called with no arguments it reads the
--- config from standard input and prints the tidied result to
--- standard output.

---@type FormatterSpec
return {
	cmd = 'hclfmt',
	args = {},
	mode = 'stdin',
	output = 'stdout',
	cwd = nil,
	env = {},
	root_markers = {},
	exit_codes = { 0 },
	allow_empty = false,
	automatic = true,
	extension = 'hcl',
	decode = nil,
	pre_transform = nil,
}
