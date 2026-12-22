-- tests/busted/unit/project_phorge_favorites_spec.lua
-- Spec for project.phorge.favorites: the preset store, the apply
-- machinery, and the panel's Favorites section.
-- 11 validation + 8 adversarial = 19 tests.
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_favorites_spec.lua

local stub = require('helpers.a2a_stub')
stub.install()

local favorites = require('project.phorge.favorites')
local manifest = require('project.phorge.manifest')
local panel = require('project.phorge.panel')
local writing = require('project.phorge.writing')

local STORE_PATH = '/tmp/phorge_favorites_spec_store.json'

local function cell(kind, language, framework, name)
	return {
		cell = name,
		framework = framework,
		kind = kind,
		language = language,
		path = 'cells/' .. language .. '/templates/' .. framework .. '/' .. name,
	}
end

local function fixture_cells()
	return {
		cell('web app', 'rust', 'axum', 'web-service'),
		cell('web app', 'rust', 'axum', 'web-alt'),
		cell('web app', 'rust', 'clap', 'cli-tool'),
		cell('script', 'rust', 'clap', 'cli-tool'),
	}
end

---Index of a value in a list (1-based), failing loudly.
local function index_of(list, value)
	for i, entry in ipairs(list) do
		if entry == value then
			return i
		end
	end
	error('value not in list: ' .. tostring(value))
end

---Index of the entry whose key field equals value.
local function index_of_key(list, key, value)
	for i, entry in ipairs(list) do
		if entry[key] == value then
			return i
		end
	end
	error('key not in list: ' .. tostring(value))
end

---Whether a list of strings contains a value.
local function contains(list, value)
	for _, entry in ipairs(list) do
		if entry == value then
			return true
		end
	end
	return false
end

