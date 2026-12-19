-- /qompassai/Diver/lua/config/lang/md/linters/mdl.lua
-- Qompass AI Diver MDL
-- /qompassai/lua/config/lang/md/linters/mdl.lua
---@module 'config.lang.md.linters.mdl'
return {
	append_fname = true,
	args = function()
		return {
			'--style',
			'all',
		}
	end,
	cmd = 'mdl',
	errorformat = {
		'%f:%l: %m',
		'%f:%l:%c: %m',
		'%-G%.%#',
	},
	ignore_exitcode = true,
	name = 'mdl',
	stdin = false,
	stream = 'stdout',
} --[[@as vim.lint.Config]]
