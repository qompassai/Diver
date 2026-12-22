-- tests/busted/unit/project_phorge_panel_spec.lua
-- Spec for project.phorge.panel: the pure panel state machine.
-- 24 validation + 22 adversarial = 46 tests.
-- Wizard redesign 2026-12-15: sections are now wizard steps
-- (platform, output, …) and render_lines shows one step's
-- screen plus the breadcrumb; the tests below that named the
-- old kind-first flow were updated to the step vocabulary in
-- the same act — each updated assertion is marked WIZARD.
-- Layout cure 2026-12-15: the detail card renders above the
-- choice rows; the ordering tests are marked LAYOUT.
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_panel_spec.lua

local panel = require('project.phorge.panel')
local writing = require('project.phorge.writing')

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

---Choose one of the built-in writing kinds by name. The
---fixture carries two cell kinds (web app, script); the
---writing kinds follow them in the panel's kind list.
local function choose_writing_kind(state, name)
	local index = name == 'research manuscript' and 3 or 4
	panel.choose(state, 'kind', index)
	assert.are.equal(name, state.kind)
	return state
end

---A manuscript state with journal + article type + format
---chosen; the name steps are the caller's.
local function manuscript_state()
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	choose_writing_kind(state, 'research manuscript')
	local journals = writing.journals()
	local jgme = nil
	for i, entry in ipairs(journals) do
		if entry.key == 'jgme' then
			jgme = i
		end
	end
	assert.is_not_nil(jgme)
	panel.choose(state, 'journal', jgme)
	panel.choose(state, 'article_type', index_of(writing.article_types('jgme'), 'Original Research'))
	panel.choose(state, 'format', index_of(writing.formats(), 'markdown'))
	return state
end

local function complete_state()
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	panel.choose(state, 'kind', 1) -- web app (taxonomy order)
	panel.choose(state, 'language', 1)
	panel.choose(state, 'framework', 1) -- axum (sorted before clap)
	panel.choose(state, 'cell', 1)
	state.name = 'demo'
	state.name_status = { status = 'available', detail = 'ok' }
	return state
end

