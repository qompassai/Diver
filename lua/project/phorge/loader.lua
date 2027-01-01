-- /qompassai/Diver/lua/project/phorge/loader.lua
-- Qompass AI Diver Phorge Project Loader
---@module 'project.phorge.loader'
-- When Neovim opens a tree carrying .agents/phorge.toml, the loader
-- activates what the manifest names. The legacy manifest name
-- .agents/forge.toml (written by Phorge v1, before the internal
-- rename) is read as well — dual-read — so repos generated during
-- v1's brief life keep working; new writes use phorge.toml only. Activation uses only surfaces
-- the config already has: the language module (FileType-lazy by
-- the config's own init) and langmap's task mappings (which
-- langmap.setup already attaches on BufEnter/FileType; the loader
-- calls its attach() for the current buffer so a freshly opened
-- project is wired immediately). The keymap set recorded in a
-- manifest is DERIVED from the config's own sources by bounded
-- mechanical scans — never invented: lhs literals in the language
-- module, the langmap profile's task keys under its own prefix,
-- and per-framework tooling files (formatters/dap/linters).
-- SPDX-License-Identifier: Apache-2.0
local manifest = require('project.phorge.manifest')
local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local api = vim.api
local fn = vim.fn

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local FILETYPE_BY_LANGUAGE = { rust = 'rust' }
local LEGACY_MANIFEST_PATH = '.agents/forge.toml'
local MANIFEST_PATH = '.agents/phorge.toml'
local SCAN_BYTES_MAX = 262144
local WALK_UP_MAX = 32

local active_root = nil ---@type string|nil
local group = nil ---@type integer|nil

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Read a file's text if it exists and is within the scan bound.
---@param path string
---@return string|nil
local function read_text(path)
	if fn.filereadable(path) == 0 then
		return nil
	end
	local handle = io.open(path, 'rb')
	if handle == nil then
		return nil
	end
	local bytes = handle:read(SCAN_BYTES_MAX + 1)
	handle:close()
	if bytes == nil or #bytes > SCAN_BYTES_MAX then
		return nil
	end
	return bytes
end

---Read a project root's manifest text: the current name
---(.agents/phorge.toml) first, the legacy name second.
---@param root string
---@return string|nil
local function manifest_text(root)
	return read_text(root .. '/' .. MANIFEST_PATH) or read_text(root .. '/' .. LEGACY_MANIFEST_PATH)
end

---Scan a language module's source for lhs literals it registers
---buffer-locally (set_keymap / nvim_buf_set_keymap calls).
---@param text string
---@return string[] lhs values sorted, de-duplicated
local function scan_module_maps(text)
	local seen, out = {}, {}
	for lhs in text:gmatch("set_keymap%(%s*'n'%s*,%s*'([^']+)'") do
		if not seen[lhs] then
			seen[lhs] = true
			out[#out + 1] = lhs
		end
	end
	for lhs in text:gmatch("nvim_buf_set_keymap%(%s*[^,]+,%s*'n'%s*,%s*'([^']+)'") do
		if not seen[lhs] then
			seen[lhs] = true
			out[#out + 1] = lhs
		end
	end
	table.sort(out)
	return out
end

---Scan langmap's source for one filetype's task keys: the profile
---block `<ft> = { ... }` and its `<key> = task(` entries.
---@param text string
---@param filetype string
---@return string[]|nil keys nil when no profile block is found
local function scan_langmap_tasks(text, filetype)
	local start = text:find('\n\t' .. filetype .. ' = {', 1, true)
	if start == nil then
		start = text:find('\n' .. filetype .. ' = {', 1, true)
	end
	if start == nil then
		return nil
	end
	local block = text:sub(start, start + 4096)
	local finish = block:find('\n\t}', 1, true)
	if finish ~= nil then
		block = block:sub(1, finish)
	end
	local keys = {}
	for key in block:gmatch('(%w) = task%(') do
		keys[#keys + 1] = key
	end
	table.sort(keys)
	return keys
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---The active phorge project root, if any.
---@return string|nil
function M.active_root()
	return active_root
end

---Activate the project rooted at a directory (idempotent per
---root): parse its manifest, mark buffers, attach langmap.
---@param root string
---@return table|nil parsed manifest
---@return string|nil error
function M.activate(root)
	local text = manifest_text(root)
	if text == nil then
		return nil, 'no readable .agents/phorge.toml (or legacy .agents/forge.toml) under ' .. root
	end
	local parsed, err = manifest.parse(text)
	if parsed == nil then
		return nil, err
	end
	active_root = root
	local bufnr = api.nvim_get_current_buf()
	vim.b[bufnr].phorge_root = root
	local ok, langmap = pcall(require, 'config.mappings.langmap')
	if ok and type(langmap) == 'table' and type(langmap.attach) == 'function' then
		pcall(langmap.attach, bufnr)
	end
	return parsed, nil
end

---Find the nearest ancestor of a path carrying a phorge manifest
---(.agents/phorge.toml, or the legacy .agents/forge.toml).
---@param start string File or directory path.
---@return string|nil root
function M.find_root(start)
	local dir = fn.filereadable(start) == 1 and fn.fnamemodify(start, ':h') or start
	for _ = 1, WALK_UP_MAX do
		if fn.filereadable(dir .. '/' .. MANIFEST_PATH) == 1 then
			return dir
		end
		if fn.filereadable(dir .. '/' .. LEGACY_MANIFEST_PATH) == 1 then
			return dir
		end
		local parent = fn.fnamemodify(dir, ':h')
		if parent == dir then
			return nil
		end
		dir = parent
	end
	return nil
end

---Derive the keymap set for a (language, framework) pair from the
---config's own sources. Returns the manifest [keymaps] table:
---{ language_module, langmap_profile, set = [...] , tooling }.
---@param config_dir string stdpath('config')
---@param language string
---@param framework string
---@return table keymaps
function M.keymap_set(config_dir, language, framework)
	local filetype = FILETYPE_BY_LANGUAGE[language] or language
	local set = {}
	local module_path = config_dir .. '/lua/config/lang/' .. language .. '.lua'
	local module_text = read_text(module_path)
	if module_text ~= nil then
		for _, lhs in ipairs(scan_module_maps(module_text)) do
			set[#set + 1] = lhs
		end
	end
	local langmap_text = read_text(config_dir .. '/lua/config/mappings/langmap.lua')
	local profile = 'absent'
	if langmap_text ~= nil then
		local keys = scan_langmap_tasks(langmap_text, filetype)
		if keys ~= nil then
			profile = 'present'
			for _, key in ipairs(keys) do
				set[#set + 1] = '<LocalLeader>t' .. key
			end
		end
	end
	local tooling = {}
	for _, area in ipairs({ 'config/core/formatters', 'config/core/dap', 'config/core/linters' }) do
		local candidate = config_dir .. '/lua/' .. area .. '/' .. framework .. '.lua'
		if fn.filereadable(candidate) == 1 then
			tooling[#tooling + 1] = area .. '/' .. framework .. '.lua'
		end
	end
	table.sort(set)
	return {
		framework_tooling = tooling,
		language_module = module_text ~= nil and language or '',
		langmap_profile = profile,
		set = set,
	}
end

---Register the loader's autocmds (BufEnter, DirChanged).
function M.setup()
	if group ~= nil then
		return
	end
	group = api.nvim_create_augroup('PhorgeLoader', { clear = true })
	api.nvim_create_autocmd({ 'BufEnter', 'DirChanged' }, {
		group = group,
		desc = 'Activate the Phorge project for the current tree',
		callback = function(event)
			local name = event.file ~= '' and event.file or fn.getcwd()
			local root = M.find_root(name)
			if root ~= nil and root ~= active_root then
				M.activate(root)
			end
		end,
	})
end

---Human-readable status of the active project (for :PhorgeInfo).
---@return string
function M.status()
	if active_root == nil then
		return 'Phorge: no active project'
	end
	local parsed = select(1, M.activate(active_root))
	if parsed == nil then
		return 'Phorge: active root unreadable: ' .. active_root
	end
	local cell = parsed.cell or {}
	local keymaps = parsed.keymaps or {}
	return ('Phorge: %s (%s/%s) at %s; keymaps: %s'):format(
		cell.path or '?',
		cell.language or '?',
		cell.framework or '?',
		active_root,
		type(keymaps.set) == 'table' and table.concat(keymaps.set, ', ') or '(none recorded)'
	)
end

return M
