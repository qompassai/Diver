-- tests/busted/unit/project_phorge_phlow_spec.lua
-- Spec for project.phorge.phlow: the Phlow front-end's pure surface
-- (paths, status/board formatting, output bounds, config build).
-- The subprocess and float paths are vim-coupled and are probed in
-- the live editor, not here.
-- 7 validation + 8 adversarial = 15 tests.
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_phlow_spec.lua

local phlow = require('project.phorge.phlow')

local function status_fixture()
	return {
		status = 'ok',
		workspace = '/home/test/work',
		trusted = false,
		busy = false,
		backend = { type = 'ollama', base_url = 'http://localhost:11434', connectivity = 'unverified' },
		models = { planner = 'p1', coder = 'c1', reviewer = 'r1' },
		editor = { status = 'unavailable', attached = false, error = 'No editor bridge configured' },
		checks = { 'demo-check' },
		capabilities = { single_writer = true, arbitrary_commands = false, plugins = false, file_io = true },
		last_report = nil,
		warnings = {},
	}
end

local function joined(lines)
	return table.concat(lines, '\n')
end

describe('project.phorge.phlow validation', function()
	it('resolves the phlow paths under one home', function()
		local paths = phlow.resolve_paths('/home/test')
		assert.are.equal('/home/test/.config/phlow/config.toml', paths.config_file)
		assert.are.equal('/home/test/.local/state/phlow/lanes', paths.lane_dir)
		assert.are.equal('/home/test/.local/share/phlow/cue', paths.cue_dir)
		assert.are.equal('/home/test/.local/share/phlow', paths.share_dir)
	end)

	it('formats a full status record', function()
		local text = joined(phlow.format_status(status_fixture()))
		assert.is_not_nil(text:find('status:    ok', 1, true))
		assert.is_not_nil(text:find('backend:   ollama http://localhost:11434 (connectivity: unverified)', 1, true))
		assert.is_not_nil(text:find('models:    planner=p1 coder=c1 reviewer=r1', 1, true))
		assert.is_not_nil(text:find('editor:    unavailable (attached: false)', 1, true))
		assert.is_not_nil(text:find('editor note: No editor bridge configured', 1, true))
		assert.is_not_nil(text:find('checks:    demo-check', 1, true))
	end)

	it('renders a nil last report as none', function()
		local text = joined(phlow.format_status(status_fixture()))
		assert.is_not_nil(text:find('last run:  (none this server lifetime)', 1, true))
	end)

	it('renders a present last report status', function()
		local fixture = status_fixture()
		fixture.last_report = { status = 'success' }
		local text = joined(phlow.format_status(fixture))
		assert.is_not_nil(text:find('last run:  success', 1, true))
	end)

	it('caps the board at the line bound with a trailer', function()
		local rows = {}
		for index = 1, 205 do
			rows[#rows + 1] = 'lane-' .. index
		end
		local lines = phlow.format_board(table.concat(rows, '\n'))
		assert.are.equal(201, #lines)
		assert.are.equal('lane-200', lines[200])
		assert.are.equal('... (5 more lanes)', lines[201])
	end)

	it('builds default config without mutating the defaults', function()
		local merged = phlow.setup_config(nil)
		assert.are.equal('/opt/phlow/bin/phlow', merged.phlow_bin)
		assert.are.equal(30000, merged.timeout_ms)
		merged.phlow_bin = '/elsewhere'
		assert.are.equal('/opt/phlow/bin/phlow', phlow.default_config.phlow_bin)
	end)

	it('applies config overrides', function()
		local merged = phlow.setup_config({ timeout_ms = 5000, float_width = 80 })
		assert.are.equal(5000, merged.timeout_ms)
		assert.are.equal(80, merged.float_width)
		assert.are.equal('/opt/phlow/bin/phlow', merged.phlow_bin)
	end)
end)

describe('project.phorge.phlow adversarial', function()
	it('formats nil status as unavailable', function()
		assert.are.same({ 'phlow status: unavailable' }, phlow.format_status(nil))
	end)

	it('formats non-table status as unavailable', function()
		assert.are.same({ 'phlow status: unavailable' }, phlow.format_status('ok'))
		assert.are.same({ 'phlow status: unavailable' }, phlow.format_status(42))
	end)

	it('formats an empty status record with placeholders, never throwing', function()
		local text = joined(phlow.format_status({}))
		assert.is_not_nil(text:find('status:    -', 1, true))
		assert.is_not_nil(text:find('checks:    (none configured)', 1, true))
	end)

	it('formats wrong-typed status fields with placeholders', function()
		local text = joined(phlow.format_status({ backend = 'x', models = 5, editor = true, checks = 'no' }))
		assert.is_not_nil(text:find('backend:', 1, true))
		assert.is_not_nil(text:find('models:', 1, true))
	end)

	it('formats nil and empty board text without throwing', function()
		assert.are.same({ 'lane board: unavailable' }, phlow.format_board(nil))
		assert.are.same({ 'lane board: (empty store)' }, phlow.format_board(''))
	end)

	it('rejects an empty home in resolve_paths', function()
		assert.has_error(function()
			phlow.resolve_paths('')
		end)
		assert.has_error(function()
			phlow.resolve_paths(nil)
		end)
	end)

	it('rejects wrong-typed and blank config values', function()
		assert.has_error(function()
			phlow.setup_config({ phlow_bin = 42 })
		end)
		assert.has_error(function()
			phlow.setup_config({ phlow_bin = '   ' })
		end)
		assert.has_error(function()
			phlow.setup_config({ timeout_ms = 'soon' })
		end)
		assert.has_error(function()
			phlow.setup_config('nope')
		end)
	end)

	it('trims non-table output to an empty list', function()
		assert.are.same({}, phlow.trim_output('nope'))
		assert.are.same({}, phlow.trim_output(nil))
		assert.are.same({ 'a', 'b' }, phlow.trim_output({ 'a', 'b' }))
	end)
end)
