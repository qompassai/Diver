-- /qompassai/Diver/lua/project/phorge/favorites.lua
-- Qompass AI Diver Phorge Favorites
---@module 'project.phorge.favorites'
-- Named, complete wizard presets. A favorite captures every field
-- of one wizard path at save time — cell kinds: kind, language,
-- framework, cell, skill/MCP checks, lane; writing kinds: the whole
-- writing table plus lane — under a user-given name. Project name
-- and description are per-project and are never captured. The store
-- is user state: one JSON file under stdpath('data'), owned by this
-- module. A missing or corrupt store degrades to an empty list with
-- a notice, never an error. Apply drives the panel's own
-- choose/toggle machinery (the panel is required lazily, at apply
-- time, because the panel requires this module at load), so
-- validation and dependent-section resets behave exactly as if the
-- user had walked the steps; a field whose catalogue target has
-- drifted is skipped and named, never fatal and never silent.
-- SPDX-License-Identifier: Apache-2.0
local catalogue = require('project.phorge.catalogue')
local writing = require('project.phorge.writing')
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local FAVORITES_MAX = 128
local NAME_MAX = 64
local STORE_VERSION = 1

---@class PhorgeFavorite
---@field cell string|nil Cell directory name (cell kinds).
---@field cell_path string|nil Catalogue path of the cell (cell kinds).
---@field framework string|nil Framework name (cell kinds).
---@field kind string The wizard kind (either family).
---@field lane string
---@field language string|nil Language segment (cell kinds).
---@field mcps string[] Checked MCP server names (cell kinds).
---@field name string The user-given favorite name.
---@field skills string[] Checked skill names (cell kinds).
---@field writing table|nil { article_type, format, funder, grant_sections (checked keys), journal_key, options } (writing kinds).

-- Specs and probes redirect the store here; nil means the default
-- path under stdpath('data'). Never set in production use.
local path_override = nil

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---The JSON codec, when the host provides one (Neovim always does).
---@return table|nil
local function json_codec()
	if type(vim) == 'table' and type(vim.json) == 'table' then
		return vim.json
	end
	return nil
end

---Index of a value in a list (nil when absent).
---@param list table[]
---@param value any
---@return integer|nil
local function index_of(list, value)
	for index, entry in ipairs(list) do
		if entry == value then
			return index
		end
	end
	return nil
end

---Index of the entry whose key field equals value (nil when absent).
---@param list table[]
---@param key string
---@param value any
---@return integer|nil
local function index_of_key(list, key, value)
	for index, entry in ipairs(list) do
		if type(entry) == 'table' and entry[key] == value then
			return index
		end
	end
	return nil
end

---Read a whole file (nil when it cannot be read).
---@param path string
---@return string|nil
local function read_file(path)
	local handle = io.open(path, 'r')
	if handle == nil then
		return nil
	end
	local text = handle:read('*a')
	handle:close()
	return text
end

