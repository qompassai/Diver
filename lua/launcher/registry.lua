-- /qompassai/Diver/lua/launcher/registry.lua
-- Qompass AI Diver Launcher Registry
---@module 'launcher.registry'
-- The launcher's data contract: the user-owned JSON registry at
-- <config_home>/launcher/apps.json, versioned { version, apps }.
-- JSON, not a Lua data file: a hand-edited registry must fail
-- atomically at decode, never execute (Leg F §3.2; dofile and TOML
-- routes weighed and rejected there). Load and reload replace the
-- entry list only on full success; any failure keeps the last-good
-- list and reports the first defect -- a bad registry never crashes
-- or empties the menu.
-- Platform access goes through ONE seam: require('utils.platform'),
-- the Leg E §7 helper (identity constants, join, home_join, cached
-- bin, find, script_argv, tmp_path). Leg F's H4/H5 (config home,
-- path expansion) are read from the helper when it provides them and
-- derived from stdpath/expand otherwise. Specs inject a fake helper
-- through M.set_helper().
-- SPDX-License-Identifier: Apache-2.0
local fn = vim.fn

local M = {}
M.pure = {}

local CMD_ARGV_COUNT_MAX = 32
local CMD_WORD_BYTES_MAX = 1024
local ENTRY_NAME_BYTES_MAX = 128
local REGISTRY_COUNT_MAX = 256
local REGISTRY_FILE_BYTES_MAX = 262144
local REGISTRY_VERSION = 1

M.bounds = {
	CMD_ARGV_COUNT_MAX = CMD_ARGV_COUNT_MAX,
	CMD_WORD_BYTES_MAX = CMD_WORD_BYTES_MAX,
	ENTRY_NAME_BYTES_MAX = ENTRY_NAME_BYTES_MAX,
	REGISTRY_COUNT_MAX = REGISTRY_COUNT_MAX,
	REGISTRY_FILE_BYTES_MAX = REGISTRY_FILE_BYTES_MAX,
	REGISTRY_VERSION = REGISTRY_VERSION,
}

---@class LauncherEntry
---@field name string display name; also the fuzzy-match text
---@field cmd string[] argv, executed without a shell by default
---@field config string path of the app's own config (edit target)
---@field dir 'root'|'cwd'|'none' working-directory behaviour
---@field shell boolean true: run cmd through the platform shell

---@type LauncherEntry[]
local last_good = {}
local loaded_once = false
---@type string?
local path_override = nil
---@type table?
local helper_override = nil

---@return table helper the Leg E platform helper
local function helper()
	if helper_override ~= nil then
		return helper_override
	end
	return require('utils.platform')
end

---Inject the platform helper (the spec seam, Leg F §5.4.4).
---@param platform table? nil restores the require seam
function M.set_helper(platform)
	helper_override = platform
end

---@return table helper
function M.helper()
	return helper()
end

---Join path segments through the helper (never a '/' concat here).
---@param ... string
---@return string
local function join(...)
	local h = helper()
	if type(h.join) == 'function' then
		return h.join(...)
	end
	return vim.fs.joinpath(...)
end

---The registry path: <config_home>/launcher/apps.json, or the
---override set by setup({ registry_path = ... }) / M.set_path().
---@return string
function M.path()
	if path_override ~= nil then
		return path_override
	end
	local h = helper()
	local home
	if type(h.config_home) == 'function' then
		home = h.config_home()
	else
		home = fn.stdpath('config')
	end
	return join(home, 'launcher', 'apps.json')
end

---@param path string?
function M.set_path(path)
	path_override = path
end

---Expand a user path (~, $VAR, %VAR%) through the helper (H5).
---@param path string
---@return string
function M.expand(path)
	local h = helper()
	if type(h.expand) == 'function' then
		return h.expand(path)
	end
	return fn.expand(path)
end

