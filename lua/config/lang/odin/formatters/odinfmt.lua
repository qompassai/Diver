-- /qompassai/Diver/lua/config/lang/odin/formatters/odinfmt.lua
-- Qompass AI Diver Odin Formatter
-- ~/.config/nvim/lua/config/lang/odin/formatters/odinfmt.lua
---@module 'config.lang.odin.formatters.odinfmt'
---@source https://github.com/DanielGavin/ols

--- Odin formatter — odinfmt, the formatter that ships with OLS.
---
--- Plain-language version: odinfmt is the Odin toolchain's own
--- formatter (DanielGavin/ols releases carry `ols` and `odinfmt` as a
--- matched pair). With `-stdin` it reads source from stdin and writes
--- the formatted source to stdout; unparseable input exits 1 with the
--- parse errors on stderr and nothing on stdout, so a failed format
--- never reaches the buffer. Style comes from the project's
--- odinfmt.json, which odinfmt looks for upward from the working
--- directory — the definition therefore runs it at the project root.
--- The estate install of record is /opt/ols/bin/odinfmt (dev-2026-12,
--- matching ols); an `odinfmt` on PATH is the fallback candidate.

---@param context FormatterContext
---@return string[]
local function arguments(context)
	if context.filetype ~= 'odin' then
		error('odinfmt requires the odin filetype')
	end

	return { '-stdin' }
end

---@param context FormatterContext
---@return string
local function working_directory(context)
	return context.root
end

---@type FormatterSpec
return {
	cmd = { '/opt/ols/bin/odinfmt', 'odinfmt' },
	args = arguments,
	mode = 'stdin',
	output = 'stdout',
	cwd = working_directory,
	root_markers = {
		'odinfmt.json',
		'ols.json',
		'ols.jsonc',
		'.git',
	},
	env = {},
	exit_codes = { 0 },
	automatic = true,
	allow_empty = false,
	extension = 'odin',
	decode = nil,
	pre_transform = nil,
}
