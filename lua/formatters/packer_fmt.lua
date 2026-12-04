-- /qompassai/Diver/lua/formatters/packer_fmt.lua
-- Qompass AI Diver Packer Fmt Native Formatter Spec
-- ~/.config/nvim/lua/formatters/packer_fmt.lua
---@module 'formatters.packer_fmt'
---@source https://developer.hashiCorp.com/packer/docs/commands/fmt
---
--- `packer fmt` rewrites Packer HCL templates in the canonical style.
--- The `-` argument makes it read the template from stdin and print
--- the formatted template to stdout instead of rewriting files.

---@type FormatterSpec
return {
	allow_empty = false,
	args = { 'fmt', '-' },
	automatic = true,
	cmd = 'packer',
	exit_codes = { 0 },
	extension = 'pkr.hcl',
	mode = 'stdin',
	output = 'stdout',
}
