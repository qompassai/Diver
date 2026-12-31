-- /qompassai/Diver/tests/busted/unit/lang_js_family_spec.lua
-- Qompass AI Diver Js Family Slots Spec (Batch R additions)
-- Pins three family slots in config.lang.js: the neotest Jest/Vitest
-- adapters (silent absence), the :NpmOsvScan package-boundary
-- command (silent absence), and the ESLint security fragment owned
-- by config.lang.js.eslint_security.

-- Extend the minimal _G.vim stub before loading config.lang.js: its
-- buf_command helper installs autocmds and scans existing buffers.
local buf_commands = {}
local jobstarts = 0
local filetype_autocmds = {}
_G.vim.api.nvim_create_autocmd = function(event, opts)
	if event == 'FileType' and type(opts) == 'table' and type(opts.callback) == 'function' then
		filetype_autocmds[#filetype_autocmds + 1] = opts
	end
	return #filetype_autocmds
end
_G.vim.api.nvim_create_augroup = function()
	return 1
end
_G.vim.api.nvim_list_bufs = function()
	return {}
end
_G.vim.api.nvim_buf_create_user_command = function(_, name, fn, _)
	buf_commands[name] = fn
end
_G.vim.tbl_contains = function(list, value)
	for _, item in ipairs(list) do
		if item == value then
			return true
		end
	end
	return false
end
_G.vim.log = { levels = { ERROR = 4, INFO = 2, WARN = 3 } }
_G.vim.notify = function() end
_G.vim.fn.jobstart = function()
	jobstarts = jobstarts + 1
	return 1
end
_G.vim.fn.expand = function()
	return '/proj/src/App.jsx'
end
_G.vim.fs = {
	find = function()
		return {}
	end,
	dirname = function(path)
		return path
	end,
	joinpath = function(...)
		return table.concat({ ... }, '/')
	end,
	normalize = function(path)
		return path
	end,
}
package.loaded['config.lang.modernize'] = { buffer = function() end }
package.loaded['config.core.dap.utils'] = { pick_process = function() end }

local js = require('config.lang.js')

-- Drive the captured FileType autocmds the way Neovim would for a
-- javascript buffer, so buf_command's registration path executes.
for _, autocmd in ipairs(filetype_autocmds) do
	if _G.vim.tbl_contains(autocmd.pattern, 'javascript') then
		autocmd.callback({ buf = 1, event = 'FileType', match = 'javascript' })
	end
end

describe('lang.js neotest slot', function()
	it('returns nil silently when no adapter plugin is installed', function()
		assert.is_nil(js.js_neotest({}))
		local result = js.setup_javascript({})
		assert.is_table(result)
		assert.is_nil(result.neotest)
	end)

	it('returns only the adapters that load, in jest-then-vitest order', function()
		package.loaded['neotest-jest'] = function(_)
			return { name = 'jest' }
		end
		package.loaded['neotest-vitest'] = function(_)
			return { name = 'vitest' }
		end
		local adapters = js.js_neotest({})
		assert.are.equal(2, #adapters)
		assert.are.equal('jest', adapters[1].name)
		assert.are.equal('vitest', adapters[2].name)
		package.loaded['neotest-jest'] = nil
		package.loaded['neotest-vitest'] = nil
	end)
end)

describe('lang.js osv-scan slot', function()
	it('registers :NpmOsvScan as a buffer-local command for the family', function()
		assert.is_function(buf_commands['NpmOsvScan'])
	end)

	it('does nothing at all when osv-scanner is absent (silent absence)', function()
		-- The helpers stub's vim.fn.executable returns 0.
		local before = jobstarts
		buf_commands['NpmOsvScan']({ bang = false })
		assert.are.equal(before, jobstarts)
	end)
end)

describe('lang.js eslint security fragment', function()
	local security = require('config.lang.js.eslint_security')

	it('covers all four family filetypes', function()
		assert.are.same(
			{ 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
			security.filetypes
		)
	end)

	it('carries only security and no-unsanitized rules', function()
		local fragment = security.fragment()
		assert.are.same({ 'no-unsanitized', 'security' }, fragment.plugins)
		for rule, severity in pairs(fragment.rules) do
			assert.is_true(
				rule:match('^security/') ~= nil or rule:match('^no%-unsanitized/') ~= nil,
				'foreign rule: ' .. rule
			)
			assert.are.equal('error', severity)
		end
		assert.are.equal('error', fragment.rules['security/detect-object-injection'])
		assert.are.equal('error', fragment.rules['no-unsanitized/property'])
	end)
end)
