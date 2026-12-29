-- /qompassai/Diver/lua/config/lang/php/formatters/pint.lua
-- Qompass AI Diver Laravel Pint Native Formatter Spec
-- ~/.config/nvim/lua/config/lang/php/formatters/pint.lua
---@source https://github.com/laravel/pint

--- Laravel Pint — opinionated PHP formatting for the buffer.
---
--- Plain-language version: Pint is Laravel's PHP formatter. The adapter
--- copies the buffer to a private tempfile and runs the project's own
--- `vendor/bin/pint` on that copy
--- (the `--` keeps the path from being parsed as a flag). Pint's style
--- profile always comes from the project: `pint.json` is discovered from
--- the project root (see root_markers), and only when no config exists does
--- Pint fall back to its built-in Laravel preset. No extra flags are passed
--- because the project's own config is the pinned profile.
---@module 'config.lang.php.formatters.pint'

-- Requires the native formatters/init.lua supplied earlier, no plugin.
-- CLI reference: Laravel Pint v1.33.0 (https://github.com/laravel/pint);
-- the `--version` output shape (`Pint 1.33.0`, exit 0) was verified
-- against the official pint.phar.
--
-- Executable candidates are project-local only. The runner resolves
-- candidates with executable() from the editor's own cwd and has no
-- identity check, so a bare PATH `pint` is deliberately NOT a
-- candidate: on this machine /usr/bin/pint is an unrelated Go tool
-- (the Prometheus rule linter) and must never run as the PHP fixer.
-- `vendor/bin/pint` lands when the editor is opened at the project
-- root; anywhere else the runner reports this stage unavailable
-- instead of running the wrong tool. The :Pint command in
-- config.lang.php.init resolves the same project binary from the
-- buffer's project root, and additionally accepts a PATH pint whose
-- `--version` output proves it is Laravel Pint.
--
---@param context FormatterContext
---@return string[]
local function arguments(context)
	local tempfile = context.tempfile
	if not tempfile or tempfile == '' then
		error('pint requires a private tempfile from the native formatter runner')
	end

	local args = {}
	args[#args + 1] = '--'
	args[#args + 1] = tempfile
	return args
end

---@param context FormatterContext
---@return string
local function working_directory(context)
	return context.root
end

---@type FormatterSpec
return {
	allow_empty = false,
	args = arguments,
	automatic = true,
	cmd = { 'vendor/bin/pint' },
	cwd = working_directory,
	decode = nil,
	env = {
		NO_COLOR = '1',
	},
	exit_codes = { 0 },
	extension = 'php',
	mode = 'tempfile',
	output = 'file',
	pre_transform = nil,
	root_markers = {
		'pint.json',
		'composer.json',
		'.git',
	},
}
