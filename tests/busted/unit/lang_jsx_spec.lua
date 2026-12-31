-- /qompassai/Diver/tests/busted/unit/lang_jsx_spec.lua
-- Qompass AI Diver Jsx Lang Spec
-- Pins the jsx suite's contract: it extends config.lang.js (parent
-- loaded by setup, treesitter registered to the tsx grammar), its
-- React lint answer is a rules-only ESLint fragment for the parent's
-- eslint entry, and it claims no format/lint slice of its own.

-- Extend the minimal _G.vim stub before loading the module under test.
local registered = {}
_G.vim.treesitter = {
	language = {
		register = function(lang, filetype)
			registered[#registered + 1] = { lang = lang, filetype = filetype }
		end,
	},
}
_G.vim.log = { levels = { ERROR = 4, WARN = 3 } }
_G.vim.notify = function() end

local parent_loads = 0
package.loaded['config.lang.js'] = {
	setup_javascript = function()
		parent_loads = parent_loads + 1
		return {}
	end,
}

local jsx = require('config.lang.jsx')

describe('lang.jsx validation', function()
	it('serves javascriptreact and extends js', function()
		assert.are.equal('javascriptreact', jsx.filetype)
		assert.are.equal('js', jsx.parent)
		assert.are.equal('tsx', jsx.treesitter_lang())
	end)

	it('setup loads the parent once and registers the tsx grammar', function()
		assert.is_true(jsx.setup())
		assert.is_true(jsx.setup())
		assert.are.equal(1, parent_loads)
		assert.are.equal(1, #registered)
		assert.are.same({ lang = 'tsx', filetype = 'javascriptreact' }, registered[1])
	end)

	it('jsconfig uses the automatic runtime with react as import source', function()
		local cfg = jsx.jsconfig().compilerOptions
		assert.are.equal('react-jsx', cfg.jsx)
		assert.are.equal('react', cfg.jsxImportSource)
	end)

	it('eslint fragment adds only react and react-hooks rules', function()
		local fragment = jsx.eslint_react_fragment()
		assert.are.same({ '**/*.jsx' }, fragment.files)
		assert.are.same({ 'react', 'react-hooks' }, fragment.plugins)
		for rule, _ in pairs(fragment.rules) do
			assert.is_true(rule:match('^react') ~= nil, 'non-react rule: ' .. rule)
		end
		assert.are.equal('error', fragment.rules['react-hooks/rules-of-hooks'])
		assert.are.equal('off', fragment.rules['react/react-in-jsx-scope'])
	end)

	it('claims no format or lint slice (parent js slices serve the filetype)', function()
		assert.is_nil(package.loaded['config.lang.jsx.format'])
		assert.is_nil(package.loaded['config.lang.jsx.lint'])
		local by_ft = require('config.lang.js.lint')
		local names = by_ft.javascriptreact
		assert.is_table(names)
		local found = false
		for _, name in ipairs(names) do
			if name == 'eslint' then
				found = true
			end
		end
		assert.is_true(found)
	end)
end)

describe('lang.jsx security fragment', function()
	it('re-exports the parent fragment, byte for byte', function()
		local parent = require('config.lang.js.eslint_security').fragment()
		assert.are.same(parent, jsx.eslint_security_fragment())
	end)
end)

describe('lang.jsx adversarial', function()
	it('fragment rules never duplicate a parent linter name as a rule', function()
		local by_ft = require('config.lang.js.lint')
		for rule, _ in pairs(jsx.eslint_react_fragment().rules) do
			for _, name in ipairs(by_ft.javascriptreact) do
				assert.are_not.equal(name, rule)
			end
		end
	end)
end)
