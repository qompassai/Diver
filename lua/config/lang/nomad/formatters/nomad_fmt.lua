-- /qompassai/Diver/lua/config/lang/nomad/formatters/nomad_fmt.lua
-- Qompass AI Diver Nomad Fmt Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/nomad/formatters/nomad_fmt.lua
---@module 'config.lang.nomad.formatters.nomad_fmt'
---@source https://docs.hashicorp.com/nomad/commands/fmt
---
--- `nomad fmt` canonicalizes Nomad job specifications. The `-`
--- argument makes it read the job from stdin and print the formatted
--- job to stdout. Note: upstream has a long-standing quirk where
--- repeated stdin formatting can append an extra trailing newline
--- (hashicorp/nomad#20307); the adapter passes the bytes through
--- untouched rather than working around it.

---@type FormatterSpec
return {
	allow_empty = false,
	args = { 'fmt', '-' },
	automatic = true,
	cmd = 'nomad',
	exit_codes = { 0 },
	extension = 'nomad',
	mode = 'stdin',
	output = 'stdout',
}