---Resolve a row's working directory from plain state (menumap's
---pure.resolve_dir, carried over verbatim in behaviour).
---@param dir 'root'|'cwd'|'none'
---@param root string? project root of the current buffer
---@param cwd string current directory
---@param home string home directory
---@return string
function M.pure.resolve_dir(dir, root, cwd, home)
	if dir == 'root' then
		return root or cwd
	end
	if dir == 'none' then
		return home
	end
	return cwd
end

---Validate decoded app rows; returns true, or nil plus the first
---defect. An empty list is valid (the first-run skeleton). Adapted
---from menumap's pure.validate_registry, extended with the config
---field, the shell flag, and the named bounds.
---@param apps any
---@return boolean|nil ok, string? err
function M.pure.validate_registry(apps)
	if type(apps) ~= 'table' then
		return nil, 'apps must be a list'
	end
	if #apps > REGISTRY_COUNT_MAX then
		return nil, ('apps exceeds REGISTRY_COUNT_MAX (%d)'):format(REGISTRY_COUNT_MAX)
	end
	local seen = {}
	for index, entry in ipairs(apps) do
		if type(entry) ~= 'table' or type(entry.name) ~= 'string' or entry.name == '' then
			return nil, ('row %d: name must be a non-empty string'):format(index)
		end
		if #entry.name > ENTRY_NAME_BYTES_MAX then
			return nil, ('row %d (%s): name exceeds ENTRY_NAME_BYTES_MAX'):format(index, entry.name)
		end
		if seen[entry.name] then
			return nil, ('row %d: duplicate name %q'):format(index, entry.name)
		end
		seen[entry.name] = true
		if type(entry.cmd) ~= 'table' or #entry.cmd == 0 then
			return nil, ('row %d (%s): cmd must be a non-empty argv'):format(index, entry.name)
		end
		if #entry.cmd > CMD_ARGV_COUNT_MAX then
			return nil, ('row %d (%s): cmd exceeds CMD_ARGV_COUNT_MAX'):format(index, entry.name)
		end
		for position, word in ipairs(entry.cmd) do
			if type(word) ~= 'string' or word == '' then
				local fmt = 'row %d (%s): cmd word %d must be a non-empty string'
				local msg = fmt:format(index, entry.name, position)
				return nil, msg
			end
			if #word > CMD_WORD_BYTES_MAX then
				local fmt = 'row %d (%s): cmd word %d exceeds CMD_WORD_BYTES_MAX'
				local msg = fmt:format(index, entry.name, position)
				return nil, msg
			end
		end
		if type(entry.config) ~= 'string' or entry.config == '' then
			return nil, ('row %d (%s): config must be a non-empty string'):format(index, entry.name)
		end
		if #entry.config > CMD_WORD_BYTES_MAX then
			return nil, ('row %d (%s): config exceeds CMD_WORD_BYTES_MAX'):format(index, entry.name)
		end
		if entry.dir ~= nil and entry.dir ~= 'root' and entry.dir ~= 'cwd' and entry.dir ~= 'none' then
			return nil, ('row %d (%s): dir must be root, cwd, or none'):format(index, entry.name)
		end
		if entry.shell ~= nil and type(entry.shell) ~= 'boolean' then
			return nil, ('row %d (%s): shell must be a boolean'):format(index, entry.name)
		end
	end
	return true
end

---Fill defaults and copy one validated row into the internal shape.
---@param entry table
---@return LauncherEntry
local function normalize_entry(entry)
	local cmd = {}
	for position, word in ipairs(entry.cmd) do
		cmd[position] = word
	end
	return {
		name = entry.name,
		cmd = cmd,
		config = entry.config,
		dir = entry.dir == nil and 'cwd' or entry.dir,
		shell = entry.shell == true,
	}
end

