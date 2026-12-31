-- /qompassai/Diver/lua/config/lang/tsx/init.lua
-- Qompass AI Diver Tsx Lang Config
---@module 'config.lang.tsx'
--
-- TypeScript React: the typescriptreact filetype. This suite EXTENDS
-- config.lang.js (suite + DAP) and config.lang.ts (ts_cfg / SCIP); it
-- does not copy either. Format and lint stay served by the parent's
-- slices (config.lang.js.format / config.lang.js.lint claim
-- typescriptreact, and the runners assert one claim per filetype),
-- so this dir has no format.lua and no lint.lua. The React-specific
-- lint answer is the ESLint flat-config fragment in
-- M.eslint_react_fragment(): rules for the parent's existing eslint
-- entry, not a second linter. LSP stays in lsp/ts_ls.lua and
-- lsp/eslint_ls.lua, which already list typescriptreact; what this
-- suite adds for the language server is the tsconfig shapes in
-- M.tsconfig() and M.react_native_tsconfig(). Snippets: no per-lang
-- snippet home exists in the tree, so there is no snippet slot here.
--
-- Sources: TypeScript Handbook, JSX (modes react-jsx / react-jsxdev /
-- preserve / react-native, jsxImportSource) via
-- typescriptlang.org/docs/handbook/react.html; react.dev/learn/
-- typescript (.tsx extension for JSX files, props / hooks / event
-- typing, lib dom + a valid jsx mode); reactnative.dev/docs/
-- typescript (extends @react-native/typescript-config, .jsx files
-- are JavaScript and are not typechecked, tsc is for type checking
-- only because Babel transforms sources when bundling).

local M = {}

---@type string the filetype this suite serves
M.filetype = 'typescriptreact'

---@type string[] the parent lang dirs this suite extends
M.parents = { 'js', 'ts' }

local setup_done = false

---The tsconfig shape a TypeScript React project is checked against.
---react.dev/learn/typescript requires lib dom and a valid jsx mode;
---'react-jsx' is the automatic runtime, so jsxImportSource = 'react'
---names the package whose jsx-runtime exports the JSX namespace
---(TS Handbook, JSX). Files containing JSX use the .tsx extension.
---@return table cfg tsconfig-shaped table (compilerOptions only)
function M.tsconfig()
	return {
		compilerOptions = {
			jsx = 'react-jsx',
			jsxImportSource = 'react',
			lib = { 'DOM', 'DOM.Iterable', 'ESNext' },
			module = 'ESNext',
			moduleResolution = 'bundler',
			noEmit = true,
			strict = true,
			target = 'ES2020',
		},
	}
end

---The React Native tsconfig shape (reactnative.dev/docs/typescript):
---the project config extends @react-native/typescript-config. The
---jsx mode for that base is 'react-native' (TS Handbook, JSX: like
---preserve, it keeps JSX for the bundler transform and emits .js),
---which matches the docs' rule that Babel, not tsc, transforms
---sources when bundling; tsc runs for type checking only.
---@return table cfg tsconfig-shaped table with extends
function M.react_native_tsconfig()
	return {
		compilerOptions = {
			jsx = 'react-native',
			noEmit = true,
		},
		extends = '@react-native/typescript-config',
	}
end

---React-specific ESLint flat-config fragment for typescriptreact.
---Extends the parent's eslint linter: the fragment only adds the
---react and react-hooks rule sets. react/react-in-jsx-scope is off
---because the automatic runtime (jsx = 'react-jsx', above) does not
---require React in scope; react/prop-types is off because props are
---typed in TypeScript (react.dev/learn/typescript: props are an
---object type given as interface or type), not checked at runtime.
---@return table fragment flat-config fragment (data, not a linter spec)
function M.eslint_react_fragment()
	return {
		files = { '**/*.tsx' },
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

---React Native DAP configuration: attach to the Metro bundler /
---Hermes debugger on its default port. This is the one DAP shape
---with no parent equivalent (the parent's node + Chrome configs for
---typescriptreact come from config.lang.js typescript_dap); setup()
---appends it to the parent's list, never replaces it.
---@return table[] configurations one attach configuration
function M.dap_configurations()
	return {
		{
			address = 'localhost',
			localRoot = '${workspaceFolder}',
			name = 'React Native: attach to Metro',
			port = 8081,
			remoteRoot = '${workspaceFolder}',
			request = 'attach',
			sourceMaps = true,
			type = 'pwa-node',
		},
	}
end

---The MCP TypeScript SDK facet, extended from the TypeScript
---parent (config.lang.ts.mcp_sdk — the facet lives there because
---MCP server authoring is plain TS). The React-facing addition is
---the MCP Apps UI-resource shape: a tool linked to a ui:// resource
---served as text/html;profile=mcp-app, the link carried on the tool
---result's _meta under the ui.resourceUri key.
---@return table facet parent facet plus the MCP Apps UI shape
function M.mcp_sdk()
	local facet = require('config.lang.ts.mcp_sdk')
	return {
		dap_configurations = facet.dap_configurations,
		mcp_app = {
			mime_type = 'text/html;profile=mcp-app',
			resource_uri_prefix = 'ui://',
			tool_meta_key = '_meta.ui.resourceUri',
		},
		packages = facet.packages,
		snippets = facet.snippets,
		specifiers = facet.specifiers,
	}
end

---Treesitter language for this filetype: the tsx grammar.
---@return string lang treesitter language name
function M.treesitter_lang()
	return 'tsx'
end

---Set up the tsx suite: load the parent js suite, register the
---treesitter language, and append the React Native DAP configuration
---to the parent's typescriptreact list when the DAP core is present.
---Idempotent; a missing DAP core is a skip, not an error.
---@return boolean ok true when the parent suite loaded
function M.setup()
	if setup_done then
		return true
	end
	setup_done = true
	local ok, mod = pcall(require, 'config.lang.js')
	if not ok then
		vim.notify(('diver: tsx parent js failed to load: %s'):format(mod), vim.log.levels.ERROR)
	elseif type(mod) == 'table' and type(mod.setup_typescript) == 'function' then
		local setup_ok, setup_err = pcall(mod.setup_typescript, {})
		if not setup_ok then
			vim.notify(('diver: tsx parent setup failed: %s'):format(setup_err), vim.log.levels.ERROR)
			ok = false
		end
	end
	local ts_ok, ts_err = pcall(vim.treesitter.language.register, 'tsx', 'typescriptreact')
	if not ts_ok then
		vim.notify(('diver: tsx treesitter register failed: %s'):format(ts_err), vim.log.levels.WARN)
	end
	local dap_ok, dap = pcall(require, 'config.core.dap')
	if dap_ok and type(dap) == 'table' and type(dap.configurations) == 'table' then
		local list = dap.configurations.typescriptreact
		if type(list) == 'table' then
			for _, configuration in ipairs(M.dap_configurations()) do
				list[#list + 1] = configuration
			end
		else
			dap.configurations.typescriptreact = M.dap_configurations()
		end
	end
	return ok
end

return M
