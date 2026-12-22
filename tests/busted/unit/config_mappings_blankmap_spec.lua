-- tests/busted/unit/config_mappings_blankmap_spec.lua
-- Busted unit specs for the blank-buffer departure keys
-- (config.mappings.blankmap) and the TUI menu registry
-- (config.mappings.menumap), Owner ruling 2026-12-18. The split is
-- kept at the estate's 50/50 line: validation cases prove the
-- ruled shapes (the blankness predicate, the exact key set, the
-- template list, the seed registry); adversarial cases prove the
-- predicate fails closed on anything that is not a blank, unnamed,
-- normal buffer, and that a malformed registry row is refused
-- instead of breaking the menu at press time.
-- Run from repo root: busted --run=unit (or scripts/run-specs.sh).

local blankmap = require('config.mappings.blankmap')
local menumap = require('config.mappings.menumap')

describe('config.mappings.blankmap is_blank (validation)', function()
	it('accepts an unnamed normal buffer with a single empty line', function()
		assert.is_true(blankmap.pure.is_blank('', '', { '' }, 1))
	end)

	it('accepts several empty lines', function()
		assert.is_true(blankmap.pure.is_blank('', '', { '', '', '' }, 3))
	end)

	it('accepts a zero-line state', function()
		assert.is_true(blankmap.pure.is_blank('', '', {}, 0))
	end)
end)

describe('config.mappings.blankmap is_blank (adversarial)', function()
	it('refuses a named buffer', function()
		assert.is_false(blankmap.pure.is_blank('/tmp/file.lua', '', { '' }, 1))
	end)

	it('refuses a special buftype even when unnamed and empty', function()
		assert.is_false(blankmap.pure.is_blank('', 'nofile', { '' }, 1))
		assert.is_false(blankmap.pure.is_blank('', 'terminal', { '' }, 1))
		assert.is_false(blankmap.pure.is_blank('', 'quickfix', { '' }, 1))
		assert.is_false(blankmap.pure.is_blank('', 'help', { '' }, 1))
	end)

	it('refuses a buffer with text', function()
		assert.is_false(blankmap.pure.is_blank('', '', { 'x' }, 1))
	end)

	it('refuses a buffer whose only line is whitespace', function()
		assert.is_false(blankmap.pure.is_blank('', '', { ' ' }, 1))
	end)

	it('refuses when content hides past the fetched prefix', function()
		assert.is_false(blankmap.pure.is_blank('', '', { '' }, 65))
	end)
end)

describe('config.mappings.blankmap ruled key set', function()
	it('installs exactly f, r, a, w, p', function()
		assert.are.same({ 'f', 'r', 'a', 'w', 'p' }, blankmap.pure.keys)
	end)

	it('carries none of the unruled or reserved keys', function()
		local present = {}
		for _, key in ipairs(blankmap.pure.keys) do
			present[key] = true
		end
		for _, key in ipairs({ 'b', 'g', 'e', 't', 'q', 's', 'u' }) do
			assert.is_nil(present[key], 'key must not be installed: ' .. key)
		end
	end)
end)

