-- tests/busted/unit/config_mappings_blankmap_spec.lua
-- Busted unit specs for the blank-buffer departure keys
-- (config.mappings.blankmap), Owner ruling 2026-12-18. Validation
-- cases prove the ruled shapes (the blankness predicate, the exact
-- key set, the template list); adversarial cases prove the
-- predicate fails closed on anything that is not a blank, unnamed,
-- normal buffer.
-- Run from repo root: busted --run=unit (or scripts/run-specs.sh).

local blankmap = require('config.mappings.blankmap')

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
