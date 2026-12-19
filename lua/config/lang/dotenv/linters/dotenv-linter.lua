-- /qompassai/Diver/lua/config/lang/dotenv/linters/dotenv-linter.lua
-- Qompass AI Diver Dotenv Linter
-- /qompassai/lua/config/lang/dotenv/linters/dotenv-linter.lua
---@module 'config.lang.dotenv.linters.dotenv-linter'
return {
	append_fname = true,
	args = function()
		return {}
	end,
	cmd = 'dotenv-linter',
	errorformat = {
		'%f:%l %m',
		'%f:%l:%c %m',
		'%-G%.%#',
	},
	ignore_exitcode = true,
	name = 'dotenv-linter',
	stdin = false,
	stream = 'stdout',
} --[[@as vim.lint.Config]]
