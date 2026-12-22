-- /qompassai/Diver/lua/config/lang/rego/formatters/opa_fmt.lua
-- Qompass AI Diver Opa Fmt Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/rego/formatters/opa_fmt.lua
---@module 'config.lang.rego.formatters.opa_fmt'
---@source https://v0-63-0--opa-docs.netlify.app/cli/
---
--- OPA is the Open Policy Agent; `opa fmt` formats Rego policy
--- files. With no file argument it reads the policy from stdin and
--- prints the formatted policy to stdout.

---@type FormatterSpec
return {
	allow_empty = false,
	args = { 'fmt' },
	automatic = true,
	cmd = 'opa',
	exit_codes = { 0 },
	extension = 'rego',
	mode = 'stdin',
	output = 'stdout',
}
