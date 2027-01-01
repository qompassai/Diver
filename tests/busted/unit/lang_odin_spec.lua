-- /qompassai/Diver/tests/busted/unit/lang_odin_spec.lua
-- Qompass AI Diver Odin Language Support Spec
-- tests/busted/unit/lang_odin_spec.lua
-- Plain-language version: Diver's Odin support has two pieces with
-- real logic. The LSP config (lsp/o_ls.lua) decides where the `ols`
-- executable comes from (PATH first, the estate install at
-- /opt/ols/bin second), which directory is the project root (the
-- ols.json / ols.jsonc directory, then .git, then the file's own
-- directory), and the guard that a missing `ols` means no start and
-- no error, only one INFO note. The formatter definition
-- (config.lang.odin.formatters.odinfmt) pins how the toolchain's own
-- formatter is driven: stdin in, stdout out, exit 0 only, run at the
-- project root so the project's odinfmt.json applies. These specs
-- pin both contracts against a scripted vim surface.
-- The wiring agreements (enable list, formatter catalogue, coverage
-- manifest) are not busted-shaped; they are pinned by
-- scripts/check_registries.lua in a booted editor and by the live
-- toolchain verification recorded with the change.
-- Success: the resolution order and the guard keep these answers;
-- a failure after an upstream ols change is the signal to re-measure
-- the config, not to edit the spec blindly.

-- Scripted vim surface. Executables and roots are keyed maps so each
-- fixture states exactly which world the config resolves against.
local executable_map = {}
local root_map = {}
local notifications = {}

_G.vim.api = _G.vim.api or {}
_G.vim.api.nvim_buf_get_name = function(_)
	return '/proj/src/main.odin'
end

_G.vim.fn = _G.vim.fn or {}
_G.vim.fn.executable = function(name)
	return executable_map[name] or 0
end

_G.vim.fs = {
	root = function(_, marker)
		return root_map[marker]
	end,
	dirname = function(path)
		return (path:match('^(.*)/[^/]*$'))
	end,
}
_G.vim.log = { levels = { INFO = 2, WARN = 3, ERROR = 4 } }
_G.vim.notify_once = function(message, level)
	notifications[#notifications + 1] = { message = message, level = level }
	return true
end
_G.vim.schedule = function(callback)
	callback()
end

---@param executables table<string, integer>
---@param roots table<string, string>
---@return table config the freshly loaded lsp/o_ls.lua config
local function load_config(executables, roots)
	executable_map = executables
	root_map = roots
	notifications = {}
	return dofile('lsp/o_ls.lua')
end

---@param config table
---@return string resolved the root passed to on_dir, or 'unset'
local function resolve(config)
	local resolved = 'unset'
	config.root_dir(1, function(root)
		resolved = root
	end)
	return resolved
end

local PATH_AND_OPT = { ['ols'] = 1, ['/opt/ols/bin/ols'] = 1 }
local OPT_ONLY = { ['ols'] = 0, ['/opt/ols/bin/ols'] = 1 }
local NOWHERE = { ['ols'] = 0, ['/opt/ols/bin/ols'] = 0 }

describe('lang.odin lsp config', function()
	it('runs `ols` from PATH when one is present', function()
		local config = load_config(PATH_AND_OPT, {})
		assert.are.same({ 'ols' }, config.cmd)
		assert.are.same({ 'odin' }, config.filetypes)
	end)

	it('falls back to the estate install at /opt/ols/bin/ols', function()
		local config = load_config(OPT_ONLY, {})
		assert.are.same({ '/opt/ols/bin/ols' }, config.cmd)
	end)

	it('prefers the ols.json root over .git', function()
		local config = load_config(PATH_AND_OPT, { ['ols.json'] = '/proj', ['.git'] = '/repo' })
		assert.are.equal('/proj', resolve(config))
	end)

	it('falls back to ols.jsonc, then to .git', function()
		assert.are.equal('/cfg', resolve(load_config(PATH_AND_OPT, { ['ols.jsonc'] = '/cfg', ['.git'] = '/repo' })))
		assert.are.equal('/repo', resolve(load_config(PATH_AND_OPT, { ['.git'] = '/repo' })))
	end)

	it('roots a loose file at its own directory', function()
		local config = load_config(PATH_AND_OPT, {})
		assert.are.equal('/proj/src', resolve(config))
	end)
end)

describe('lang.odin lsp guard adversarial', function()
	it('does not resolve a root when no ols executable exists', function()
		local config = load_config(NOWHERE, { ['ols.json'] = '/proj' })
		assert.are.equal('unset', resolve(config))
	end)

	it('notes the missing executable once, at INFO, without raising', function()
		local config = load_config(NOWHERE, {})
		resolve(config)
		assert.are.equal(1, #notifications)
		assert.are.equal(2, notifications[1].level)
		assert.is_true(notifications[1].message:find('was not started', 1, true) ~= nil)
		assert.is_true(notifications[1].message:find('/opt/ols/bin/ols', 1, true) ~= nil)
	end)

	it('loads without raising when no ols executable exists', function()
		assert.has_no.errors(function()
			load_config(NOWHERE, {})
		end)
	end)
end)

describe('lang.odin odinfmt formatter', function()
	local definition = dofile('lua/config/lang/odin/formatters/odinfmt.lua')

	it('drives the toolchain formatter over stdin, stdout only, exit 0', function()
		assert.are.equal('stdin', definition.mode)
		assert.are.equal('stdout', definition.output)
		assert.are.same({ 0 }, definition.exit_codes)
		assert.are.same({ '/opt/ols/bin/odinfmt', 'odinfmt' }, definition.cmd)
	end)

	it('passes -stdin for the odin filetype', function()
		assert.are.same({ '-stdin' }, definition.args({ filetype = 'odin' }))
	end)

	it('runs at the context root so odinfmt.json applies', function()
		assert.are.equal('/proj', definition.cwd({ root = '/proj' }))
	end)

	it('refuses a non-odin filetype', function()
		assert.has_error(function()
			definition.args({ filetype = 'lua' })
		end)
	end)
end)
