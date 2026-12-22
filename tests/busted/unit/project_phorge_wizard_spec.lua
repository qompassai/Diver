-- tests/busted/unit/project_phorge_wizard_spec.lua
-- Spec for the Phorge wizard redesign (2026-12-15): axes
-- derivation, framework metadata completeness, wizard steps,
-- breadcrumb, detail cards, and reachability parity against
-- the legacy kind-based listing over the real catalogue shape.
-- 12 validation + 10 adversarial = 22 tests.
-- Layout cure 2026-12-15: display-width measurement and float
-- fit-sizing tests added (marked LAYOUT).
-- Art pass 2026-12-15: representational, centred detail-card
-- art for platforms, outputs, languages, file types, and the
-- cell step (marked ART).
-- Mobile build 2026-12-15: the slint android-app cell enrols
-- Mobile as a real platform (marked MOBILE).
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_wizard_spec.lua

local axes = require('project.phorge.axes')
local catalogue = require('project.phorge.catalogue')
local metadata = require('project.phorge.metadata')
local panel = require('project.phorge.panel')
local wizard = require('project.phorge.wizard')

---A cell in catalogue.template_cells' output shape.
local function cell(language, framework, name)
	local platform, output = axes.for_cell({ cell = name, framework = framework })
	return {
		cell = name,
		framework = framework,
		kind = nil,
		language = language,
		output = output,
		path = 'cells/' .. language .. '/templates/' .. framework .. '/' .. name,
		platform = platform,
	}
end

---The real catalogue's template shape, one cell per
---(framework, cell) pair the mirror carries.
local function real_cells()
	return {
		cell('rust', 'actix', 'web-service'),
		cell('rust', 'axum', 'web-service'),
		cell('rust', 'bevy', 'game-scene'),
		cell('rust', 'clap', 'cli-tool'),
		cell('rust', 'dioxus', 'web-app'),
		cell('rust', 'egui', 'desktop-app'),
		cell('rust', 'embassy', 'embedded-task'),
		cell('rust', 'fyrox', 'game-scene'),
		cell('rust', 'gpui', 'dual-app'),
		cell('rust', 'iced', 'desktop-app'),
		cell('rust', 'leptos', 'web-app'),
		cell('rust', 'loco', 'web-service'),
		cell('rust', 'macroquad', 'game-loop'),
		cell('rust', 'poem', 'web-service'),
		cell('rust', 'ratatui', 'tui-app'),
		cell('rust', 'relm4', 'desktop-app'),
		cell('rust', 'rmcp', 'mcp-app-server'),
		cell('rust', 'rocket', 'web-service'),
		cell('rust', 'rtic', 'embedded-task'),
		cell('rust', 'salvo', 'web-service'),
		cell('rust', 'slint', 'android-app'),
		cell('rust', 'slint', 'game-shell'),
		cell('rust', 'sycamore', 'web-app'),
		cell('rust', 'tauri', 'desktop-app'),
		cell('rust', 'uniffi', 'bindings'),
		cell('rust', 'warp', 'web-service'),
		cell('rust', 'yew', 'web-app'),
		cell('typescript', 'threejs', 'web-3d-app'),
	}
end

