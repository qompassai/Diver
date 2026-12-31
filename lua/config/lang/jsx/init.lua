-- /qompassai/Diver/lua/config/lang/jsx/init.lua
-- Qompass AI Diver Jsx Lang Config
---@module 'config.lang.jsx'
--
-- JavaScript React: the javascriptreact filetype. This suite EXTENDS
-- config.lang.js; it does not copy it. Format and lint stay served by
-- the parent's slices (config.lang.js.format / config.lang.js.lint
-- claim javascriptreact, and the runners assert one claim per
-- filetype), so this dir has no format.lua and no lint.lua. The
-- React-specific lint answer is the ESLint flat-config fragment in
-- M.eslint_react_fragment(): rules for the parent's existing eslint
-- entry, not a second linter. LSP stays in lsp/ts_ls.lua and
-- lsp/eslint_ls.lua, which already list javascriptreact; what this
-- suite adds for the language server is the tsconfig/jsconfig shape
-- in M.jsconfig(). DAP stays the parent's (config.lang.js
-- javascript_dap already assigns node + Chrome configs to
-- javascriptreact). Snippets: no per-lang snippet home exists in the
-- tree, so there is no snippet slot here. MCP SDK facet: none —
-- MCP server authoring is TypeScript work, so the facet lives in
-- config.lang.ts and is extended by config.lang.tsx; plain
-- JavaScript React has no SDK slot of its own.
--
-- Sources: TypeScript Handbook, JSX (modes react-jsx / react-jsxdev /
-- preserve / react-native, jsxImportSource) via
-- typescriptlang.org/docs/handbook/react.html; react.dev/learn/
-- typescript (props / hooks / event typing the tooling must support).

local M = {}

---@type string the filetype this suite serves
M.filetype = 'javascriptreact'

---@type string the parent lang dir this suite extends
M.parent = 'js'

local setup_done = false

---The jsconfig shape a JavaScript React project is checked against.
---jsx = 'react-jsx' is the automatic runtime: no React import is
---needed in scope, and jsxImportSource names where the runtime and
---its JSX namespace come from (TS Handbook, JSX: the JSX namespace
---for react-jsx lives in `${jsxImportSource}/jsx-runtime`).
---@return table cfg jsconfig-shaped table (compilerOptions only)
function M.jsconfig()
	return {
		compilerOptions = {
			checkJs = false,
			jsx = 'react-jsx',
			jsxImportSource = 'react',
			lib = { 'DOM', 'DOM.Iterable', 'ESNext' },
			module = 'ESNext',
			moduleResolution = 'bundler',
			target = 'ES2020',
		},
	}
end

---React-specific ESLint flat-config fragment for javascriptreact.
---Extends the parent's eslint linter: the fragment only adds the
---react and react-hooks rule sets. react/react-in-jsx-scope is off
---because the automatic runtime (jsx = 'react-jsx', above) does not
---require React in scope; react/prop-types is off because prop
---checking belongs to the type layer, not a runtime lint.
---@return table fragment flat-config fragment (data, not a linter spec)
function M.eslint_react_fragment()
	return {
		files = { '**/*.jsx' },
		plugins = { 'react', 'react-hooks' },
		rules = {
			['react-hooks/exhaustive-deps'] = 'warn',
			['react-hooks/rules-of-hooks'] = 'error',
			['react/jsx-key'] = 'error',
			['react/jsx-uses-vars'] = 'error',
			['react/prop-types'] = 'off',
			['react/react-in-jsx-scope'] = 'off',
		},
		settings = { react = { version = 'detect' } },
	}
end

---The family's security-lint fragment (eslint-plugin-security +
---eslint-plugin-no-unsanitized), owned by the parent js config in
---config.lang.js.eslint_security and re-exported here, not copied.
---@return table fragment flat-config fragment (data)
function M.eslint_security_fragment()
	return require('config.lang.js.eslint_security').fragment()
end

---Treesitter language for this filetype: the tsx grammar carries JSX
---(core.tree already installs the tsx parser; no registration for
---javascriptreact exists in the tree).
---@return string lang treesitter language name
function M.treesitter_lang()
	return 'tsx'
end

---Set up the jsx suite: load the parent js suite, then register the
---treesitter language. Idempotent; parent failure is reported, never
---hidden, and does not block the treesitter registration.
---@return boolean ok true when the parent suite loaded
function M.setup()
	if setup_done then
		return true
	end
	setup_done = true
	local ok, mod = pcall(require, 'config.lang.js')
	if not ok then
		vim.notify(('diver: jsx parent js failed to load: %s'):format(mod), vim.log.levels.ERROR)
	elseif type(mod) == 'table' and type(mod.setup_javascript) == 'function' then
		local setup_ok, setup_err = pcall(mod.setup_javascript, {})
		if not setup_ok then
			vim.notify(('diver: jsx parent setup failed: %s'):format(setup_err), vim.log.levels.ERROR)
			ok = false
		end
	end
	local ts_ok, ts_err = pcall(vim.treesitter.language.register, 'tsx', 'javascriptreact')
	if not ts_ok then
		vim.notify(('diver: jsx treesitter register failed: %s'):format(ts_err), vim.log.levels.WARN)
	end
	return ok
end

return M