---Names of the checked items in one listing.
local function checked_names(listing)
	local out = {}
	for _, item in ipairs(listing.items) do
		if item.checked then
			out[#out + 1] = item.name
		end
	end
	return out
end

---A fresh listing in the ready state, nothing checked.
local function ready_listing(names)
	local items = {}
	for _, name in ipairs(names) do
		items[#items + 1] = { checked = false, name = name }
	end
	return { items = items, status = 'ready' }
end

---A fully walked cell state: web app / rust / axum / web-alt,
---skills alpha+gamma checked, MCP srv-one checked, lane ntranch.
local function cell_state()
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	panel.choose(state, 'kind', 1)
	panel.choose(state, 'language', 1)
	panel.choose(state, 'framework', 1)
	panel.choose(state, 'cell', 2)
	state.skills = ready_listing({ 'alpha', 'beta', 'gamma' })
	-- The fixture skills carry no relevance signal for the walked
	-- context, so the walked state presents them via show-all (the
	-- 'a' view); the toggles below address presented rows.
	state.skills.show_all = true
	panel.toggle(state, 'skills', 1)
	panel.toggle(state, 'skills', 3)
	state.mcps = ready_listing({ 'srv-one', 'srv-two' })
	panel.toggle(state, 'mcps', 1)
	panel.choose(state, 'lane', 2)
	return state
end

---A fresh state whose listings are ready and unchecked, ready
---for an apply.
local function fresh_apply_state(cells)
	local state = panel.new_state(cells or fixture_cells(), 'deadbeefcafe')
	state.skills = ready_listing({ 'alpha', 'beta', 'gamma' })
	state.mcps = ready_listing({ 'srv-one', 'srv-two' })
	return state
end

---A fully walked manuscript state: JGME, Original Research,
---markdown, the css option off, lane ntranch.
local function manuscript_state()
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	panel.choose(state, 'kind', 3)
	panel.choose(state, 'journal', index_of_key(writing.journals(), 'key', 'jgme'))
	panel.choose(state, 'article_type', index_of(writing.article_types('jgme'), 'Original Research'))
	panel.choose(state, 'format', index_of(writing.formats(), 'markdown'))
	panel.toggle(state, 'options', index_of_key(writing.option_defs(), 'key', 'css'))
	panel.choose(state, 'lane', 2)
	return state
end

---A fully walked grant state: NIH with innovation unchecked,
---latex format, lane qompass.
local function grant_state()
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	panel.choose(state, 'kind', 4)
	panel.choose(state, 'funder', index_of_key(writing.funders(), 'key', 'nih'))
	local sections = state.writing.grant_sections
	panel.toggle(state, 'sections', index_of_key(sections, 'key', 'innovation'))
	panel.choose(state, 'format', index_of(writing.formats(), 'latex'))
	return state
end

---Checked grant-section keys of a writing state, in order.
local function checked_section_keys(state)
	local out = {}
	for _, entry in ipairs(state.writing.grant_sections or {}) do
		if entry.checked then
			out[#out + 1] = entry.key
		end
	end
	return out
end

---The cell manifest text generate.lua would write for a state,
---built from panel.selection through generate's own field mapping.
local function cell_manifest_text(state)
	local selection = panel.selection(state)
	local chosen_cell = selection.cell
	local skill_names, mcp_names = {}, {}
	for _, item in ipairs(selection.skills) do
		skill_names[#skill_names + 1] = item.name
	end
	for _, item in ipairs(selection.mcps) do
		mcp_names[#mcp_names + 1] = item.name
	end
	local degradations = {}
	for key, value in pairs(selection.degradations) do
		if value ~= nil then
			degradations[key] = value
		end
	end
	return manifest.write({
		cell = {
			framework = chosen_cell.framework,
			freeze = chosen_cell.freeze or '',
			kind = chosen_cell.kind or '',
			language = chosen_cell.language,
			name = chosen_cell.cell,
			path = chosen_cell.path,
			ref = chosen_cell.ref or '',
			wannier_sha = selection.sha or '',
		},
		choices = {
			account = 'qompassai',
			description = selection.description or '',
			lane = selection.lane,
			project_name = selection.name,
		},
		degradations = degradations,
		keymaps = {},
		mcps = { chosen = mcp_names },
		skills = { chosen = skill_names, linked = {} },
		version = '1',
	})
end

---The writing manifest text generate.lua would write for a state.
local function writing_manifest_text(state)
	local selection = panel.selection(state)
	local spec = selection.writing
	local section = { format = spec.format, kind = spec.kind }
	if spec.journal_key ~= nil then
		section.journal = spec.journal_key
		section.journal_name = spec.journal_name or spec.journal_key
		section.article_type = spec.article_type or ''
	end
	if spec.funder ~= nil then
		section.funder = spec.funder
		section.sections = spec.grant_sections or {}
	end
	for key, value in pairs(spec.options or {}) do
		section[key] = value and 'true' or 'false'
	end
	return manifest.write({
		choices = {
			account = 'qompassai',
			description = selection.description or '',
			lane = selection.lane,
			project_name = selection.name,
		},
		degradations = {},
		keymaps = {},
		mcps = { chosen = {} },
		skills = { chosen = {}, linked = {} },
		version = '1',
		writing = section,
	})
end

---Name both states identically so their manifests can compare.
local function name_both(a, b)
	for _, state in ipairs({ a, b }) do
		state.name = 'demo'
		state.name_status = { detail = 'ok', status = 'available' }
	end
end

describe('project.phorge.favorites validation', function()
	before_each(function()
		os.remove(STORE_PATH)
		favorites.set_path(STORE_PATH)
	end)

	after_each(function()
		os.remove(STORE_PATH)
		favorites.set_path(nil)
	end)

	it('round-trips a saved favorite through the store on disk', function()
		local state = cell_state()
		local saved, err = favorites.add(state, 'cell preset')
		assert.is_nil(err)
		assert.is_not_nil(saved)
		local handle = io.open(STORE_PATH, 'r')
		assert.is_not_nil(handle)
		handle:close()
		local list = favorites.list()
		assert.are.equal(1, #list)
		assert.are.same(saved, list[1])
	end)

	it('replaces a favorite saved over an existing name', function()
		local state = cell_state()
		local _, _, replaced_first = favorites.add(state, 'preset')
		assert.is_false(replaced_first)
		panel.choose(state, 'lane', 1)
		local saved, _, replaced = favorites.add(state, 'preset')
		assert.is_true(replaced)
		assert.are.equal('qompass', saved.lane)
		assert.are.equal(1, #favorites.list())
	end)

	it('removes a favorite by name and reports a missing one', function()
		favorites.add(cell_state(), 'one')
		favorites.add(manuscript_state(), 'two')
		local removed, err = favorites.remove('one')
		assert.is_nil(err)
		assert.is_true(removed)
		local list = favorites.list()
		assert.are.equal(1, #list)
		assert.are.equal('two', list[1].name)
		local again = favorites.remove('one')
		assert.is_false(again)
	end)

	it('lists favorites alphabetical by name', function()
		favorites.add(cell_state(), 'zeta')
		favorites.add(manuscript_state(), 'alpha')
		local list = favorites.list()
		assert.are.equal('alpha', list[1].name)
		assert.are.equal('zeta', list[2].name)
	end)

	it('applies a cell favorite to a fresh state, every field', function()
		local fav = favorites.capture(cell_state(), 'cell preset')
		local fresh = fresh_apply_state()
		local skipped = favorites.apply(fav, fresh)
		assert.are.same({}, skipped)
		assert.are.equal('web app', fresh.kind)
		assert.are.equal('rust', fresh.language)
		assert.are.equal('axum', fresh.framework)
		assert.is_not_nil(fresh.selected_cell)
		assert.are.equal('web-alt', fresh.selected_cell.cell)
		assert.are.same({ 'alpha', 'gamma' }, checked_names(fresh.skills))
		assert.are.same({ 'srv-one' }, checked_names(fresh.mcps))
		assert.are.equal('ntranch', fresh.lane)
	end)

	it('applies a manuscript favorite to a fresh state, every field', function()
		local fav = favorites.capture(manuscript_state(), 'paper preset')
		local fresh = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local skipped = favorites.apply(fav, fresh)
		assert.are.same({}, skipped)
		assert.are.equal('research manuscript', fresh.kind)
		assert.are.equal('jgme', fresh.writing.journal_key)
		assert.are.equal('Original Research', fresh.writing.article_type)
		assert.are.equal('markdown', fresh.writing.format)
		assert.is_false(fresh.writing.options.css)
		assert.is_true(fresh.writing.options.latex_equations)
		assert.are.equal('ntranch', fresh.lane)
	end)

	it('applies a grant favorite to a fresh state, every field', function()
		local walked = grant_state()
		local fav = favorites.capture(walked, 'grant preset')
		local fresh = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local skipped = favorites.apply(fav, fresh)
		assert.are.same({}, skipped)
		assert.are.equal('grant submission', fresh.kind)
		assert.are.equal('nih', fresh.writing.funder)
		assert.are.same(checked_section_keys(walked), checked_section_keys(fresh))
		assert.are.equal('latex', fresh.writing.format)
		assert.are.equal('qompass', fresh.lane)
	end)

	it('renders the Favorites section iff the store is non-empty', function()
		local empty = panel.new_state(fixture_cells(), 'deadbeefcafe')
		assert.are.equal('platform', panel.sections(empty)[1]) -- WIZARD 2026-12-15: steps lead with Platform
		for _, line in ipairs(panel.render_lines(empty)) do
			assert.is_nil(line:find('Favorites', 1, true))
		end
		favorites.add(cell_state(), 'cell preset')
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.load_favorites(state)
		assert.are.equal('favorites', panel.sections(state)[1])
		local lines = panel.render_lines(state)
		local saw_header, saw_row = false, false
		for _, line in ipairs(lines) do
			if line:find('Favorites', 1, true) ~= nil then
				saw_header = true
			end
			if line:find('cell preset', 1, true) ~= nil and line:find('axum', 1, true) ~= nil then
				saw_row = true
			end
		end
		assert.is_true(saw_header)
		assert.is_true(saw_row)
	end)

	it('generates identically from an applied and a walked cell state', function()
		local walked = cell_state()
		local fav = favorites.capture(walked, 'cell preset')
		local applied = fresh_apply_state()
		favorites.apply(fav, applied)
		name_both(walked, applied)
		assert.are.equal(cell_manifest_text(walked), cell_manifest_text(applied))
	end)

	it('generates identically from an applied and a walked manuscript state', function()
		local walked = manuscript_state()
		local fav = favorites.capture(walked, 'paper preset')
		local applied = panel.new_state(fixture_cells(), 'deadbeefcafe')
		favorites.apply(fav, applied)
		name_both(walked, applied)
		assert.are.equal(writing_manifest_text(walked), writing_manifest_text(applied))
	end)

	it('captures no project name and refuses an incomplete state', function()
		local state = cell_state()
		state.name = 'demo'
		state.description = 'a per-project description'
		local fav = favorites.capture(state, '  padded name  ')
		assert.are.equal('padded name', fav.name)
		assert.is_nil(fav.description)
		local fresh = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local refused, err = favorites.capture(fresh, 'nope')
		assert.is_nil(refused)
		assert.are.equal('choose a kind first', err)
		local bad_name, name_err = favorites.capture(state, '   ')
		assert.is_nil(bad_name)
		assert.is_not_nil(name_err)
	end)
end)

describe('project.phorge.favorites adversarial', function()
	before_each(function()
		os.remove(STORE_PATH)
		favorites.set_path(STORE_PATH)
	end)

	after_each(function()
		os.remove(STORE_PATH)
		favorites.set_path(nil)
	end)

	it('degrades past corrupted store entries with notices, never an error', function()
		local valid = favorites.capture(cell_state(), 'good preset')
		local payload = vim.json.encode({
			favorites = { valid, { kind = 'web app', name = 42 }, 'garbage' },
			version = 1,
		})
		local handle = io.open(STORE_PATH, 'w')
		handle:write(payload .. '\n')
		handle:close()
		local list, notices = favorites.load()
		assert.are.equal(1, #list)
		assert.are.equal('good preset', list[1].name)
		assert.are.equal(2, #notices)
		assert.is_not_nil(notices[1]:find('dropped corrupt favorite entry', 1, true))
		local fresh = fresh_apply_state()
		local skipped = favorites.apply(list[1], fresh)
		assert.are.same({}, skipped)
		assert.are.equal('axum', fresh.framework)
	end)

	it('degrades an unreadable store file to an empty list with a notice', function()
		local handle = io.open(STORE_PATH, 'w')
		handle:write('this is not json at all')
		handle:close()
		local list, notices = favorites.load()
		assert.are.same({}, list)
		assert.are.equal(1, #notices)
		assert.is_not_nil(notices[1]:find('unreadable', 1, true))
	end)

	it('treats a missing store file as an empty list without notices', function()
		local list, notices = favorites.load()
		assert.are.same({}, list)
		assert.are.same({}, notices)
	end)

	it('skips a drifted framework and its cell, naming both', function()
		local fav = favorites.capture(cell_state(), 'cell preset')
		local drifted = {
			cell('web app', 'rust', 'clap', 'cli-tool'),
			cell('script', 'rust', 'clap', 'cli-tool'),
		}
		local fresh = fresh_apply_state(drifted)
		local skipped = favorites.apply(fav, fresh)
		assert.is_true(contains(skipped, 'framework "axum"'))
		assert.is_true(contains(skipped, 'cell "web-alt"'))
		assert.are.equal('web app', fresh.kind)
		assert.are.equal('rust', fresh.language)
		assert.is_nil(fresh.selected_cell)
	end)

	it('skips a drifted journal and its article type, naming both', function()
		local fav = favorites.capture(manuscript_state(), 'paper preset')
		fav.writing.journal_key = 'no-such-journal'
		local fresh = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local skipped = favorites.apply(fav, fresh)
		assert.is_true(contains(skipped, 'journal "no-such-journal"'))
		assert.is_true(contains(skipped, 'article type "Original Research"'))
		assert.are.equal('markdown', fresh.writing.format)
	end)

	it('skips an unknown writing option by name', function()
		local fav = favorites.capture(manuscript_state(), 'paper preset')
		fav.writing.options.bogus_option = true
		local fresh = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local skipped = favorites.apply(fav, fresh)
		assert.is_true(contains(skipped, 'option "bogus_option"'))
		assert.is_false(fresh.writing.options.css)
	end)

	it('parks listing checks while listings load, then completes them', function()
		local fav = favorites.capture(cell_state(), 'cell preset')
		local fresh = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local skipped = favorites.apply(fav, fresh)
		assert.are.same({}, skipped)
		assert.is_not_nil(fresh.favorites_pending)
		assert.are.same({ 'alpha', 'gamma' }, fresh.favorites_pending.skills)
		fresh.skills = ready_listing({ 'alpha', 'beta', 'gamma' })
		fresh.mcps = ready_listing({ 'srv-one', 'srv-two' })
		local late = favorites.apply_pending(fresh)
		assert.are.same({}, late)
		assert.is_nil(fresh.favorites_pending)
		assert.are.same({ 'alpha', 'gamma' }, checked_names(fresh.skills))
		assert.are.same({ 'srv-one' }, checked_names(fresh.mcps))
	end)

	it('never errors applying a garbage favorite', function()
		local fresh = fresh_apply_state()
		assert.are.same({ 'favorite (corrupt entry)' }, favorites.apply({}, fresh))
		assert.are.same({ 'favorite (corrupt entry)' }, favorites.apply('a string', fresh))
		assert.are.same({ 'favorite (corrupt entry)' }, favorites.apply(nil, fresh))
		assert.is_nil(fresh.kind)
	end)
end)
