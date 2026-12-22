-- /qompassai/Diver/lua/config/lang/jinja/formatters/djlint.lua
-- Qompass AI Diver Formatters Djlint
-- ~/.config/nvim/lua/config/lang/jinja/formatters/djlint.lua
-- Native djlint Formatter Spec — Neovim 0.13+ / LuaJIT
---@module 'config.lang.jinja.formatters.djlint'
---@source https://github.com/djlint/djlint/blob/HEAD/docs/src/docs/getting-started.md
---
--- djlint tidies HTML templates (Django, Jinja, Nunjucks,
--- Handlebars). The `-` tells it "your template is coming through the
--- pipe, not from a file", and `--reformat` says "hand back only the
--- pretty code, no chatter". When the buffer was opened from a real
--- file we also pass its name with `--stdin-filename`, so djlint can
--- apply per-file rules exactly as if it had read the file itself.

---@param context FormatterContext
---@return string[]
local function build_args(context)
	local args = { '-', '--reformat' }
	if context.filename ~= '' then
		args[#args + 1] = '--stdin-filename'
		args[#args + 1] = context.filename
	end
	return args
end

---@type FormatterSpec
return {
	cmd = 'djlint',
	args = build_args,
	mode = 'stdin',
	output = 'stdout',
	root_markers = { '.git' },
	env = { NO_COLOR = '1' },
	exit_codes = { 0 },
	automatic = true,
	allow_empty = false,
	extension = 'html',
}
