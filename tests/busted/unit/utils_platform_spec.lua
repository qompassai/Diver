-- tests/busted/unit/utils_platform_spec.lua
-- Busted unit specs for utils.platform (Batch 3 portability cure).
-- Platform-simulation: each scenario re-stubs the detection surface
-- (vim.fn.has / vim.env / vim.uv.os_uname / os_homedir) and reloads
-- the module fresh, asserting binary resolution, separator, null
-- device and home per branch -- Linux / Windows / Termux / WSL2 /
-- macOS. Half validation, half adversarial. No network, no editor.

if _G.vim.deepcopy == nil then
	_G.vim.deepcopy = function(orig)
		if type(orig) ~= 'table' then
			return orig
		end
		local copy = {}
		for k, v in pairs(orig) do
			copy[_G.vim.deepcopy(k)] = _G.vim.deepcopy(v)
		end
		return copy
	end
end

local function load_platform(scenario)
	local vim_stub = _G.vim
	vim_stub.env = scenario.env or {}
	vim_stub.fn.has = function(feature)
		return (scenario.has and scenario.has[feature]) or 0
	end
	vim_stub.fn.exepath = function(name)
		return (scenario.exepath and scenario.exepath[name]) or ''
	end
	vim_stub.fn.executable = function(path)
		return (scenario.executables and scenario.executables[path]) and 1 or 0
	end
	vim_stub.fn.expand = function(_)
		return scenario.home
	end
	vim_stub.fn.tempname = function()
		return scenario.tmpdir .. scenario.sep .. 'nvimXXXXXX'
	end
	vim_stub.uv.os_uname = function()
		return { sysname = scenario.sysname, release = scenario.release or '' }
	end
	vim_stub.uv.os_homedir = function()
		return scenario.home
	end
	vim_stub.fs = {
		joinpath = function(...)
			local parts = { ... }
			local out = parts[1] or ''
			for i = 2, #parts do
				out = out .. scenario.sep .. parts[i]
			end
			return out
		end,
	}
	package.loaded['utils.platform'] = nil
	return require('utils.platform')
end

local LINUX = {
	sep = '/',
	sysname = 'Linux',
	release = '6.8.0-generic',
	home = '/home/tester',
	tmpdir = '/tmp',
	exepath = { git = '/usr/bin/git', python3 = '/usr/bin/python3' },
	executables = { ['/opt/phlow/bin/phlow'] = true, ['/home/tester/bin/tool'] = true },
}
local WINDOWS = {
	sep = '\\',
	sysname = 'Windows_NT',
	release = '10.0',
	home = 'C:\\Users\\tester',
	tmpdir = 'C:\\Users\\tester\\AppData\\Local\\Temp',
	has = { win32 = 1 },
	exepath = { git = 'C:\\Program Files\\Git\\cmd\\git.exe' },
	executables = { ['C:\\tools\\run.bat'] = true },
}
local TERMUX = {
	sep = '/',
	sysname = 'Linux',
	release = '6.1.0-android',
	home = '/data/data/com.termux/files/home',
	tmpdir = '/data/data/com.termux/files/usr/tmp',
	env = { TERMUX_VERSION = '0.118.0', PREFIX = '/data/data/com.termux/files/usr' },
	exepath = { python3 = '/data/data/com.termux/files/usr/bin/python3' },
}
local WSL2 = {
	sep = '/',
	sysname = 'Linux',
	release = '5.15.0-microsoft-standard-WSL2',
	home = '/home/tester',
	tmpdir = '/tmp',
	env = { WSL_DISTRO_NAME = 'Ubuntu' },
}
local MACOS = {
	sep = '/',
	sysname = 'Darwin',
	release = '23.0.0',
	home = '/Users/tester',
	tmpdir = '/var/folders/xx',
	has = { mac = 1 },
}

