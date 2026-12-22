-- /qompassai/Diver/lua/config/lang/html/linters/html_validate.lua
-- Qompass AI Diver HTML Validate
-- /qompassai/lua/config/lang/html/linters/html_validate.lua
---@module 'config.lang.html.linters.html_validate'
return {
	append_fname = true,
	args = function()
		return {
			'--formatter',
			'checkstyle',
		}
	end,
	cmd = 'html-validate',
	errorformat = {
		'%f:%l:%c: %m',
		'%f:%l: %m',
		'%-G%.%#',
	},
	ignore_exitcode = true,
	name = 'html-validate',
	stdin = false,
	stream = 'stdout',
} --[[@as vim.lint.Config]]
