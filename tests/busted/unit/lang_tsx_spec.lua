-- /qompassai/Diver/tests/busted/unit/lang_tsx_spec.lua
-- Qompass AI Diver Tsx Lang Spec
-- Pins the tsx suite's contract: it extends config.lang.js and
-- config.lang.ts, its React lint answer is a rules-only ESLint
-- fragment, its one DAP addition is the React Native Metro attach,
-- and it extends (never copies) the parent's MCP SDK facet.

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

package.loaded['config.lang.js'] = { setup_typescript = function()
	return {}
end }
local dap_fake = { configurations = { typescriptreact = {} } }
package.loaded['config.core.dap'] = dap_fake

local tsx = require('config.lang.tsx')

describe('lang.tsx validation', function()
	it('serves typescriptreact and extends js and ts', function()
		assert.are.equal('typescriptreact', tsx.filetype)
		assert.are.same({ 'js', 'ts' }, tsx.parents)
		assert.are.equal('tsx', tsx.treesitter_lang())
	end)

	it('setup registers the tsx grammar exactly once', function()
		assert.is_true(tsx.setup())
		assert.is_true(tsx.setup())
		assert.are.equal(1, #registered)
		assert.are.same({ lang = 'tsx', filetype = 'typescriptreact' }, registered[1])
	end)

	it('tsconfig follows react.dev: lib dom plus the automatic runtime', function()
		local cfg = tsx.tsconfig().compilerOptions
		assert.are.equal('react-jsx', cfg.jsx)
		assert.are.equal('react', cfg.jsxImportSource)
		assert.are.equal(true, cfg.strict)
		local has_dom = false
		for _, lib in ipairs(cfg.lib) do
			if lib == 'DOM' then
				has_dom = true
			end
		end
		assert.is_true(has_dom)
	end)

	it('react native tsconfig extends the RN base with jsx react-native', function()
		local cfg = tsx.react_native_tsconfig()
		assert.are.equal('@react-native/typescript-config', cfg.extends)
		assert.are.equal('react-native', cfg.compilerOptions.jsx)
		assert.are.equal(true, cfg.compilerOptions.noEmit)
	end)

	it('eslint fragment adds only react and react-hooks rules', function()
		local fragment = tsx.eslint_react_fragment()
		assert.are.same({ '**/*.tsx' }, fragment.files)
		for rule, _ in pairs(fragment.rules) do
			assert.is_true(rule:match('^react') ~= nil, 'non-react rule: ' .. rule)
		end
		assert.are.equal('error', fragment.rules['react-hooks/rules-of-hooks'])
		assert.are.equal('off', fragment.rules['react/prop-types'])
	end)

	it('setup appends the RN attach to the parent dap list, never replaces it', function()
		assert.are.equal(1, #dap_fake.configurations.typescriptreact)
		assert.are.equal('React Native: attach to Metro', dap_fake.configurations.typescriptreact[1].name)
	end)

	it('dap additions are exactly the React Native Metro attach', function()
		local configurations = tsx.dap_configurations()
		assert.are.equal(1, #configurations)
		local configuration = configurations[1]
		assert.are.equal('attach', configuration.request)
		assert.are.equal(8081, configuration.port)
		assert.are.equal('localhost', configuration.address)
	end)

	it('claims no format or lint slice (parent js slices serve the filetype)', function()
		local by_ft = require('config.lang.js.lint')
		assert.is_table(by_ft.typescriptreact)
		local format_by_ft = require('config.lang.js.format')
		assert.is_table(format_by_ft.typescriptreact)
	end)
end)

describe('lang.tsx security fragment', function()
	it('re-exports the parent fragment, byte for byte', function()
		local parent = require('config.lang.js.eslint_security').fragment()
		assert.are.same(parent, tsx.eslint_security_fragment())
	end)
end)

describe('lang.tsx mcp sdk facet', function()
	it('extends the ts facet: same packages, snippets and dap shapes', function()
		local facet = tsx.mcp_sdk()
		local parent = require('config.lang.ts.mcp_sdk')
		assert.are.same(parent.packages(), facet.packages())
		assert.are.same(parent.snippets(), facet.snippets())
		assert.are.same(parent.dap_configurations(), facet.dap_configurations())
	end)

	it('adds only the MCP Apps UI-resource shape on top', function()
		local app = tsx.mcp_sdk().mcp_app
		assert.are.equal('text/html;profile=mcp-app', app.mime_type)
		assert.are.equal('ui://', app.resource_uri_prefix)
		assert.are.equal('_meta.ui.resourceUri', app.tool_meta_key)
	end)
end)
