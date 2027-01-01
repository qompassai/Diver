-- /qompassai/Diver/tests/busted/unit/lang_blood_spec.lua
-- Qompass AI Diver Blood Language Support Spec
-- tests/busted/unit/lang_blood_spec.lua
-- Plain-language version: Diver's Blood support has two pieces with
-- real logic. The indent engine (config.lang.blood.indent, adapted
-- from anomalyco/blood editors/nvim, MIT) decides each line's indent
-- from the lines above it alone, so it works in unfinished code and
-- needs no parser; these specs pin its answers on fixtures whose
-- correct indents are known by construction, including the -1
-- "leave this line as written" answer for lines that start inside a
-- string. The LSP config (lsp/blood_ls.lua) carries the root logic:
-- workspace.blood before package.blood before .git, and the guard
-- that a missing `blood` executable means no start and no error.
-- These specs pin that contract against a scripted vim surface.
-- The wiring agreements (filetype table, enable list, parser list,
-- coverage manifest) are not busted-shaped; they are pinned by
-- scripts/check_registries.lua in a booted editor and by the live
-- toolchain verification recorded with the change.
-- Success: the engine keeps producing these indents and the root
-- logic keeps this order; a failure after an upstream sync is the
-- signal to re-measure the adaptation, not to edit the spec blindly.

-- Scripted vim surface. One fake buffer's lines are served to the
-- engine; the buffer id changes per fixture because the engine keeps
-- per-buffer state keyed by it (its on_lines invalidation is stubbed
-- away, so a fresh id is the isolation).
local buffer_lines = {}
local current_buf = 0
local executable_flag = 1
local root_map = {}
local notifications = {}

_G.vim.api = _G.vim.api or {}
_G.vim.api.nvim_get_current_buf = function()
	return current_buf