describe('project.phorge.wizard validation', function()
	it('derives platform and output for every mapped cell shape', function()
		assert.are.same({ 'desktop', 'application' }, { axes.for_cell({ cell = 'dual-app', framework = 'gpui' }) })
		assert.are.same({ 'web', 'service' }, { axes.for_cell({ cell = 'web-service', framework = 'axum' }) })
		assert.are.same({ 'desktop', 'mcp' }, { axes.for_cell({ cell = 'mcp-app-server', framework = 'rmcp' }) })
		assert.are.same({ 'desktop', 'library' }, { axes.for_cell({ cell = 'bindings', framework = 'uniffi' }) })
		assert.are.same({ 'desktop', 'script' }, { axes.for_cell({ cell = 'tui-app', framework = 'ratatui' }) })
		assert.are.same({ 'mobile', 'application' }, { axes.for_cell({ cell = 'android-app', framework = 'slint' }) }) -- MOBILE
	end)

	it('maps axes back to the legacy kinds', function()
		assert.are.equal('desktop', axes.kind_for('desktop', 'application'))
		assert.are.equal('web app', axes.kind_for('web', 'service'))
		assert.are.equal('MCP server', axes.kind_for('desktop', 'mcp'))
		assert.are.equal('script', axes.kind_for('desktop', 'script'))
		assert.are.equal('library', axes.kind_for('desktop', 'library'))
		assert.are.equal('mobile', axes.kind_for('mobile', 'application')) -- MOBILE
	end)

	it('offers the four platforms in order, mobile included', function() -- MOBILE
		local rows = axes.platforms_for(real_cells())
		assert.are.equal(4, #rows)
		assert.are.same({ 'desktop', 'web', 'mobile', 'writing' }, { rows[1].id, rows[2].id, rows[3].id, rows[4].id })
		assert.is_true(rows[1].available)
		assert.is_true(rows[2].available)
		assert.is_true(rows[3].available)
		assert.is_true(rows[4].available)
	end)

	it('offers desktop outputs with service unavailable and web outputs with script unavailable', function()
		local desktop = axes.outputs_for(real_cells(), 'desktop')
		local by_id = {}
		for _, row in ipairs(desktop) do
			by_id[row.id] = row.available
		end
		assert.is_true(by_id.application)
		assert.is_true(by_id.script)
		assert.is_true(by_id.library)
		assert.is_true(by_id.mcp)
		assert.is_false(by_id.service)
		local web = axes.outputs_for(real_cells(), 'web')
		local web_by_id = {}
		for _, row in ipairs(web) do
			web_by_id[row.id] = row.available
		end
		assert.is_true(web_by_id.application)
		assert.is_true(web_by_id.service)
		assert.is_false(web_by_id.script)
		local mobile = axes.outputs_for(real_cells(), 'mobile') -- MOBILE
		-- Mobile's output list (metadata.OUTPUTS_BY_PLATFORM) is
		-- application alone: the other outputs are not rows at
		-- all, rather than unavailable rows.
		assert.are.equal(1, #mobile)
		assert.are.equal('application', mobile[1].id)
		assert.is_true(mobile[1].available)
	end)

	it('walks the wizard to the android-app cell through the axes', function() -- MOBILE
		local cells = real_cells()
		assert.are.same({ 'rust' }, axes.languages_for(cells, 'mobile', 'application'))
		assert.are.same({ 'slint' }, axes.frameworks_for(cells, 'mobile', 'application', 'rust'))
		local found = axes.cells_for(cells, 'mobile', 'application', 'rust', 'slint')
		assert.are.equal(1, #found)
		assert.are.equal('android-app', found[1].cell)
	end)

	it('walks the wizard to the gpui cell through the axes', function()
		local cells = real_cells()
		assert.are.same({ 'rust' }, axes.languages_for(cells, 'desktop', 'application'))
		local frameworks = axes.frameworks_for(cells, 'desktop', 'application', 'rust')
		assert.are.same({ 'bevy', 'egui', 'fyrox', 'gpui', 'iced', 'macroquad', 'relm4', 'slint', 'tauri' }, frameworks)
		local found = axes.cells_for(cells, 'desktop', 'application', 'rust', 'gpui')
		assert.are.equal(1, #found)
		assert.are.equal('dual-app', found[1].cell)
	end)

	it('gives every framework in the catalogue shape full metadata', function()
		local seen = {}
		for _, entry in ipairs(real_cells()) do
			seen[entry.framework] = true
		end
		for framework in pairs(seen) do
			local entry = metadata.FRAMEWORKS[framework]
			assert.is_not_nil(entry, 'no metadata for framework ' .. framework)
			assert.is_true(type(entry.description) == 'string' and #entry.description > 10, framework)
			assert.is_true(type(entry.docs) == 'string' and entry.docs:match('^https://') ~= nil, framework)
			assert.is_true(type(entry.examples) == 'string' and #entry.examples > 10, framework)
			assert.is_true(type(entry.mark) == 'string' and #entry.mark == 2, framework)
		end
	end)

	it('lists the writing file types with docx and txt named unavailable', function()
		assert.are.equal(6, #metadata.FILETYPES)
		assert.are.equal('md', metadata.FILETYPES[1].ext)
		assert.is_true(metadata.FILETYPES[1].available)
		assert.are.equal('docx', metadata.FILETYPES[5].ext)
		assert.is_false(metadata.FILETYPES[5].available)
		assert.are.equal('txt', metadata.FILETYPES[6].ext)
		assert.is_false(metadata.FILETYPES[6].available)
	end)

	it('builds the programming and writing step lists', function()
		assert.are.same(
			{ 'platform', 'output', 'language', 'framework', 'skills', 'mcps', 'name', 'lane' },
			wizard.steps({ writing = false })
		)
		assert.are.same(
			{ 'platform', 'output', 'journal', 'article_type', 'format', 'options', 'name', 'lane' },
			wizard.steps({ manuscript = true, writing = true })
		)
		assert.are.same(
			{ 'platform', 'output', 'funder', 'sections', 'format', 'options', 'name', 'lane' },
			wizard.steps({ writing = true })
		)
	end)

	it('renders a breadcrumb with the current step bracketed and choices shown', function()
		local line = wizard.breadcrumb({ 'platform', 'output', 'language' }, 2, { platform = 'Desktop' })
		assert.are.equal('Platform: Desktop › [Output] › Language', line)
	end)

	it('renders a framework detail card with docs and examples', function()
		local lines = wizard.detail_lines(metadata.FRAMEWORKS.gpui, nil)
		local joined = table.concat(lines, '\n')
		assert.is_not_nil(joined:find('Gp', 1, true))
		assert.is_not_nil(joined:find('Docs: https://docs.rs/gpui', 1, true))
		assert.is_not_nil(joined:find('Zed', 1, true))
	end)

	it('measures display width in terminal cells, not bytes', function() -- LAYOUT
		assert.are.equal(5, wizard.display_width('hello'))
		assert.are.equal(3, wizard.display_width('a─b')) -- box-drawing counts one
		assert.are.equal(4, wizard.display_width('漢字')) -- wide codepoints count two each
		assert.are.equal(1, wizard.display_width('e\204\129')) -- combining acute adds nothing
		assert.are.equal(1, wizard.display_width('\238\130\176')) -- powerline PUA glyph counts one
		assert.are.equal(2, wizard.display_width('\240\159\152\128')) -- emoji counts two
	end)

	it('sizes the float to the widest line and the line count', function() -- LAYOUT
		local width, height = wizard.fit_size({ 'short', string.rep('x', 50), '' }, 120, 40)
		assert.are.equal(52, width) -- widest line (50) + 2 breathing room
		assert.are.equal(3, height)
		local narrow_width, narrow_height = wizard.fit_size({ 'x' }, 120, 40)
		assert.are.equal(32, narrow_width) -- the floor, so a tiny screen is not a sliver
		assert.are.equal(1, narrow_height)
	end)

	it('gives every platform, output, language, and file type representational art', function() -- ART
		-- Read the art files straight from the module's assets
		-- directory (the busted vim stub cannot be trusted with
		-- filereadable); presence here is what load_art serves.
		local source = debug.getinfo(wizard.load_art, 'S').source:gsub('^@', '')
		local assets = source:match('^(.*)/[^/]*$') .. '/assets/'
		local function read_art(mark)
			local handle = io.open(assets .. mark:lower() .. '.art.txt', 'r')
			if handle == nil then
				return nil
			end
			local lines = {}
			for line in handle:lines() do
				lines[#lines + 1] = line
			end
			handle:close()
			return lines
		end
		-- The framework initial-letter cards are the control set:
		-- representational art must not byte-match one of them.
		local initial = {}
		for _, entry in pairs(metadata.FRAMEWORKS) do
			local art = read_art(entry.mark)
			if art ~= nil then
				initial[table.concat(art, '\n')] = entry.mark
			end
		end
		local marks = {}
		for _, platform in ipairs(metadata.PLATFORMS) do
			marks[#marks + 1] = platform.mark
		end
		for id, entry in pairs(metadata.OUTPUTS) do
			assert.is_true(type(entry.mark) == 'string' and #entry.mark == 2, 'output ' .. id .. ' has no art mark')
			marks[#marks + 1] = entry.mark
		end
		for _, entry in pairs(metadata.LANGUAGES) do
			marks[#marks + 1] = entry.mark
		end
		for _, filetype in ipairs(metadata.FILETYPES) do
			marks[#marks + 1] = filetype.mark
		end
		marks[#marks + 1] = 'Ce' -- the cell step's card
		for _, mark in ipairs(marks) do
			local art = read_art(mark)
			assert.is_not_nil(art, 'no art file for mark ' .. mark)
			assert.is_true(#art >= 9, 'art too short for ' .. mark)
			local widest = 0
			for _, line in ipairs(art) do
				local w = wizard.display_width(line)
				if w > widest then
					widest = w
				end
			end
			assert.is_true(widest >= 20, 'art too narrow for ' .. mark)
			assert.is_nil(initial[table.concat(art, '\n')], 'art for ' .. mark .. ' is an initial-letter card')
		end
		-- The manuscript output once derived its mark from its
		-- label ('re'), colliding with relm4's card; it has its own.
		assert.are.equal('Ms', metadata.OUTPUTS.manuscript.mark)
	end)

	it('centres the art block in the detail card', function() -- ART
		local art = { 'aaaa', 'aaaaaaaaaa', 'aaaa' } -- block width 10
		local lines = wizard.detail_lines({ description = 'x', mark = 'Ap' }, art)
		-- One shared pad: 3 (card margin) + floor((68 - 10) / 2) = 32.
		assert.are.equal(string.rep(' ', 32) .. 'aaaa', lines[1])
		assert.are.equal(string.rep(' ', 32) .. 'aaaaaaaaaa', lines[2])
		assert.are.equal(string.rep(' ', 32) .. 'aaaa', lines[3])
		-- Centred: the block's left and right margins in the
		-- 3 + 68 card column differ by at most one cell.
		local left = 32 - 3
		local right = 68 - (left + 10)
		assert.is_true(math.abs(left - right) <= 1)
		-- The description keeps the card's plain left margin.
		assert.are.equal('   x', lines[4])
	end)
end)

describe('project.phorge.wizard adversarial', function()
	it('leaves embedded-task cells unmapped, as the old panel did', function()
		assert.is_nil((axes.for_cell({ cell = 'embedded-task', framework = 'embassy' })))
		assert.is_nil((axes.for_cell({ cell = 'embedded-task', framework = 'rtic' })))
	end)

	it('keeps every kind-reachable cell reachable through the axes', function()
		-- Reachability parity: derive kinds the legacy way over
		-- the same shape, then require each kind-reachable cell
		-- to be axes-reachable under its own axes.
		local cells = catalogue.template_cells(catalogue.parse_catalogue(table.concat({
			'- path: cells/rust/templates/gpui/dual-app',
			'  family: template',
			'- path: cells/rust/templates/axum/web-service',
			'  family: template',
			'- path: cells/rust/templates/rmcp/mcp-app-server',
			'  family: template',
			'- path: cells/rust/templates/slint/android-app',
			'  family: template',
			'- path: cells/rust/templates/embassy/embedded-task',
			'  family: template',
			'',
		}, '\n')))
		local reachable, unmapped = 0, 0
		for _, entry in ipairs(cells) do
			if entry.kind ~= nil then
				reachable = reachable + 1
				local platform, output = axes.for_cell(entry)
				assert.is_not_nil(platform, 'kind-reachable but axes-unmapped: ' .. entry.path)
				assert.is_not_nil(output, 'kind-reachable but axes-unmapped: ' .. entry.path)
				local found = axes.cells_for(cells, platform, output, entry.language, entry.framework)
				assert.are.equal(1, #found)
			else
				unmapped = unmapped + 1
			end
		end
		assert.are.equal(4, reachable)
		assert.are.equal(1, unmapped)
	end)

	it('refuses to choose an unavailable output in the panel', function() -- MOBILE
		local state = panel.new_state(real_cells(), 'deadbeefcafe')
		panel.choose(state, 'platform', 3) -- mobile: available since the android-app cell
		assert.are.equal('mobile', state.platform)
		panel.choose(state, 'output', 5) -- service: unavailable on mobile
		assert.is_nil(state.output)
		panel.choose(state, 'output', 1) -- application
		assert.are.equal('application', state.output)
		assert.are.equal('mobile', state.kind)
	end)

	it('preserves earlier selections when navigating back and forth', function()
		local state = panel.new_state(real_cells(), 'deadbeefcafe')
		panel.choose(state, 'platform', 1)
		panel.choose(state, 'output', 1)
		panel.choose(state, 'language', 1)
		local frameworks = axes.frameworks_for(state.cells, 'desktop', 'application', 'rust')
		local gpui_index = nil
		for i, name in ipairs(frameworks) do
			if name == 'gpui' then
				gpui_index = i
			end
		end
		panel.choose(state, 'framework', gpui_index)
		assert.are.equal('dual-app', state.selected_cell.cell)
		panel.goto_section(state, -1)
		panel.goto_section(state, -1)
		panel.goto_section(state, 1)
		panel.goto_section(state, 1)
		assert.are.equal('desktop', state.platform)
		assert.are.equal('application', state.output)
		assert.are.equal('rust', state.language)
		assert.are.equal('gpui', state.framework)
		assert.are.equal('dual-app', state.selected_cell.cell)
	end)

	it('changing the platform resets the dependent steps', function()
		local state = panel.new_state(real_cells(), 'deadbeefcafe')
		panel.choose(state, 'platform', 1)
		panel.choose(state, 'output', 1)
		panel.choose(state, 'language', 1)
		panel.choose(state, 'platform', 2) -- web
		assert.are.equal('web', state.platform)
		assert.is_nil(state.output)
		assert.is_nil(state.language)
		assert.is_nil(state.framework)
		assert.is_nil(state.selected_cell)
	end)

	it('routes the writing platform through output to the manuscript steps', function()
		local state = panel.new_state(real_cells(), 'deadbeefcafe')
		panel.choose(state, 'platform', 4) -- writing
		assert.are.same({ 'platform', 'output', 'name', 'lane' }, panel.sections(state))
		panel.choose(state, 'output', 1) -- manuscript
		assert.are.equal('research manuscript', state.kind)
		assert.are.equal('manuscript', state.output)
		assert.are.same(
			{ 'platform', 'output', 'journal', 'article_type', 'format', 'options', 'name', 'lane' },
			panel.sections(state)
		)
	end)

	it('refuses an unavailable file type choice', function()
		local state = panel.new_state(real_cells(), 'deadbeefcafe')
		panel.choose(state, 'platform', 4)
		panel.choose(state, 'output', 1)
		panel.choose(state, 'format', 5) -- .docx: no generator
		assert.is_nil(state.writing.format)
		panel.choose(state, 'format', 2) -- .tex
		assert.are.equal('latex', state.writing.format)
	end)

	it('renders the detail card fallback when no art file exists', function()
		local lines = wizard.detail_lines({ description = 'A test entry.', mark = 'Zz' }, nil)
		assert.is_not_nil(table.concat(lines, '\n'):find('%[ Zz %]'))
		assert.are.same({}, wizard.detail_lines(nil, nil))
	end)

	it('clamps an oversized screen to the bounds instead of overflowing', function() -- LAYOUT
		local lines = {}
		for i = 1, 200 do
			lines[i] = string.rep('x', 500)
		end
		local width, height = wizard.fit_size(lines, 100, 40)
		assert.are.equal(100, width)
		assert.are.equal(40, height)
	end)

	it('sizes an empty or damaged screen sanely', function() -- LAYOUT
		local width, height = wizard.fit_size({}, 100, 40)
		assert.are.equal(32, width)
		assert.are.equal(1, height)
		assert.are.equal(3, wizard.display_width('\255\254a')) -- stray bytes count one cell each
	end)

	it('does not push oversized art off the card', function() -- ART
		local wide = { string.rep('x', 100) }
		local lines = wizard.detail_lines({ description = 'x', mark = 'Ap' }, wide)
		assert.are.equal('   ' .. string.rep('x', 100), lines[1])
	end)
end)
