-- /qompassai/Diver/lua/utils/platform.lua
-- Qompass AI Diver Platform Paths & Binaries
---@module 'utils.platform'
--
-- Plain-language version: one small leaf that answers every platform
-- question the config used to answer inline, per file, in incompatible
-- ways -- which OS this is (Linux / Termux / WSL2 / macOS / native
-- Windows), which separator and null device it uses, where the home
-- directory is, and where a named binary actually lives. Everything
-- else in the tree asks this module instead of hardcoding
-- /home/<user>, /usr/bin, /opt or /dev/null.
--
-- The helper requires nothing in-tree (no cycles: security.rce and
-- utils.toolmgr must never depend on it back), caches what it probes,
-- and deliberately does NOT build shell strings, pick package
-- managers, or reimplement XDG -- stdpath and utils.toolmgr own those.
-- SPDX-License-Identifier: Apache-2.0

local env = vim.env or {}
local fn = vim.fn or {}
local uv = vim.uv or {}

---@param feature string
---@return boolean
local function has(feature)
	if type(fn.has) ~= 'function' then
		return false
	end
	return fn.has(feature) == 1
end

---@type table
local uname = {}
if type(uv.os_uname) == 'function' then
	local ok, result = pcall(uv.os_uname)
	if ok and type(result) == 'table' then
		uname = result
	end
end

local M = {}

-- Platform identity, computed once at load and cached as constants.
M.is_windows = has('win32') or has('win64')
M.is_macos = has('mac') or uname.sysname == 'Darwin'
-- Termux test donated verbatim by config/nav/nt.lua (its only home
-- before this helper existed).
M.is_termux = not M.is_windows
	and (env.TERMUX_VERSION ~= nil or (env.PREFIX or ''):find('/com.termux/', 1, true) ~= nil)
M.is_wsl = not M.is_windows
	and (
		env.WSL_DISTRO_NAME ~= nil
		or env.WSLENV ~= nil
		or (uname.release or ''):lower():find('microsoft', 1, true) ~= nil
	)
M.sep = M.is_windows and '\\' or '/'
M.path_sep = M.is_windows and ';' or ':'
M.null_device = M.is_windows and 'NUL' or '/dev/null'
M.exe_ext = M.is_windows and '.exe' or ''

---Join path segments with the platform separator. A thin alias over
---vim.fs.joinpath, which already does the right thing on every
---platform; the fallback keeps the helper loadable where vim.fs is
---stubbed (the busted harness).
---@param ... string
---@return string
function M.join(...)
	if vim.fs and type(vim.fs.joinpath) == 'function' then
		return vim.fs.joinpath(...)
	end
	local parts = { ... }
	local out = parts[1] or ''
	for i = 2, #parts do
		out = out .. M.sep .. parts[i]
	end
	return out
end

---@type string
local HOME = ''
if type(uv.os_homedir) == 'function' then
	HOME = uv.os_homedir() or ''
end
if HOME == '' and type(fn.expand) == 'function' then
	local expanded = fn.expand('~')
	if expanded ~= nil and expanded ~= '~' then
		HOME = expanded
	end
end
if HOME == '' then
	HOME = env.HOME or ''
end

---Join segments under the user's home directory, resolved through
---os_homedir() -- never a raw $HOME read, which is unset on native
---Windows and was the ai.rose.config throw.
---@param ... string
---@return string
function M.home_join(...)
	return M.join(HOME, ...)
end

---@type table<string, string|false>
local bin_cache = {}

---Resolve a bare binary name through PATH, cached. Returns the
---absolute path, or nil when the binary is not on PATH. Bare names
---need no .exe handling: Neovim/libuv supply it on Windows.
---@param name string
---@return string?
function M.bin(name)
	assert(type(name) == 'string' and name ~= '', 'platform.bin: name must be a non-empty string')
	local cached = bin_cache[name]
	if cached ~= nil then
		return cached or nil
	end
	local path = nil
	if type(fn.exepath) == 'function' then
		local resolved = fn.exepath(name)
		if resolved ~= nil and resolved ~= '' then
			path = resolved
		end
	end
	bin_cache[name] = path or false
	return path
end

---Drop cached binary resolutions: one name, or all when called with
---no argument (the dap stores' reset idiom).
---@param name string?
function M.invalidate_bin(name)
	if name == nil then
		bin_cache = {}
	else
		bin_cache[name] = nil
	end
end

---@param candidate string
---@return string
local function expand_home(candidate)
	if candidate == '~' then
		return HOME
	end
	if candidate:sub(1, 2) == '~/' or candidate:sub(1, 2) == '~\\' then
		return M.join(HOME, candidate:sub(3))
	end
	return candidate
end

---Resolve the first usable entry of a candidate list -- the
---DAP/formatter idiom as one function. A bare name resolves through
---M.bin; anything path-shaped is tilde-expanded (the Mason fault:
---a literal '~' segment reaching consumers) and executable-checked.
---@param candidates string[]
---@return string?
function M.find(candidates)
	assert(type(candidates) == 'table', 'platform.find: candidates must be a list')
	for _, candidate in ipairs(candidates) do
		if type(candidate) == 'string' and candidate ~= '' then
			local expanded = expand_home(candidate)
			if expanded:find('[/\\]') then
				if type(fn.executable) == 'function' and fn.executable(expanded) == 1 then
					return expanded
				end
			else
				local resolved = M.bin(expanded)
				if resolved ~= nil then
					return resolved
				end
			end
		end
	end
	return nil
end

---Build an argv that runs a script file. On Windows, uv cannot exec
---.bat/.cmd files or extension-less shims (vendor/bin, gradlew,
---node_modules/.bin) directly, so they run through cmd.exe /c --
---the dev/apps/android/util.lua gradle_argv precedent. Everywhere
---else the script is argv[1] as-is.
---@param path string
---@param args string[]?
---@return string[]?
function M.script_argv(path, args)
	if type(path) ~= 'string' or path == '' then
		return nil
	end
	assert(args == nil or type(args) == 'table', 'platform.script_argv: args must be a list')
	local argv
	if M.is_windows then
		local lower = path:lower()
		local basename = lower:match('[^/\\]*$') or lower
		if lower:sub(-4) == '.bat' or lower:sub(-4) == '.cmd' or not basename:find('%.') then
			argv = { 'cmd.exe', '/c', path }
		else
			argv = { path }
		end
	else
		argv = { path }
	end
	for _, arg in ipairs(args or {}) do
		argv[#argv + 1] = arg
	end
	return argv
end

---Path for a named temporary file (kotlin-run.jar, .zotcite):
---vim.fn.tempname() already honours $TMPDIR / %TEMP% per platform,
---so only its directory is borrowed -- never a literal /tmp.
---@param name string
---@return string
function M.tmp_path(name)
	assert(type(name) == 'string' and name ~= '', 'platform.tmp_path: name must be a non-empty string')
	local dir = nil
	if type(fn.tempname) == 'function' then
		local generated = fn.tempname()
		if type(generated) == 'string' then
			dir = generated:match('^(.*)[/\\][^/\\]*$')
		end
	end
	if dir == nil or dir == '' then
		dir = fn.stdpath('cache')
	end
	return M.join(dir, name)
end

return M