end
_G.vim.api.nvim_buf_get_lines = function(_, first, last, _)
	local out = {}
	local stop = last == -1 and #buffer_lines or last
	for i = first + 1, stop do
		out[#out + 1] = buffer_lines[i]
	end
	return out
end
_G.vim.api.nvim_buf_attach = function()
	return true
end
_G.vim.api.nvim_buf_is_valid = function(_)
	return true
end
_G.vim.api.nvim_buf_get_name = function(_)
	return '/proj/src/main.blood'
end

_G.vim.fn = _G.vim.fn or {}
_G.vim.fn.indent = function(lnum)
	local line = buffer_lines[lnum] or ''
	return #(line:match('^ *') or '')
end
_G.vim.fn.shiftwidth = function()
	return 4
end
_G.vim.fn.executable = function(_)
	return executable_flag
end

_G.vim.fs = {
	root = function(_, marker)
		return root_map[marker]
	end,
}
_G.vim.log = { levels = { INFO = 2, WARN = 3, ERROR = 4 } }
_G.vim.notify_once = function(message)
	notifications[#notifications + 1] = message
	return true
end
_G.vim.schedule = function(callback)
	callback()
end
_G.vim.trim = _G.vim.trim or function(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

local bo_store = {}
_G.vim.bo = setmetatable({}, {
	__index = function(_, key)
		if type(key) == 'number' then
			if bo_store[key] == nil then
				bo_store[key] = {}
			end
			return bo_store[key]
		end
		return bo_store[key]
	end,
	__newindex = function(_, key, value)
		bo_store[key] = value
	end,
})

local indent = require('config.lang.blood.indent')

---@param lines string[]
---@return integer bufnr the fresh buffer id serving these lines
local function load_fixture(lines)
	buffer_lines = lines
	current_buf = current_buf + 1
	return current_buf
end

describe('lang.blood indent validation', function()
	it('indents nested blocks one step per open bracket', function()
		load_fixture({
			'pub fn main() -> u8 {',
			'    let x = 1',
			'    if x > 0 {',
			'        see(x)',
			'    }',
			'    0',
			'}',
		})
		assert.are.equal(0, indent.get(1))
		assert.are.equal(4, indent.get(2))
		assert.are.equal(4, indent.get(3))
		assert.are.equal(8, indent.get(4))
		assert.are.equal(4, indent.get(5))
		assert.are.equal(4, indent.get(6))
		assert.are.equal(0, indent.get(7))
	end)

	it('continues a statement after a value operator one extra step in', function()
		load_fixture({
			'pub fn f() -> u8 {',
			'    let a =',
			'        compute()',
			'    a',
			'}',
		})
		assert.are.equal(8, indent.get(3))
		assert.are.equal(4, indent.get(4))
	end)

	it('lines up a leading .method with the continuation step', function()
		load_fixture({
			'pub fn f() {',
			'    let v = xs',
			'        .len()',
			'}',
		})
		assert.are.equal(8, indent.get(3))
		assert.are.equal(0, indent.get(4))
	end)

	it('leaves lines that start inside a block string as written (-1)', function()
		load_fixture({
			'pub fn f() {',
			'    let s = """',
			'        kept as written',
			'    """',
			'}',
		})
		assert.are.equal(-1, indent.get(3))
		assert.are.equal(-1, indent.get(4))
		assert.are.equal(0, indent.get(5))
	end)

	it('pins the join and clause tables the indent keys are built from', function()
		assert.are.equal('value', indent.joins['='])
		assert.are.equal('value', indent.joins['=>'])
		assert.are.equal('rest', indent.joins['+'])
		assert.are.equal('rest', indent.joins['&&'])
		assert.are.equal('rest', indent.joins['is'])
		for _, word in ipairs({ 'needs', 'fails', 'requires', 'ensures', 'where' }) do
			assert.is_true(indent.clauses[word])
		end
	end)
end)

describe('lang.blood indent adversarial', function()
	it('answers 0 for the first line of an empty buffer without raising', function()
		load_fixture({ '' })
		assert.are.equal(0, indent.get(1))
	end)

	it('answers 0 for an unmatched closing bracket at the top level', function()
		load_fixture({ '}' })
		assert.are.equal(0, indent.get(1))
	end)
end)

describe('lang.blood lsp config', function()
	local config = dofile('lsp/blood_ls.lua')

	local function resolve_with(executable, roots)
		executable_flag = executable
		root_map = roots
		notifications = {}
		local resolved = nil
		config.root_dir(1, function(root)
			resolved = root
		end)
		return resolved
	end

	it('runs `blood lsp` for the blood filetype', function()
		assert.are.same({ 'blood', 'lsp' }, config.cmd)
		assert.are.same({ 'blood' }, config.filetypes)
	end)

	it('prefers the workspace root over the package root', function()
		local root = resolve_with(1, { ['workspace.blood'] = '/ws', ['package.blood'] = '/ws/pkg' })
		assert.are.equal('/ws', root)
	end)

	it('falls back to the package root, then to .git', function()
		assert.are.equal('/pkg', resolve_with(1, { ['package.blood'] = '/pkg', ['.git'] = '/repo' }))
		assert.are.equal('/repo', resolve_with(1, { ['.git'] = '/repo' }))
	end)

	it('resolves nothing outside any project', function()
		assert.is_nil(resolve_with(1, {}))
	end)
end)

describe('lang.blood lsp guard adversarial', function()
	local config = dofile('lsp/blood_ls.lua')

	it('does not resolve a root when the blood executable is missing', function()
		executable_flag = 0
		root_map = { ['workspace.blood'] = '/ws' }
		notifications = {}
		local resolved = 'unset'
		config.root_dir(1, function(root)
			resolved = root
		end)
		assert.are.equal('unset', resolved)
	end)

	it('notes the missing executable once, at INFO, without raising', function()
		executable_flag = 0
		root_map = {}
		notifications = {}
		config.root_dir(1, function() end)
		assert.are.equal(1, #notifications)
		assert.is_true(notifications[1]:find('not on PATH', 1, true) ~= nil)
	end)
end)