---Parse registry file text into normalized entries. Pure apart from
---vim.json: specs drive this directly.
---@param text string
---@return LauncherEntry[]|nil entries, string? err
function M.pure.parse(text)
	if #text > REGISTRY_FILE_BYTES_MAX then
		local fmt = 'registry exceeds REGISTRY_FILE_BYTES_MAX (%d bytes)'
		local msg = fmt:format(REGISTRY_FILE_BYTES_MAX)
		return nil, msg
	end
	local ok, decoded = pcall(vim.json.decode, text)
	if not ok or type(decoded) ~= 'table' then
		return nil, 'registry is not valid JSON'
	end
	if decoded.version ~= REGISTRY_VERSION then
		return nil, ('registry version must be %d'):format(REGISTRY_VERSION)
	end
	local valid, err = M.pure.validate_registry(decoded.apps)
	if not valid then
		return nil, err
	end
	local entries = {}
	for index, entry in ipairs(decoded.apps) do
		entries[index] = normalize_entry(entry)
	end
	return entries
end

---The argv a launch actually runs. Default: the entry's argv,
---unchanged (F-5). An entry with shell = true is joined and wrapped
---in the platform shell form, built from the helper's identity:
---PowerShell on Windows, sh -c elsewhere (Leg F H2).
---@param entry LauncherEntry
---@param platform table? helper override (spec seam)
---@return string[] argv
function M.pure.launch_argv(entry, platform)
	if not entry.shell then
		local argv = {}
		for position, word in ipairs(entry.cmd) do
			argv[position] = word
		end
		return argv
	end
	local h = platform or helper()
	local joined = table.concat(entry.cmd, ' ')
	if h.is_windows then
		return { 'powershell.exe', '-NoProfile', '-Command', joined }
	end
	return { 'sh', '-c', joined }
end

---The missing-binary gate: resolved path or nil, via the helper's
---cached bin() when present, executable() otherwise.
---@param entry LauncherEntry
---@param platform table? helper override (spec seam)
---@return string? resolved
function M.pure.executable(entry, platform)
	local h = platform or helper()
	if type(h.bin) == 'function' then
		return h.bin(entry.cmd[1])
	end
	if fn.executable(entry.cmd[1]) ~= 1 then
		return nil
	end
	return entry.cmd[1]
end

---@return LauncherEntry[] entries the last-good list
function M.entries()
	return last_good
end

---@return boolean loaded true after the first load attempt
function M.loaded()
	return loaded_once
end

---Load (or reload) the registry from disk. Success replaces the
---last-good list; failure keeps it and returns it with the error.
---A missing file is the first-run state: empty list, no error.
---@return LauncherEntry[] entries, string? err
function M.load()
	loaded_once = true
	local path = M.path()
	if fn.isdirectory(path) == 1 then
		return last_good, 'launcher registry path is a directory: ' .. path
	end
	local file = io.open(path, 'r')
	if file == nil then
		last_good = {}
		return last_good
	end
	local text = file:read(REGISTRY_FILE_BYTES_MAX + 1)
	file:close()
	if text == nil then
		return last_good, 'launcher registry is unreadable: ' .. path
	end
	local entries, err = M.pure.parse(text)
	if entries == nil then
		return last_good, ('launcher registry: %s (%s)'):format(err, path)
	end
	last_good = entries
	return last_good
end

---Reload is load: the name exists for the menu's r key and the
---BufWritePost autocmd, so call sites read as the act they perform.
---@return LauncherEntry[] entries, string? err
function M.reload()
	return M.load()
end

---The first-run skeleton bytes: { "version": 1, "apps": [] }.
---@return string
function M.pure.skeleton_text()
	return '{\n  "version": 1,\n  "apps": []\n}\n'
end

---Write the skeleton registry, creating the parent directory.
---Called only on the explicit E act in the empty state -- setup()
---and open() never write the file (Leg F §6.3).
---@return boolean|nil ok, string? err
function M.ensure_skeleton()
	local path = M.path()
	if fn.filereadable(path) == 1 then
		return true
	end
	local dir = vim.fs.dirname(path)
	if fn.mkdir(dir, 'p') ~= 1 and fn.isdirectory(dir) ~= 1 then
		return nil, 'cannot create launcher registry dir: ' .. dir
	end
	local file, file_err = io.open(path, 'w')
	if file == nil then
		return nil, 'cannot write launcher registry: ' .. tostring(file_err)
	end
	file:write(M.pure.skeleton_text())
	file:close()
	return true
end

return M