describe('config.mappings.blankmap writing templates', function()
	it('offers exactly the six creation acts', function()
		local commands = {}
		for _, template in ipairs(blankmap.pure.templates) do
			commands[#commands + 1] = template.command
		end
		table.sort(commands)
		assert.are.same({
			'JournalNew',
			'JournalReview',
			'ManuscriptNew',
			'ManuscriptOutline',
			'ReviewNew',
			'SubmissionChecklist',
		}, commands)
	end)

	it('labels every template uniquely and non-emptily', function()
		local seen = {}
		for _, template in ipairs(blankmap.pure.templates) do
			assert.is_string(template.label)
			assert.is_true(template.label ~= '')
			assert.is_nil(seen[template.label], 'duplicate label: ' .. template.label)
			seen[template.label] = true
		end
	end)

	it('offers no act that operates on an existing piece or sends', function()
		for _, template in ipairs(blankmap.pure.templates) do
			assert.is_nil(template.command:find('Comment'), template.command)
			assert.is_nil(template.command:find('Summary'), template.command)
			assert.is_nil(template.command:find('Mail'), template.command)
		end
	end)
end)

describe('config.mappings.menumap registry (validation)', function()
	it('validates the shipped registry', function()
		local ok, err = menumap.pure.validate_registry(menumap.registry)
		assert.is_true(ok, err)
	end)

	it('seeds exactly the ten ruled TUIs', function()
		local names = {}
		for _, entry in ipairs(menumap.registry) do
			names[#names + 1] = entry.name
		end
		table.sort(names)
		assert.are.same({
			'Bacon',
			'Btop',
			'Dust',
			'Htop',
			'Lazygit',
			'Ncdu',
			'Phlow TUI',
			'Ranger',
			'Tig',
			'Yazi',
		}, names)
	end)

	it('gives the git and build TUIs the project root', function()
		local by_name = {}
		for _, entry in ipairs(menumap.registry) do
			by_name[entry.name] = entry
		end
		assert.are.equal('root', by_name['Lazygit'].dir)
		assert.are.equal('root', by_name['Tig'].dir)
		assert.are.equal('root', by_name['Bacon'].dir)
	end)

	it('gives the file managers and disk TUIs the current directory', function()
		local by_name = {}
		for _, entry in ipairs(menumap.registry) do
			by_name[entry.name] = entry
		end
		assert.are.equal('cwd', by_name['Yazi'].dir)
		assert.are.equal('cwd', by_name['Ranger'].dir)
		assert.are.equal('cwd', by_name['Ncdu'].dir)
		assert.are.equal('cwd', by_name['Dust'].dir)
	end)

	it('keeps the pure monitors directory-neutral', function()
		local by_name = {}
		for _, entry in ipairs(menumap.registry) do
			by_name[entry.name] = entry
		end
		assert.are.equal('none', by_name['Btop'].dir)
		assert.are.equal('none', by_name['Htop'].dir)
	end)

	it('points the Phlow row at the installed binary route that runs', function()
		for _, entry in ipairs(menumap.registry) do
			if entry.name == 'Phlow TUI' then
				assert.are.same({ '/opt/phlow/bin/phlow', 'tui' }, entry.cmd)
				return
			end
		end
		error('Phlow TUI row missing')
	end)
end)

describe('config.mappings.menumap resolve_dir', function()
	it('prefers the project root for root rows', function()
		assert.are.equal('/repo', menumap.pure.resolve_dir('root', '/repo', '/work', '/home'))
	end)

	it('falls back to the current directory when no root exists', function()
		assert.are.equal('/work', menumap.pure.resolve_dir('root', nil, '/work', '/home'))
	end)

	it('uses the current directory for cwd rows', function()
		assert.are.equal('/work', menumap.pure.resolve_dir('cwd', '/repo', '/work', '/home'))
	end)

	it('uses the home directory for neutral rows', function()
		assert.are.equal('/home', menumap.pure.resolve_dir('none', '/repo', '/work', '/home'))
	end)
end)

describe('config.mappings.menumap validate_registry (adversarial)', function()
	local function row(overrides)
		local entry = { name = 'X', cmd = { 'x' }, dir = 'cwd' }
		for key, value in pairs(overrides or {}) do
			entry[key] = value
		end
		return { entry }
	end

	it('refuses an empty registry', function()
		assert.is_nil((menumap.pure.validate_registry({})))
	end)

	it('refuses a duplicate name', function()
		local registry = row()
		registry[2] = { name = 'X', cmd = { 'y' }, dir = 'root' }
		assert.is_nil((menumap.pure.validate_registry(registry)))
	end)

	it('refuses an empty argv', function()
		assert.is_nil((menumap.pure.validate_registry(row({ cmd = {} }))))
	end)

	it('refuses a blank argv word', function()
		assert.is_nil((menumap.pure.validate_registry(row({ cmd = { '' } }))))
	end)

	it('refuses an unknown directory behaviour', function()
		assert.is_nil((menumap.pure.validate_registry(row({ dir = 'project' }))))
	end)

	it('refuses a blank name', function()
		assert.is_nil((menumap.pure.validate_registry(row({ name = '' }))))
	end)
end)