describe('project.phorge.panel validation', function()
	it('starts on the platform step with nothing chosen', function() -- WIZARD
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		assert.are.equal('platform', panel.sections(state)[state.section_idx])
		assert.is_nil(state.kind)
		assert.are.equal('', state.name)
	end)

	it('choosing a kind filters the language options', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.choose(state, 'kind', 1)
		assert.are.equal('web app', state.kind)
		panel.choose(state, 'language', 1) -- WIZARD: breadcrumb carries the choice
		local lines = panel.render_lines(state)
		local joined = table.concat(lines, '\n')
		assert.is_not_nil(joined:find('rust', 1, true))
	end)

	it('choosing a framework with one cell selects it outright', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.choose(state, 'kind', 2) -- script
		panel.choose(state, 'language', 1)
		panel.choose(state, 'framework', 1) -- clap, the only framework
		assert.is_not_nil(state.selected_cell)
		assert.are.equal('cli-tool', state.selected_cell.cell)
	end)

	it('offers the cell section only when a framework holds several cells', function()
		local state = complete_state()
		local found = false
		for _, name in ipairs(panel.sections(state)) do
			if name == 'cell' then
				found = true
			end
		end
		assert.is_true(found)
		assert.are.equal('web-service', state.selected_cell.cell)
	end)

	it('toggles a skill item on and off', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		state.skills = { status = 'ready', items = { { name = 'alpha' }, { name = 'beta' } }, degraded = nil }
		panel.toggle(state, 'skills', 2)
		assert.is_true(state.skills.items[2].checked)
		assert.is_nil(state.skills.items[1].checked)
		panel.toggle(state, 'skills', 2)
		assert.is_false(state.skills.items[2].checked)
	end)

	it('clamps movement to the item range', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.move(state, 99)
		assert.are.equal(4, state.cursor) -- WIZARD: desktop + web + mobile (unavailable) + writing platform rows
		panel.move(state, -99)
		assert.are.equal(1, state.cursor)
	end)

	it('cycles sections with goto_section', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.goto_section(state, 1)
		assert.are.equal('output', panel.sections(state)[state.section_idx]) -- WIZARD
		panel.goto_section(state, 1)
		assert.are.equal('language', panel.sections(state)[state.section_idx])
		panel.goto_section(state, -1)
		panel.goto_section(state, -1)
		assert.are.equal('platform', panel.sections(state)[state.section_idx]) -- WIZARD
	end)

	it('shows icons in the rendered panel and no OS segment in the title', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		state.os = { glyph = 'X', hl = 'IconsAzure', key = 'arch', label = 'Arch Linux' }
		local lines, _, spans = panel.render_lines(state)
		local joined = table.concat(lines, '\n')
		-- Owner ruling 2026-12-13: the title is logo + catalogue
		-- sha only; a set state.os must not leak into it.
		assert.is_nil(joined:find('Arch Linux', 1, true))
		assert.is_not_nil(lines[1]:find('deadbeef', 1, true))
		assert.is_not_nil(joined:find('Web', 1, true)) -- WIZARD: the platform row
		assert.are.equal('title', spans[1].role)
	end)

	it('renders the detail card above the choice rows', function() -- LAYOUT
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		local lines, cursor_line = panel.render_lines(state)
		assert.is_not_nil(lines[cursor_line]:find('Desktop', 1, true))
		local card_at = nil
		for i, line in ipairs(lines) do
			if line:find('Programs that run on this machine', 1, true) then
				card_at = i
				break
			end
		end
		assert.is_not_nil(card_at)
		assert.is_true(card_at < cursor_line)
	end)

	it('moves the card with the cursor, still above the rows', function() -- LAYOUT
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.move(state, 1) -- highlight Web
		local lines, cursor_line = panel.render_lines(state)
		assert.is_not_nil(lines[cursor_line]:find('Web', 1, true))
		local card_at = nil
		for i, line in ipairs(lines) do
			if line:find('Programs that run in a browser', 1, true) then
				card_at = i
				break
			end
		end
		assert.is_not_nil(card_at)
		assert.is_true(card_at < cursor_line)
	end)

	it('renders the docs section with body lines when toggled on', function()
		local state = complete_state()
		state.docs_on = true
		state.docs = {
			active = 1,
			cell = state.selected_cell,
			files = { 'README.md', 'docs/FRAMEWORK-CHOICE.md' },
			status = 'ready',
			text = 'line one\nline two',
		}
		local names = {}
		for _, name in ipairs(panel.sections(state)) do
			names[#names + 1] = name
		end
		assert.are.equal('docs', names[#names])
		state.section_idx = #names -- WIZARD: one screen per step; render the docs step
		local joined = table.concat(panel.render_lines(state), '\n')
		assert.is_not_nil(joined:find('FRAMEWORK-CHOICE', 1, true))
		assert.is_not_nil(joined:find('line two', 1, true))
	end)

	it('can_generate opens only for a complete state', function()
		local ok, reason = panel.can_generate(panel.new_state(fixture_cells(), 'deadbeefcafe'))
		assert.is_false(ok)
		assert.is_not_nil(reason)
		assert.is_true(panel.can_generate(complete_state()))
	end)
	it('offers the manuscript sections for the research manuscript kind', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		choose_writing_kind(state, 'research manuscript')
		assert.is_not_nil(state.writing)
		for key in pairs(writing.default_options()) do
			assert.is_true(state.writing.options[key])
		end
		local names = panel.sections(state)
		assert.are.same({ 'platform', 'output', 'journal', 'article_type', 'format', 'options', 'name', 'lane' }, names) -- WIZARD
	end)

	it('walks a manuscript to can_generate once named', function()
		local state = manuscript_state()
		local ok, reason = panel.can_generate(state)
		assert.is_false(ok)
		assert.is_not_nil(reason:find('name', 1, true))
		state.name = 'my-paper'
		state.name_status = { status = 'available', detail = 'ok' }
		assert.is_true(panel.can_generate(state))
	end)

	it('walks a grant with funder sections all checked by default', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		choose_writing_kind(state, 'grant submission')
		assert.are.same({ 'platform', 'output', 'funder', 'sections', 'format', 'options', 'name', 'lane' }, panel.sections(state)) -- WIZARD
		panel.choose(state, 'funder', index_of({ 'generic', 'nih', 'nsf', 'dod' }, 'nih'))
		assert.are.equal(5, #state.writing.grant_sections)
		for _, entry in ipairs(state.writing.grant_sections) do
			assert.is_true(entry.checked)
		end
		panel.toggle(state, 'sections', 1)
		assert.is_false(state.writing.grant_sections[1].checked)
		assert.is_true(state.writing.grant_sections[2].checked)
	end)

	it('toggles a writing option off and back on', function()
		local state = manuscript_state()
		local defs = writing.option_defs()
		local css = nil
		for i, def in ipairs(defs) do
			if def.key == 'css' then
				css = i
			end
		end
		assert.is_not_nil(css)
		panel.toggle(state, 'options', css)
		assert.is_false(state.writing.options.css)
		panel.toggle(state, 'options', css)
		assert.is_true(state.writing.options.css)
	end)

	it('clears the writing state when a cell kind is chosen again', function()
		local state = manuscript_state()
		panel.choose(state, 'kind', 1)
		assert.are.equal('web app', state.kind)
		assert.is_nil(state.writing)
		assert.are.equal('output', panel.sections(state)[2]) -- WIZARD
		assert.are.equal('language', panel.sections(state)[3]) -- WIZARD
	end)
	it('returns the byte column of the selected row icon', function()
		local state = manuscript_state()
		panel.goto_section(state, 2) -- WIZARD: journal (platform, output precede it)
		local jgme = nil
		for i, entry in ipairs(writing.journals()) do
			if entry.key == 'jgme' then
				jgme = i
			end
		end
		assert.is_not_nil(jgme)
		state.cursor = jgme
		local lines, cursor_line, _, cursor_col = panel.render_lines(state)
		assert.are.equal(8, cursor_col) -- bytes: '▸'(3) + ' ' + '●'(3) + ' '
		local line = lines[cursor_line]
		assert.is_not_nil(line:find('Journal of Graduate Medical Education', 1, true))
		assert.are.equal(0xF3, line:byte(cursor_col + 1)) -- first byte of the four-byte journal glyph
		-- an icon-less row reports its marker column instead
		panel.goto_section(state, 3) -- WIZARD: options (journal, article_type, format precede it from here)
		state.cursor = 1
		local _, _, _, options_col = panel.render_lines(state)
		assert.are.equal(4, options_col) -- bytes: '▸'(3) + ' '
	end)
end)

describe('project.phorge.panel adversarial', function()
	it('ignores an out-of-range choice', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.choose(state, 'kind', 99)
		assert.is_nil(state.kind)
		panel.choose(state, 'kind', 0)
		assert.is_nil(state.kind)
	end)

	it('ignores a choice on an unknown section', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.choose(state, 'nonsense', 1)
		assert.is_nil(state.kind)
	end)

	it('ignores a toggle while the listing is still loading', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.toggle(state, 'skills', 1)
		assert.are.same({}, state.skills.items)
	end)

	it('an empty catalogue yields a named can_generate refusal', function()
		local state = panel.new_state({}, 'deadbeefcafe')
		local ok, reason = panel.can_generate(state)
		assert.is_false(ok)
		assert.is_not_nil(reason:find('kind', 1, true))
	end)

	it('rendering an empty state still yields lines and a sane cursor', function()
		local state = panel.new_state({}, 'deadbeefcafe')
		local lines, cursor = panel.render_lines(state)
		assert.is_true(#lines > 0)
		assert.is_true(cursor >= 1 and cursor <= #lines)
	end)

	it('changing the kind resets every dependent choice', function()
		local state = complete_state()
		panel.choose(state, 'kind', 2)
		assert.are.equal('script', state.kind)
		assert.is_nil(state.language)
		assert.is_nil(state.framework)
		assert.is_nil(state.selected_cell)
	end)

	it('a taken name refuses generation with the checker detail', function()
		local state = complete_state()
		state.name_status = { status = 'taken', detail = 'already exists' }
		local ok, reason = panel.can_generate(state)
		assert.is_false(ok)
		assert.is_not_nil(reason:find('already exists', 1, true))
	end)

	it('bounds the docs body and names the remainder', function()
		local state = complete_state()
		state.docs_on = true
		local body = {}
		for i = 1, 40 do
			body[#body + 1] = 'doc line ' .. i
		end
		state.docs = {
			active = 1,
			cell = state.selected_cell,
			files = { 'README.md' },
			status = 'ready',
			text = table.concat(body, '\n'),
		}
		state.section_idx = #panel.sections(state) -- WIZARD: render the docs step
		local joined = table.concat(panel.render_lines(state), '\n')
		assert.is_not_nil(joined:find('doc line 30', 1, true))
		assert.is_nil(joined:find('doc line 31', 1, true))
		assert.is_not_nil(joined:find('10 more lines', 1, true))
	end)

	it('keeps the docs section hidden until toggled and ignores stray doc choices', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		for _, name in ipairs(panel.sections(state)) do
			assert.are_not.equal('docs', name)
		end
		panel.choose(state, 'docs', 3)
		assert.are.equal(1, state.docs.active)
	end)

	it('keeps exactly one chosen value per single-choice section', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.choose(state, 'kind', 1)
		panel.choose(state, 'kind', 2)
		assert.are.equal('script', state.kind)
	end)

	it('refuses generation for a manuscript with no article type', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		choose_writing_kind(state, 'research manuscript')
		panel.choose(state, 'journal', 1)
		panel.choose(state, 'format', 1)
		state.name = 'my-paper'
		state.name_status = { status = 'available', detail = 'ok' }
		local ok, reason = panel.can_generate(state)
		assert.is_false(ok)
		assert.is_not_nil(reason:find('article type', 1, true))
	end)

	it('ignores an article-type choice before any journal is chosen', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		choose_writing_kind(state, 'research manuscript')
		panel.choose(state, 'article_type', 1)
		assert.is_nil(state.writing.article_type)
	end)

	it('ignores out-of-range journal and format choices', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		choose_writing_kind(state, 'research manuscript')
		panel.choose(state, 'journal', 999)
		assert.is_nil(state.writing.journal_key)
		panel.choose(state, 'format', 0)
		assert.is_nil(state.writing.format)
	end)

	it('ignores option toggles when no writing kind is active', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		panel.toggle(state, 'options', 1)
		panel.toggle(state, 'sections', 1)
		assert.is_nil(state.writing)
	end)

	it('keeps the article type when the same journal is chosen twice', function()
		local state = manuscript_state()
		local journals = writing.journals()
		local jgme = nil
		for i, entry in ipairs(journals) do
			if entry.key == 'jgme' then
				jgme = i
			end
		end
		panel.choose(state, 'journal', jgme)
		assert.are.equal('Original Research', state.writing.article_type)
	end)

	it('keeps the cursor column byte-exact on multi-byte icons and empty sections', function()
		local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
		state.cursor = 4 -- WIZARD: the Writing platform row, whose icon is four bytes wide
		local lines, cursor_line, _, cursor_col = panel.render_lines(state)
		assert.are.equal(8, cursor_col)
		assert.are.equal(0xF3, lines[cursor_line]:byte(cursor_col + 1))
		-- a section with no rows degrades to the title origin
		local empty = panel.new_state(fixture_cells(), 'deadbeefcafe')
		choose_writing_kind(empty, 'research manuscript')
		panel.goto_section(empty, 3) -- WIZARD: article_type (platform, output, journal precede it): empty until a journal is chosen
		local _, empty_line, _, empty_col = panel.render_lines(empty)
		assert.are.equal(1, empty_line)
		assert.are.equal(0, empty_col)
	end)
end)

-- ── Keys, skills loading, and relevance (2026-12-13 lane) ────────
-- 6 validation + 6 adversarial. The driven-panel tests install a
-- fake vim surface (the busted stub's vim.api is empty) that
-- captures the buffer-local key handlers panel.open registers, so
-- "feeding a key" invokes exactly the handler the panel bound.

local favorites = require('project.phorge.favorites')

---Install the fake vim surface panel.open needs; returns the
---captured key handlers and their keymap options, by lhs.
local function fake_vim_install()
	local handlers = {}
	local opts_by_lhs = {}
	vim.api.nvim_buf_clear_namespace = function() end
	vim.api.nvim_buf_is_valid = function()
		return true
	end
	vim.api.nvim_buf_set_extmark = function() end
	vim.api.nvim_buf_set_lines = function() end
	vim.api.nvim_create_buf = function()
		return 41
	end
	vim.api.nvim_create_namespace = function()
		return 7
	end
	vim.api.nvim_open_win = function()
		return 42
	end
	vim.api.nvim_set_hl = function() end
	vim.api.nvim_win_close = function() end
	vim.api.nvim_win_is_valid = function()
		return true
	end
	vim.api.nvim_win_set_cursor = function() end
	vim.bo = setmetatable({}, {
		__index = function()
			return {}
		end,
	})
	vim.keymap = {
		set = function(_, lhs, rhs, opts)
			handlers[lhs] = rhs
			opts_by_lhs[lhs] = opts
		end,
	}
	vim.o = { columns = 120, lines = 50 }
	vim.wo = setmetatable({}, {
		__index = function()
			return {}
		end,
	})
	return handlers, opts_by_lhs
end

---Open a panel over fixture assists whose list_skills counts its
---calls and answers synchronously with the given items.
local function driven_panel(skill_items, degraded)
	local handlers, opts_by_lhs = fake_vim_install()
	local calls = { skills = 0 }
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	local ctx = {
		assists = {
			check_name = function(_, callback)
				callback({ detail = 'ok', status = 'ok' })
			end,
			fetch_questions = function(_, callback)
				callback(nil)
			end,
			list_mcps = function(callback)
				callback({ degraded = nil, items = {} })
			end,
			list_skills = function(callback)
				calls.skills = calls.skills + 1
				callback({ degraded = degraded, items = skill_items })
			end,
		},
		lane_roots = {},
		on_generate = function() end,
	}
	panel.open(state, ctx)
	return state, handlers, calls, opts_by_lhs
end

---Tab forward until the skills section is current.
local function feed_until_skills(handlers, state)
	for _ = 1, 8 do
		if panel.sections(state)[state.section_idx] == 'skills' then
			return
		end
		handlers['<Tab>']()
	end
	error('skills section not reached')
end

---Names of a presented-skills list, in order.
local function presented_names(state)
	local names = {}
	for _, item in ipairs(panel.presented_skills(state)) do
		names[#names + 1] = item.name
	end
	return names
end

---A ready skills state over the given items, kind set directly
---(the pure presentation surface does not need a walked wizard).
local function skills_state(kind, items)
	local state = panel.new_state(fixture_cells(), 'deadbeefcafe')
	state.kind = kind
	state.skills = { degraded = nil, items = items, show_all = false, status = 'ready' }
	return state
end

describe('project.phorge.panel keys and skills loading validation', function()
	it('moves the selection with j, k, Down, and Up in a driven panel', function()
		local state, handlers, _, opts_by_lhs = driven_panel({}, nil)
		assert.is_not_nil(handlers['<Down>'])
		assert.is_not_nil(handlers['<Up>'])
		assert.are.equal(41, opts_by_lhs['j'].buffer)
		assert.are.equal(1, state.cursor)
		handlers['j']()
		assert.are.equal(2, state.cursor)
		handlers['<Down>']()
		assert.are.equal(3, state.cursor)
		handlers['k']()
		assert.are.equal(2, state.cursor)
		handlers['<Up>']()
		assert.are.equal(1, state.cursor)
	end)

	it('performs no skills call at open and exactly one on the load key', function()
		local items = { { detail = 'Desktop widgets in Rust', name = 'rust-desktop-toolkit' } }
		local state, handlers, calls = driven_panel(items, 'bloch unavailable — local scan')
		assert.are.equal(0, calls.skills)
		assert.are.equal('not_loaded', state.skills.status)
		local joined = table.concat(panel.render_lines(state), '\n')
		assert.is_not_nil(joined:find('(press l to load skills)', 1, true))
		feed_until_skills(handlers, state)
		handlers['<Space>']() -- toggling an unloaded listing is a no-op
		assert.are.equal(0, calls.skills)
		handlers['l']()
		assert.are.equal(1, calls.skills)
		assert.are.equal('ready', state.skills.status)
		joined = table.concat(panel.render_lines(state), '\n')
		assert.is_not_nil(joined:find('bloch unavailable', 1, true))
		handlers['l']() -- a second press is a no-op, not a second call
		assert.are.equal(1, calls.skills)
	end)

	it('applies a favorite skill when the listing loads on the key', function()
		local items = { { name = 'rust-desktop-toolkit' }, { name = 'other-skill' } }
		local state, handlers = driven_panel(items, nil)
		local fav = {
			cell = 'web-service',
			framework = 'axum',
			kind = 'web app',
			lane = 'qompass',
			language = 'rust',
			mcps = {},
			name = 'preset',
			skills = { 'rust-desktop-toolkit' },
		}
		local skipped = favorites.apply(fav, state)
		assert.are.same({}, skipped)
		assert.are.same({ 'rust-desktop-toolkit' }, state.favorites_pending.skills)
		feed_until_skills(handlers, state)
		handlers['l']()
		assert.is_nil(state.favorites_pending)
		local selection = panel.selection(state)
		assert.are.equal(1, #selection.skills)
		assert.are.equal('rust-desktop-toolkit', selection.skills[1].name)
	end)

	it('presents desktop-relevant skills first and show-all restores the full set', function()
		local state = skills_state('desktop', {
			{ detail = 'Salesforce org provisioning', name = 'salesforce-arch' },
			{ detail = 'Build desktop application widgets', name = 'desktop-widgets' },
			{ detail = 'Video trimming tools', name = 'video-editor' },
			{ detail = 'Theming for desktop shells', name = 'gtk-desktop-theme' },
		})
		assert.are.same({ 'desktop-widgets', 'gtk-desktop-theme' }, presented_names(state))
		panel.toggle_skills_view(state)
		assert.are.same(
			{ 'desktop-widgets', 'gtk-desktop-theme', 'salesforce-arch', 'video-editor' },
			presented_names(state)
		)
	end)

	it('refines relevance by language and framework token counts', function()
		local state = skills_state('web app', {
			{ detail = 'web tooling', name = 'generic-web' },
			{ detail = 'web apps in rust', name = 'rust-web' },
			{ name = 'axum-rust-web' },
		})
		state.language = 'rust'
		state.framework = 'axum'
		assert.are.same({ 'axum-rust-web', 'rust-web', 'generic-web' }, presented_names(state))
	end)

	it('loads unfiltered before a kind is chosen and says so', function()
		local state = skills_state(nil, { { name = 'zeta-skill' }, { name = 'alpha-skill' } })
		assert.are.same({ 'alpha-skill', 'zeta-skill' }, presented_names(state))
		local joined = table.concat(panel.render_lines(state), '\n')
		assert.is_not_nil(joined:find('all skills shown (choose a kind to filter by relevance)', 1, true))
	end)
end)

describe('project.phorge.panel keys and skills loading adversarial', function()
	it('matches a skill with no description on its name alone', function()
		local state = skills_state('desktop', {
			{ name = 'desktop-notes' },
			{ detail = 'unrelated words here', name = 'plain-journal' },
		})
		assert.are.same({ 'desktop-notes' }, presented_names(state))
	end)

	it('names the show-all key when no skill matches the kind', function()
		local state = skills_state('desktop', {
			{ detail = 'Salesforce org provisioning', name = 'salesforce-arch' },
			{ detail = 'Video trimming tools', name = 'video-editor' },
		})
		assert.are.same({}, presented_names(state))
		local joined = table.concat(panel.render_lines(state), '\n')
		assert.is_not_nil(joined:find('(no skills match this kind — press a to show all)', 1, true))
		panel.toggle_skills_view(state)
		assert.are.same({ 'salesforce-arch', 'video-editor' }, presented_names(state))
	end)

	it('keeps checks made in either view across view switches', function()
		local state = skills_state('desktop', {
			{ detail = 'Build desktop application widgets', name = 'desktop-widgets' },
			{ detail = 'Video trimming tools', name = 'video-editor' },
		})
		panel.toggle(state, 'skills', 1) -- desktop-widgets, in the relevant view
		panel.toggle_skills_view(state) -- show all
		panel.toggle(state, 'skills', 2) -- video-editor, irrelevant but reachable
		panel.toggle_skills_view(state) -- back to relevant only
		assert.are.same({ 'desktop-widgets' }, presented_names(state))
		local names = {}
		for _, item in ipairs(panel.selection(state).skills) do
			names[#names + 1] = item.name
		end
		table.sort(names)
		assert.are.same({ 'desktop-widgets', 'video-editor' }, names)
	end)

	it('ignores the load key outside the skills section', function()
		local state, handlers, calls = driven_panel({ { name = 'any-skill' } }, nil)
		handlers['l']() -- still on the kind section
		handlers['a']() -- the view toggle is skills-only too
		assert.are.equal(0, calls.skills)
		assert.are.equal('not_loaded', state.skills.status)
		assert.is_false(state.skills.show_all)
	end)

	it('orders equal scores by name regardless of input order', function()
		local state = skills_state('desktop', {
			{ name = 'b-desktop' },
			{ name = 'a-desktop' },
		})
		assert.are.same({ 'a-desktop', 'b-desktop' }, presented_names(state))
	end)

	it('treats an out-of-range skills toggle as a no-op', function()
		local state = skills_state('desktop', { { name = 'desktop-widgets' } })
		panel.toggle(state, 'skills', 99)
		assert.is_nil(state.skills.items[1].checked)
		panel.toggle(state, 'skills', 0)
		assert.is_nil(state.skills.items[1].checked)
	end)
end)
