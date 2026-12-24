-- /qompassai/Diver/tests/busted/unit/lang_rattle_spec.lua
-- Qompass AI Diver Rattle Linter Spec
-- tests/busted/unit/lang_rattle_spec.lua
-- Plain-language version: Diver runs rattle (the LibCST-based Python
-- linter) through a JSON adapter. These specs pin the adapter's half
-- of the contract: the exact JSON rattle 3.5.0 prints for a file with
-- known violations, the diagnostic each entry becomes (source, code,
-- severity, position), the argv built for a project with and without
-- its own [tool.rattle], and the adapter's refusal to invent
-- diagnostics out of malformed output. Fixtures are captured from the
-- real binary, not invented; the no-ollama-alias entry below is
-- captured from Diver's own rule (lua/config/lang/rattle/rules/
-- diver_rules.py) run under that binary.
-- Success: rattle keeps meaning what these specs say when rattle
-- changes; a spec failure after a rattle upgrade is the signal to
-- re-measure the tool, not to edit the spec blindly.

local cjson = require('cjson')

-- Extend the minimal _G.vim stub installed by tests.busted.helpers
-- before loading the module under test (precedent: mcp_secrets_spec).
_G.vim.diagnostic = { severity = { ERROR = 1, WARN = 2, INFO = 3, HINT = 4 } }
_G.vim.json = {
	decode = function(text)
		return cjson.decode(text)
	end,
}
_G.vim.trim = function(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end
_G.vim.fs = {
	dirname = function(path)
		local dir = path:match('^(.*)/[^/]*$')
		if dir == nil or dir == '' then
			return '/'
		end
		return dir
	end,
	joinpath = function(...)
		return table.concat({ ... }, '/')
	end,
	normalize = function(path)
		return path
	end,
}
_G.vim.env = {}
_G.vim.fn.stdpath = function(_)
	return '/home/test/.config/nvim'
end
_G.vim.fn.filereadable = function(_)
	return 0
end
_G.vim.fn.readfile = function(_)
	return {}
end

local rattle = require('config.lang.rattle.linters.rattle')
local parse = rattle.parser

local WARN = 2
local ERROR = 1

-- Captured verbatim from `rattle check --json` (rattle 3.5.0) on a
-- fixture whose violations are known: %-formatting on lines 3-4, an
-- `if True:` on line 8, `class Foo(object)` on line 13.
local FINDINGS_JSON = [[
[
  {"path": "bad.py", "rule": "blank-line-after-terminal-control-block", "message": "Add a blank line after this early-exit control-flow block.", "autofixable": true, "start": {"line": 10, "column": 4}, "end": {"line": 10, "column": 15}},
  {"path": "bad.py", "rule": "use-f-string", "message": "Use an f-string instead of `%` formatting or `str.format()`.", "autofixable": true, "start": {"line": 3, "column": 4}, "end": {"line": 3, "column": 24}},
  {"path": "bad.py", "rule": "no-inherit-from-object", "message": "Remove the redundant `object` base class.", "autofixable": true, "start": {"line": 13, "column": 0}, "end": {"line": 14, "column": 8}}
]
]]

-- Captured verbatim for an unparseable file (`def broken(:`).
local ERROR_JSON = [[
[
  {"path": "broken.py", "error": "ParserSyntaxError: Syntax Error @ 1:12.\nparser error: Expected a parameter or the end of the parameter list at byte range 11..12\n\ndef broken(:\n           ^"}
]
]]

local function context()
	return {
		bufnr = 1,
		filename = '/proj/bad.py',
		root = '/proj',
		cwd = '/proj',
		filetype = 'python',
		modified = false,
	}
end

---@param actual string[]
---@param expected string[]
local function assert_argv(actual, expected)
	assert.are.equal(#expected, #actual)
	for i, value in ipairs(expected) do
		assert.are.equal(value, actual[i])
	end
end

describe('lang.rattle validation', function()
	it('parses rule violations into attributed diagnostics', function()
		local diagnostics = parse(FINDINGS_JSON, context())
		assert.are.equal(3, #diagnostics)

		local blank = diagnostics[1]
		assert.are.equal(9, blank.lnum)
		assert.are.equal(4, blank.col)
		assert.are.equal(9, blank.end_lnum)
		assert.are.equal(15, blank.end_col)
		assert.are.equal('blank-line-after-terminal-control-block', blank.code)

		local fstring = diagnostics[2]
		assert.are.equal(2, fstring.lnum)
		assert.are.equal(4, fstring.col)
		assert.are.equal(24, fstring.end_col)
		assert.are.equal('use-f-string', fstring.code)
		assert.are.equal('rattle', fstring.source)
		assert.are.equal(WARN, fstring.severity)

		local inherit = diagnostics[3]
		assert.are.equal(12, inherit.lnum)
		assert.are.equal(0, inherit.col)
		assert.are.equal('no-inherit-from-object', inherit.code)
	end)

	it('parses an estate-rule finding into an attributed diagnostic', function()
		local output = [[
[
  {"path": "bad.py", "rule": "no-ollama-alias", "message": "Do not use the ollama alias 'ollama'; rose is the estate's only serving surface (rose / ROSE_* only).", "autofixable": false, "start": {"line": 3, "column": 7}, "end": {"line": 3, "column": 13}}
]
]]
		local diagnostics = parse(output, context())
		assert.are.equal(1, #diagnostics)
		local diagnostic = diagnostics[1]
		assert.are.equal(2, diagnostic.lnum)
		assert.are.equal(7, diagnostic.col)
		assert.are.equal(2, diagnostic.end_lnum)
		assert.are.equal(13, diagnostic.end_col)
		assert.are.equal('no-ollama-alias', diagnostic.code)
		assert.are.equal('rattle', diagnostic.source)
		assert.are.equal(WARN, diagnostic.severity)
	end)

	it('maps a parse failure to an error diagnostic at the reported position', function()
		local diagnostics = parse(ERROR_JSON, context())
		assert.are.equal(1, #diagnostics)
		local diagnostic = diagnostics[1]
		assert.are.equal(ERROR, diagnostic.severity)
		assert.are.equal('ParserSyntaxError', diagnostic.code)
		assert.are.equal('rattle', diagnostic.source)
		assert.are.equal(0, diagnostic.lnum)
		assert.are.equal(11, diagnostic.col)
	end)

	it('returns no diagnostics for empty output and an empty array', function()
		assert.are.same({}, parse('', context()))
		assert.are.same({}, parse('[]', context()))
	end)

	it('builds the stdin argv with the baseline when the project has no rattle config', function()
		assert_argv(
			rattle.args(context()),
			{ 'check', '--json', '--rules', 'modernization,diver_rules:no-ollama-alias', '-', '/proj/bad.py' }
		)
		assert.are.equal('/home/test/.config/nvim/lua/config/lang/rattle/rules', rattle.env.PYTHONPATH)
		assert.are.equal('rattle', rattle.cmd)
		assert.are.equal(true, rattle.stdin)
		assert.are.equal('stdout', rattle.stream)
		-- Exit 2 (invalid configuration) must NOT be an accepted
		-- outcome: the core runner surfaces it as an error.
		assert.are.same({ 0, 1 }, rattle.exit_codes)
	end)

	it('prepends the rules directory to an inherited PYTHONPATH', function()
		local loaded = package.loaded['config.lang.rattle.linters.rattle']
		package.loaded['config.lang.rattle.linters.rattle'] = nil
		_G.vim.env.PYTHONPATH = '/opt/other'
		local reloaded = require('config.lang.rattle.linters.rattle')
		assert.are.equal('/home/test/.config/nvim/lua/config/lang/rattle/rules:/opt/other', reloaded.env.PYTHONPATH)
		package.loaded['config.lang.rattle.linters.rattle'] = loaded
		_G.vim.env.PYTHONPATH = nil
	end)

	it('omits --rules when an ancestor pyproject carries [tool.rattle]', function()
		local filereadable, readfile = _G.vim.fn.filereadable, _G.vim.fn.readfile
		_G.vim.fn.filereadable = function(path)
			return path == '/proj/pyproject.toml' and 1 or 0
		end
		_G.vim.fn.readfile = function(_)
			return { '[tool.rattle]', 'enable = ["modernization"]' }
		end
		assert_argv(rattle.args(context()), { 'check', '--json', '-', '/proj/bad.py' })
		_G.vim.fn.filereadable, _G.vim.fn.readfile = filereadable, readfile

		local by_ft = require('config.lang.python.lint')
		local found = false
		for _, name in ipairs(by_ft.python) do
			if name == 'rattle' then
				found = true
			end
		end
		assert.is_true(found)
	end)
end)

describe('lang.rattle adversarial', function()
	it('rejects malformed JSON without raising', function()
		assert.are.same({}, parse('not json {', context()))
		assert.are.same({}, parse('[{"rule": ', context()))
	end)

	it('rejects a JSON object where an array belongs', function()
		assert.are.same({}, parse('{"rule": "use-f-string", "message": "x"}', context()))
	end)

	it('skips entries missing a message or a start position, keeps valid siblings', function()
		local output = [[
[
  {"rule": "use-f-string", "start": {"line": 3, "column": 4}},
  {"rule": "use-f-string", "message": "Use an f-string."},
  {"rule": "use-f-string", "message": "Use an f-string.", "start": {"line": 3, "column": 4}, "end": {"line": 3, "column": 24}}
]
]]
		local diagnostics = parse(output, context())
		assert.are.equal(1, #diagnostics)
		assert.are.equal(2, diagnostics[1].lnum)
	end)

	it('clamps an end position that precedes its start', function()
		local output = [[
[
  {"rule": "use-f-string", "message": "Use an f-string.", "start": {"line": 5, "column": 10}, "end": {"line": 5, "column": 2}}
]
]]
		local diagnostics = parse(output, context())
		assert.are.equal(1, #diagnostics)
		assert.are.equal(4, diagnostics[1].lnum)
		assert.are.equal(diagnostics[1].lnum, diagnostics[1].end_lnum)
		assert.is_true(diagnostics[1].end_col >= diagnostics[1].col)
	end)

	it('skips entries with non-integer or out-of-range positions', function()
		local output = [[
[
  {"rule": "a", "message": "x", "start": {"line": 0, "column": 0}},
  {"rule": "b", "message": "x", "start": {"line": 1.5, "column": 0}},
  {"rule": "c", "message": "x", "start": {"line": 2, "column": -1}}
]
]]
		assert.are.same({}, parse(output, context()))
	end)

	it('truncates an over-long message instead of carrying it whole', function()
		local long = string.rep('x', 20000)
		local output = '[ {"rule": "use-f-string", "message": "' .. long .. '", "start": {"line": 1, "column": 0}} ]'
		local diagnostics = parse(output, context())
		assert.are.equal(1, #diagnostics)
		assert.is_true(#diagnostics[1].message <= 16 * 1024 + 3)
		assert.are.equal('…', diagnostics[1].message:sub(-3))
	end)
end)
