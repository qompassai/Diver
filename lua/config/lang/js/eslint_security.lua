-- /qompassai/Diver/lua/config/lang/js/eslint_security.lua
-- Qompass AI Diver Js ESLint Security Fragment
---@module 'config.lang.js.eslint_security'
--
-- The security-lint fragment for the js/ts family: eslint-plugin-
-- security and eslint-plugin-no-unsanitized, as one ESLint flat-
-- config fragment (data, in the same shape as the jsx/tsx react
-- fragments). It extends the family's existing eslint entry — the
-- linter name list and the eslint spec stay the parent's; this
-- fragment only adds rule sets, for every family filetype. The
-- jsx/tsx suites re-export it; they do not copy it.
--
-- Rule choice: the security plugin's recommended set, kept whole
-- (a partial pick would silently drop classes the plugin exists to
-- catch), plus both no-unsanitized rules — that plugin's whole
-- surface — which guard the DOM sinks (innerHTML and friends) that
-- React code reaches through refs and dangerouslySetInnerHTML.
-- Semgrep/CodeQL-class tooling is NOT part of this fragment: the
-- tree carries no per-language Semgrep pattern, and its CodeQL
-- surface (lsp/codeql_ls.lua) serves the ql language itself, not
-- other languages' files. Named finding, Batch R record.

local M = {}

---@type string[] family filetypes this fragment applies to
M.filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' }

---The flat-config fragment: plugins + rules only.
---@return table fragment flat-config fragment (data, not a linter spec)
function M.fragment()
	return {
		files = { '**/*.js', '**/*.jsx', '**/*.ts', '**/*.tsx' },
		plugins = { 'no-unsanitized', 'security' },
		rules = {
			['no-unsanitized/method'] = 'error',
			['no-unsanitized/property'] = 'error',
			['security/detect-buffer-noassert'] = 'error',
			['security/detect-child-process'] = 'error',
			['security/detect-disable-mustache-escape'] = 'error',
			['security/detect-eval-with-expression'] = 'error',
			['security/detect-new-buffer'] = 'error',
			['security/detect-no-csrf-before-method-override'] = 'error',
			['security/detect-non-literal-fs-filename'] = 'error',
			['security/detect-non-literal-regexp'] = 'error',
			['security/detect-non-literal-require'] = 'error',
			['security/detect-object-injection'] = 'error',
			['security/detect-possible-timing-attacks'] = 'error',
			['security/detect-pseudoRandomBytes'] = 'error',
			['security/detect-unsafe-regex'] = 'error',
		},
	}
end

return M