describe('utils.platform', function()
	describe('validation', function()
		it('identifies Linux with POSIX constants', function()
			local p = load_platform(LINUX)
			assert.is_false(p.is_windows)
			assert.is_false(p.is_wsl)
			assert.is_false(p.is_termux)
			assert.is_false(p.is_macos)
			assert.are.equal('/', p.sep)
			assert.are.equal(':', p.path_sep)
			assert.are.equal('/dev/null', p.null_device)
			assert.are.equal('', p.exe_ext)
		end)

		it('identifies Windows with Windows constants', function()
			local p = load_platform(WINDOWS)
			assert.is_true(p.is_windows)
			assert.are.equal('\\', p.sep)
			assert.are.equal(';', p.path_sep)
			assert.are.equal('NUL', p.null_device)
			assert.are.equal('.exe', p.exe_ext)
		end)

		it('identifies Termux from the nt.lua test', function()
			local p = load_platform(TERMUX)
			assert.is_true(p.is_termux)
			assert.is_false(p.is_windows)
			assert.are.equal('/', p.sep)
			assert.are.equal('/dev/null', p.null_device)
		end)

		it('identifies WSL2 and keeps Linux path semantics', function()
			local p = load_platform(WSL2)
			assert.is_true(p.is_wsl)
			assert.is_false(p.is_windows)
			assert.are.equal('/', p.sep)
			assert.are.equal('/dev/null', p.null_device)
		end)

		it('identifies macOS', function()
			local p = load_platform(MACOS)
			assert.is_true(p.is_macos)
			assert.is_false(p.is_windows)
			assert.are.equal('/', p.sep)
		end)

		it('joins and home-joins with the platform separator', function()
			local linux = load_platform(LINUX)
			assert.are.equal('a/b/c', linux.join('a', 'b', 'c'))
			assert.are.equal('/home/tester/.config/x', linux.home_join('.config', 'x'))
			local win = load_platform(WINDOWS)
			assert.are.equal('a\\b\\c', win.join('a', 'b', 'c'))
			assert.are.equal('C:\\Users\\tester\\.config\\x', win.home_join('.config', 'x'))
		end)

		it('resolves binaries through PATH per platform', function()
			local linux = load_platform(LINUX)
			assert.are.equal('/usr/bin/git', linux.bin('git'))
			local win = load_platform(WINDOWS)
			assert.are.equal('C:\\Program Files\\Git\\cmd\\git.exe', win.bin('git'))
			local termux = load_platform(TERMUX)
			assert.are.equal('/data/data/com.termux/files/usr/bin/python3', termux.bin('python3'))
		end)

		it('finds the first usable candidate, tilde-expanded', function()
			local p = load_platform(LINUX)
			assert.are.equal('/opt/phlow/bin/phlow', p.find({ '/opt/phlow/bin/phlow', 'phlow' }))
			assert.are.equal('/home/tester/bin/tool', p.find({ '~/bin/tool' }))
			assert.are.equal('/usr/bin/git', p.find({ '/missing/git', 'git' }))
		end)

		it('builds named temp paths under the platform temp dir', function()
			local linux = load_platform(LINUX)
			assert.are.equal('/tmp/kotlin-run.jar', linux.tmp_path('kotlin-run.jar'))
			local win = load_platform(WINDOWS)
			assert.are.equal('C:\\Users\\tester\\AppData\\Local\\Temp\\kotlin-run.jar', win.tmp_path('kotlin-run.jar'))
			local termux = load_platform(TERMUX)
			assert.are.equal('/data/data/com.termux/files/usr/tmp/.zotcite', termux.tmp_path('.zotcite'))
		end)

		it('wraps Windows scripts and shims in cmd.exe /c only', function()
			local win = load_platform(WINDOWS)
			assert.are.same({ 'cmd.exe', '/c', 'C:\\tools\\run.bat', 'x' }, win.script_argv('C:\\tools\\run.bat', { 'x' }))
			assert.are.same(
				{ 'cmd.exe', '/c', 'C:\\proj\\gradlew', 'build' },
				win.script_argv('C:\\proj\\gradlew', { 'build' })
			)
			assert.are.same({ 'C:\\tools\\app.exe' }, win.script_argv('C:\\tools\\app.exe'))
			local linux = load_platform(LINUX)
			assert.are.same({ '/x/tool', 'a' }, linux.script_argv('/x/tool', { 'a' }))
		end)

		it('caches bin() until invalidated', function()
			local scenario = vim.deepcopy(LINUX)
			local p = load_platform(scenario)
			assert.are.equal('/usr/bin/git', p.bin('git'))
			scenario.exepath.git = '/moved/git'
			_G.vim.fn.exepath = function(name)
				return scenario.exepath[name] or ''
			end
			assert.are.equal('/usr/bin/git', p.bin('git'))
			p.invalidate_bin('git')
			assert.are.equal('/moved/git', p.bin('git'))
			p.invalidate_bin()
			assert.are.equal('/moved/git', p.bin('git'))
		end)
	end)

	describe('adversarial', function()
		it('returns nil for a missing binary, not an empty string', function()
			local p = load_platform(LINUX)
			assert.is_nil(p.bin('no-such-binary-xyz'))
			assert.is_nil(p.find({ '/missing/a', 'no-such-binary-xyz' }))
			assert.is_nil(p.find({}))
		end)

		it('returns nil argv for an empty or non-string script path', function()
			local p = load_platform(LINUX)
			assert.is_nil(p.script_argv(''))
			assert.is_nil(p.script_argv(nil))
		end)

		it('asserts on programmer errors in bin/find/tmp_path', function()
			local p = load_platform(LINUX)
			assert.has_error(function()
				p.bin('')
			end)
			assert.has_error(function()
				p.find('not-a-list')
			end)
			assert.has_error(function()
				p.tmp_path('')
			end)
		end)

		it('does not mistake Termux for WSL or Windows', function()
			local p = load_platform(TERMUX)
			assert.is_false(p.is_wsl)
			assert.is_false(p.is_windows)
			assert.are.equal('', p.exe_ext)
		end)

		it('does not mistake WSL2 for native Windows', function()
			local p = load_platform(WSL2)
			assert.is_false(p.is_windows)
			assert.are.equal('', p.exe_ext)
			assert.are.same({ '/x/tool' }, p.script_argv('/x/tool'))
		end)

		it('skips non-string and empty candidates in find()', function()
			local p = load_platform(LINUX)
			assert.are.equal('/usr/bin/git', p.find({ '', 42, 'git' }))
		end)
	end)
end)
