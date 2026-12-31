-- /qompassai/Diver/lua/config/lang/bash/formatters/shellcheck_braces.lua
-- Qompass AI Diver shellcheck-braces-fix Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/bash/formatters/shellcheck_braces.lua
---@module 'config.lang.bash.formatters.shellcheck_braces'
---
--- ELI5: Applies ShellCheck's own fixes for SC2250
--- (require-variable-braces, estate-required per theodolite W-7,
--- Owner ruling 2026-11-29): plain `$var` expansions become
--- `${var}` on save, so the required posture is mechanical
--- instead of hand-maintained. The tool (theodolite's
--- bin/shellcheck-braces-fix) splices in only the brace edits
--- ShellCheck's parser proposes -- it follows the parse, so
--- `$dir_` braces whole, single-quoted literals and comments
--- are untouched, and special parameters ($?, $$, $#, $@, $*,
--- $-, $!, $0-$9) are exempt by the check itself. Unlike
--- shellharden (manual: its quoting changes can change what a
--- script does), bracing an expansion never changes what it
--- expands to, so this step is automatic and runs after shfmt.
--- The buffer arrives on stdin (`-`); fixed source leaves on
--- stdout. Absolute cmd path follows the theodolite precedent
--- in lua/ai/mcp/declared_servers.lua.

local platform = require('utils.platform')

---@type FormatterSpec
return {
	allow_empty = false,
	args = { '-' },
	automatic = true,
	cmd = platform.home_join('.local', 'share', 'theodolite', 'bin', 'shellcheck-braces-fix'),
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
