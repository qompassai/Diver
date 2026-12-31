-- tests/busted/unit/launcher_launch_resolution_spec.lua
-- Busted unit specs for platform-simulated launch (Leg F §5.4.4):
-- the Leg E platform helper is stubbed per platform through the
-- registry's one helper seam, and the launcher's launch argv is
-- asserted per platform. The launcher contains no WSL2 branch --
-- the spec asserts the helper's answer passes through untouched,
-- which is the H2 contract.
-- Run from repo root: scripts/run-specs.sh (lua5.1 busted route).

local cjson = require('cjson')

_G.vim.json = {
	decode = function(text) return cjson.decode(text) end,
	encode = function(t) return cjson.encode(t) end,
}
_G.vim.fs = _G.vim.fs or {}
_G.vim.fs.joinpath = function(...) return table.concat({ ... }, '/') end
_G.vim.fs.dirname = function(path) return path:match('^(.*)/[^/]*$') or '/' end
_G.vim.fn.isdirectory = function(_) return 0 end
_G.vim.fn.filereadable = function(_) return 0 end
_G.vim.fn.mkdir = function(_) return 1 end

local registry = require('launcher.registry')

local function fake_helper(platform)
	return {
		is_windows = platform == 'windows',
		is_wsl = platform == 'wsl2',
		is_termux = platform == 'termux',
		join = function(...) return table.concat({ ... }, '/') end,
		config_home = function() return '/cfg' end,
		expand = function(path) return path end,
		bin = function(name)
			if name == 'missing-bin' then
				return nil
			end
			return '/resolved/' .. name
		end,
	}
end

local function entry(overrides)
	local row = {
		name = 'App', cmd = { 'app', '--flag' }, config = '/c/app', dir = 'cwd', shell = false,
	}
	for key, value in pairs(overrides or {}) do
		row[key] = value
	end
	return row
end

describe('launcher launch resolution (validation)', function()
	it('linux: a plain entry launches as its argv table, unchanged', function()
		local helper = fake_helper('linux')
		assert.are.same({ 'app', '--flag' }, registry.pure.launch_argv(entry(), helper))
	end)

	it('termux: a plain entry stays argv; a shell entry wraps in sh -c', function()
		local helper = fake_helper('termux')
		assert.are.same({ 'app', '--flag' }, registry.pure.launch_argv(entry(), helper))
		local shell_entry = entry({ cmd = { 'app', '|', 'tee', 'log' }, shell = true })
		assert.are.same({ 'sh', '-c', 'app | tee log' }, registry.pure.launch_argv(shell_entry, helper))
	end)

	it('linux: a shell entry wraps in sh -c', function()
		local helper = fake_helper('linux')
		local shell_entry = entry({ cmd = { 'app', '>', 'out' }, shell = true })
		assert.are.same({ 'sh', '-c', 'app > out' }, registry.pure.launch_argv(shell_entry, helper))
	end)

	it('windows: a shell entry resolves to the PowerShell form; plain stays argv', function()
		local helper = fake_helper('windows')
		assert.are.same({ 'app', '--flag' }, registry.pure.launch_argv(entry(), helper))
		local shell_entry = entry({ cmd = { 'app', '|', 'Out-File', 'log' }, shell = true })
		assert.are.same(
			{ 'powershell.exe', '-NoProfile', '-Command', 'app | Out-File log' },
			registry.pure.launch_argv(shell_entry, helper)
		)
	end)

	it('wsl2: the helper answer passes through -- no launcher WSL2 branch', function()
		local helper = fake_helper('wsl2')
		assert.are.same({ 'app', '--flag' }, registry.pure.launch_argv(entry(), helper))
		local shell_entry = entry({ cmd = { 'app', '&&', 'app2' }, shell = true })
		assert.are.same({ 'sh', '-c', 'app && app2' }, registry.pure.launch_argv(shell_entry, helper))
	end)

	it('resolves the registry path through the helper config home', function()
		registry.set_helper(fake_helper('linux'))
		registry.set_path(nil)
		assert.are.equal('/cfg/launcher/apps.json', registry.path())
		registry.set_helper(nil)
	end)
end)

describe('launcher launch resolution (adversarial)', function()
	it('a missing executable resolves to nil (the gate that keeps the menu open)', function()
		local helper = fake_helper('linux')
		assert.is_nil(registry.pure.executable(entry({ cmd = { 'missing-bin' } }), helper))
		assert.are.equal('/resolved/app', registry.pure.executable(entry(), helper))
	end)

	it('launch_argv never mutates the registry entry argv', function()
		local helper = fake_helper('windows')
		local row = entry({ shell = true })
		registry.pure.launch_argv(row, helper)
		assert.are.same({ 'app', '--flag' }, row.cmd)
	end)
end)