---Validate and normalize one decoded store entry. Returns nil for
---an entry too corrupt to trust; unknown fields are dropped and
---known fields are type-checked, so a sanitized favorite can never
---make apply raise.
---@param entry any
---@return PhorgeFavorite|nil
local function sanitize(entry)
	if type(entry) ~= 'table' then
		return nil
	end
	if type(entry.name) ~= 'string' or entry.name == '' or #entry.name > NAME_MAX then
		return nil
	end
	if type(entry.kind) ~= 'string' or entry.kind == '' then
		return nil
	end
	local fav = { kind = entry.kind, lane = 'qompass', mcps = {}, name = entry.name, skills = {} }
	if type(entry.lane) == 'string' and entry.lane ~= '' then
		fav.lane = entry.lane
	end
	for _, field in ipairs({ 'cell', 'cell_path', 'framework', 'language' }) do
		if type(entry[field]) == 'string' then
			fav[field] = entry[field]
		end
	end
	for _, field in ipairs({ 'mcps', 'skills' }) do
		if type(entry[field]) == 'table' then
			for _, item in ipairs(entry[field]) do
				if type(item) == 'string' then
					fav[field][#fav[field] + 1] = item
				end
			end
		end
	end
	if type(entry.writing) == 'table' then
		local source = entry.writing
		local clean = { grant_sections = {}, options = {} }
		for _, field in ipairs({ 'article_type', 'format', 'funder', 'journal_key' }) do
			if type(source[field]) == 'string' then
				clean[field] = source[field]
			end
		end
		if type(source.grant_sections) == 'table' then
			for _, key in ipairs(source.grant_sections) do
				if type(key) == 'string' then
					clean.grant_sections[#clean.grant_sections + 1] = key
				end
			end
		end
		if type(source.options) == 'table' then
			for key, value in pairs(source.options) do
				if type(key) == 'string' and type(value) == 'boolean' then
					clean.options[key] = value
				end
			end
		end
		fav.writing = clean
	end
	return fav
end

---Write the whole store (the list is small and bounded, so a full
---rewrite per change is the simple, atomic-enough route).
---@param list PhorgeFavorite[]
---@return boolean ok, string|nil error
local function save_all(list)
	local codec = json_codec()
	if codec == nil then
		return false, 'favorites: no JSON codec available'
	end
	local path = M.path()
	local dir = path:match('^(.*)/[^/]*$')
	if dir ~= nil and type(vim) == 'table' and type(vim.fn) == 'table' and type(vim.fn.mkdir) == 'function' then
		local ok, err = pcall(vim.fn.mkdir, dir, 'p')
		if not ok then
			return false, 'favorites: cannot create store directory: ' .. tostring(err)
		end
	end
	local text = codec.encode({ favorites = list, version = STORE_VERSION })
	local handle, open_err = io.open(path, 'w')
	if handle == nil then
		return false, 'favorites: cannot write store: ' .. tostring(open_err)
	end
	handle:write(text .. '\n')
	handle:close()
	return true, nil
end

---Set equality between a name list and a lookup set.
---@param names string[]
---@return table set { [name] = true }
local function to_set(names)
	local set = {}
	for _, name in ipairs(names or {}) do
		set[name] = true
	end
	return set
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Capture the current state under a name and persist it. Saving
---over an existing name replaces that favorite.
---@param state PhorgePanelState
---@param name string
---@return PhorgeFavorite|nil favorite, string|nil error, boolean replaced
function M.add(state, name)
	local fav, err = M.capture(state, name)
	if fav == nil then
		return nil, err, false
	end
	local list = M.list()
	local replaced = false
	local merged = {}
	for _, existing in ipairs(list) do
		if existing.name == fav.name then
			merged[#merged + 1] = fav
			replaced = true
		else
			merged[#merged + 1] = existing
		end
	end
	if not replaced then
		if #merged >= FAVORITES_MAX then
			return nil, 'favorites store is full (' .. FAVORITES_MAX .. ')', false
		end
		merged[#merged + 1] = fav
	end
	local ok, save_err = save_all(merged)
	if not ok then
		return nil, save_err, false
	end
	return fav, nil, replaced
end

---Apply a favorite to a state through the panel's own choose and
---toggle machinery. Returns the names of the fields that could not
---be applied (drifted catalogue targets, unknown options); apply
---never raises. Skill/MCP checks whose listings are not ready yet
---are parked in state.favorites_pending for apply_pending, not
---reported as skipped.
---@param fav PhorgeFavorite
---@param state PhorgePanelState
---@return string[] skipped
function M.apply(fav, state)
	local clean = sanitize(fav)
	if clean == nil then
		return { 'favorite (corrupt entry)' }
	end
	fav = clean
	local panel = require('project.phorge.panel')
	local skipped = {}
	local function skip(label)
		skipped[#skipped + 1] = label
	end
	local kinds = catalogue.kinds_present(state.cells)
	for _, kind in ipairs(writing.kinds()) do
		kinds[#kinds + 1] = kind
	end
	local kind_index = index_of(kinds, fav.kind)
	if kind_index == nil then
		return { 'kind "' .. fav.kind .. '"' }
	end
	panel.choose(state, 'kind', kind_index)
	if writing.is_writing_kind(fav.kind) then
		M.apply_writing(panel, fav, state, skip)
	else
		M.apply_cell(panel, fav, state, skip)
	end
	local lane_index = index_of(panel.lanes(), fav.lane)
	if lane_index ~= nil then
		panel.choose(state, 'lane', lane_index)
	else
		skip('lane "' .. fav.lane .. '"')
	end
	return skipped
end

---The cell-family half of apply (kind already chosen).
---@param panel table The panel module.
---@param fav PhorgeFavorite
---@param state PhorgePanelState
---@param skip fun(label: string)
function M.apply_cell(panel, fav, state, skip)
	if fav.language ~= nil then
		local languages = catalogue.languages_for(state.cells, fav.kind)
		local index = index_of(languages, fav.language)
		if index == nil then
			skip('language "' .. fav.language .. '"')
			if fav.framework ~= nil then
				skip('framework "' .. fav.framework .. '"')
			end
			if fav.cell ~= nil then
				skip('cell "' .. fav.cell .. '"')
			end
			return
		end
		panel.choose(state, 'language', index)
	end
	if fav.framework ~= nil then
		local frameworks = catalogue.frameworks_for(state.cells, fav.kind, fav.language or '')
		local index = index_of(frameworks, fav.framework)
		if index == nil then
			skip('framework "' .. fav.framework .. '"')
			if fav.cell ~= nil then
				skip('cell "' .. fav.cell .. '"')
			end
			return
		end
		panel.choose(state, 'framework', index)
	end
	if fav.cell ~= nil then
		local cells = catalogue.cells_for(state.cells, state.kind, state.language or '', state.framework or '')
		local index = index_of_key(cells, 'cell', fav.cell)
		if index == nil then
			skip('cell "' .. fav.cell .. '"')
		elseif state.selected_cell == nil or state.selected_cell.cell ~= fav.cell then
			panel.choose(state, 'cell', index)
		end
	end
	M.apply_listing(panel, state, 'skills', fav.skills, skip)
	M.apply_listing(panel, state, 'mcps', fav.mcps, skip)
end

---Drive one multi-select listing (skills / mcps) to the favorite's
---checked set, through panel.toggle. A listing that is not ready
---is parked in state.favorites_pending instead of skipped.
---@param panel table The panel module.
---@param state PhorgePanelState
---@param section string "skills" | "mcps"
---@param names string[] The favorite's checked names.
---@param skip fun(label: string)
function M.apply_listing(panel, state, section, names, skip)
	local listing = state[section]
	if type(listing) ~= 'table' or listing.status ~= 'ready' then
		state.favorites_pending = state.favorites_pending or {}
		local parked = {}
		for _, name in ipairs(names or {}) do
			parked[#parked + 1] = name
		end
		state.favorites_pending[section] = parked
		return
	end
	local wanted = to_set(names)
	local present = {}
	for index, item in ipairs(listing.items) do
		present[item.name] = true
		local want = wanted[item.name] == true
		if item.checked ~= want then
			if section == 'skills' then
				-- Skills toggle by presented row in the panel; a
				-- favorite's skill may be presented nowhere (the
				-- relevance filter), so favorites set it by name
				-- over the full listing instead.
				panel.set_skill_checked(state, item.name, want)
			else
				panel.toggle(state, section, index)
			end
		end
	end
	local missing = {}
	for _, name in ipairs(names or {}) do
		if not present[name] then
			missing[#missing + 1] = name
		end
	end
	table.sort(missing)
	for _, name in ipairs(missing) do
		skip((section == 'skills' and 'skill' or 'mcp server') .. ' "' .. name .. '"')
	end
end

---Complete any listing checks an earlier apply parked because the
---assists listings had not landed yet. The panel shell calls this
---after each listing load. Returns newly skipped names.
---@param state PhorgePanelState
---@return string[] skipped
function M.apply_pending(state)
	local skipped = {}
	local pending = state.favorites_pending
	if type(pending) ~= 'table' then
		return skipped
	end
	local panel = require('project.phorge.panel')
	local function skip(label)
		skipped[#skipped + 1] = label
	end
	for _, section in ipairs({ 'mcps', 'skills' }) do
		if pending[section] ~= nil then
			local listing = state[section]
			if type(listing) == 'table' and listing.status == 'ready' then
				local names = pending[section]
				pending[section] = nil
				M.apply_listing(panel, state, section, names, skip)
			end
		end
	end
	if pending.mcps == nil and pending.skills == nil then
		state.favorites_pending = nil
	end
	return skipped
end

---The writing-family half of apply (kind already chosen).
---@param panel table The panel module.
---@param fav PhorgeFavorite
---@param state PhorgePanelState
---@param skip fun(label: string)
function M.apply_writing(panel, fav, state, skip)
	local w = fav.writing or {}
	if state.kind == 'research manuscript' then
		local journal_ok = false
		if w.journal_key ~= nil then
			local index = index_of_key(writing.journals(), 'key', w.journal_key)
			if index == nil then
				skip('journal "' .. w.journal_key .. '"')
			else
				panel.choose(state, 'journal', index)
				journal_ok = true
			end
		end
		if w.article_type ~= nil then
			if not journal_ok then
				skip('article type "' .. w.article_type .. '"')
			else
				local types = writing.article_types(w.journal_key)
				local index = index_of(types, w.article_type)
				if index == nil then
					skip('article type "' .. w.article_type .. '"')
				else
					panel.choose(state, 'article_type', index)
				end
			end
		end
	elseif state.kind == 'grant submission' then
		if w.funder ~= nil then
			local index = index_of_key(writing.funders(), 'key', w.funder)
			if index == nil then
				skip('funder "' .. w.funder .. '"')
				for _, key in ipairs(w.grant_sections or {}) do
					skip('section "' .. key .. '"')
				end
			else
				panel.choose(state, 'funder', index)
				local wanted = to_set(w.grant_sections)
				local present = {}
				if state.writing ~= nil and state.writing.grant_sections ~= nil then
					for i, entry in ipairs(state.writing.grant_sections) do
						present[entry.key] = true
						local want = wanted[entry.key] == true
						if entry.checked ~= want then
							panel.toggle(state, 'sections', i)
						end
					end
				end
				local missing = {}
				for _, key in ipairs(w.grant_sections or {}) do
					if not present[key] then
						missing[#missing + 1] = key
					end
				end
				table.sort(missing)
				for _, key in ipairs(missing) do
					skip('section "' .. key .. '"')
				end
			end
		end
	end
	if w.format ~= nil then
		local index = index_of(writing.formats(), w.format)
		if index == nil then
			skip('format "' .. w.format .. '"')
		else
			panel.choose(state, 'format', index)
		end
	end
	if type(w.options) == 'table' then
		local defs = writing.option_defs()
		local keys = {}
		for key in pairs(w.options) do
			keys[#keys + 1] = key
		end
		table.sort(keys)
		for _, key in ipairs(keys) do
			local index = index_of_key(defs, 'key', key)
			if index == nil then
				skip('option "' .. key .. '"')
			elseif state.writing ~= nil and state.writing.options[key] ~= w.options[key] then
				panel.toggle(state, 'options', index)
			end
		end
	end
end

---Capture a state's complete wizard path as a favorite (without
---persisting it). Project name and description are per-project
---and are deliberately not captured.
---@param state PhorgePanelState
---@param name string
---@return PhorgeFavorite|nil favorite, string|nil error
function M.capture(state, name)
	if type(name) ~= 'string' then
		return nil, 'favorite name must be a string'
	end
	local trimmed = name:match('^%s*(.-)%s*$')
	if trimmed == '' or #trimmed > NAME_MAX then
		return nil, 'favorite name must be 1-' .. NAME_MAX .. ' characters'
	end
	if state.kind == nil then
		return nil, 'choose a kind first'
	end
	local fav = { kind = state.kind, lane = state.lane, mcps = {}, name = trimmed, skills = {} }
	if writing.is_writing_kind(state.kind) then
		if state.writing == nil then
			return nil, 'choose a kind first'
		end
		local w = state.writing
		local options = {}
		for key, value in pairs(w.options or {}) do
			options[key] = value
		end
		local sections = {}
		for _, entry in ipairs(w.grant_sections or {}) do
			if entry.checked then
				sections[#sections + 1] = entry.key
			end
		end
		fav.writing = {
			article_type = w.article_type,
			format = w.format,
			funder = w.funder,
			grant_sections = sections,
			journal_key = w.journal_key,
			options = options,
		}
		return fav, nil
	end
	if state.selected_cell == nil then
		return nil, 'choose a kind, language, and framework first'
	end
	fav.language = state.language
	fav.framework = state.framework
	fav.cell = state.selected_cell.cell
	fav.cell_path = state.selected_cell.path
	for _, section in ipairs({ 'mcps', 'skills' }) do
		local listing = state[section]
		if type(listing) == 'table' and type(listing.items) == 'table' then
			for _, item in ipairs(listing.items) do
				if item.checked then
					fav[section][#fav[section] + 1] = item.name
				end
			end
		end
	end
	return fav, nil
end

---The stored favorites, alphabetical by name.
---@return PhorgeFavorite[]
function M.list()
	local list = M.load()
	return list
end

---Load and sanitize the store. A missing store is an empty list;
---a corrupt store (unreadable, unparseable, wrong shape) degrades
---to the valid entries with notices naming what was dropped —
---never an error.
---@return PhorgeFavorite[] favorites, string[] notices
function M.load()
	local path = M.path()
	local text = read_file(path)
	if text == nil then
		return {}, {}
	end
	local codec = json_codec()
	if codec == nil then
		return {}, { 'favorites store unreadable (no JSON codec) — starting empty' }
	end
	local ok, decoded = pcall(codec.decode, text)
	if not ok or type(decoded) ~= 'table' or type(decoded.favorites) ~= 'table' then
		return {}, { 'favorites store unreadable — starting empty' }
	end
	local favorites = {}
	local notices = {}
	for index, entry in ipairs(decoded.favorites) do
		if #favorites >= FAVORITES_MAX then
			notices[#notices + 1] = 'favorites store exceeds ' .. FAVORITES_MAX .. ' entries — tail dropped'
			break
		end
		local fav = sanitize(entry)
		if fav == nil then
			local label = type(entry) == 'table' and type(entry.name) == 'string' and entry.name or ('#' .. index)
			notices[#notices + 1] = 'dropped corrupt favorite entry: ' .. label
		else
			favorites[#favorites + 1] = fav
		end
	end
	table.sort(favorites, function(a, b)
		return a.name < b.name
	end)
	return favorites, notices
end

---The store path: the override when set, else the file this
---module owns under stdpath('data').
---@return string
function M.path()
	if path_override ~= nil then
		return path_override
	end
	local base = '/tmp'
	if type(vim) == 'table' and type(vim.fn) == 'table' and type(vim.fn.stdpath) == 'function' then
		base = vim.fn.stdpath('data')
	end
	return base .. '/phorge/favorites.json'
end

---Remove a favorite by name and persist the store.
---@param name string
---@return boolean removed, string|nil error
function M.remove(name)
	local list = M.list()
	local kept = {}
	local removed = false
	for _, existing in ipairs(list) do
		if existing.name == name then
			removed = true
		else
			kept[#kept + 1] = existing
		end
	end
	if not removed then
		return false, nil
	end
	local ok, err = save_all(kept)
	if not ok then
		return false, err
	end
	return true, nil
end

---Redirect the store (specs and probes only; nil restores the
---default path).
---@param path string|nil
function M.set_path(path)
	assert(path == nil or type(path) == 'string', 'store path must be a string or nil')
	path_override = path
end

---One-line summary of a preset for its panel row: kind/framework
---for cell kinds, kind/format for writing kinds.
---@param fav PhorgeFavorite
---@return string
function M.summary(fav)
	if writing.is_writing_kind(fav.kind) then
		if fav.writing ~= nil and fav.writing.format ~= nil then
			return fav.kind .. ' · ' .. fav.writing.format
		end
		return fav.kind
	end
	if fav.framework ~= nil then
		return fav.kind .. ' · ' .. (fav.language or '') .. '/' .. fav.framework
	end
	return fav.kind
end

return M
