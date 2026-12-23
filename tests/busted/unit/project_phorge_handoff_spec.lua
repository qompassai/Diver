-- tests/busted/unit/project_phorge_handoff_spec.lua
-- Spec for project.phorge.handoff: picker items, entry filtering,
-- target derivation, and the phlow_run task text.
-- 11 validation + 10 adversarial = 21 tests.
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_handoff_spec.lua

local handoff = require('project.phorge.handoff')

local function entries()
	return {
		{
			path = 'cells/rust/templates/axum/web-service',
			ref = '40e13939ffdc1f61b4921a4ef54cc61493e89e82',
			source = 'qompassai/web-service@1111111111111111111111111111111111111111',
			family = 'template',
			freeze = '00d7748490a0a2284cf9d91e1ea5a6adcc56c8d75db6e0a49b9cf54198cda4d6',
		},
		{
			path = 'cells/android-template',
			ref = '0a6903ce2e560e7fb4cef1c2cf8ab2430559c3cc',
			source = 'qompassai/android-template@c3a4c7821c0c14c0bb1f4ff03cfdc3ad290b8d44',
			family = 'template',
			freeze = 'cd850ae23d01bba7f005c1b9d17e46377b018eadf388a6f783592555adbb5a71',
		},
		{
			path = 'cells/c',
			family = 'language',
			source = 'qompassai/c@76497be2c0b23ee8c5c9dccaeed062b961c97793',
		},
	}
end

describe('project.phorge.handoff validation', function()
	it('builds picker items sorted by path', function()
		local items = handoff.picker_items(entries())
		assert.are.equal(3, #items)
		assert.are.equal('cells/android-template', items[1].value.path)
		assert.are.equal('cells/c', items[2].value.path)
		assert.are.equal('cells/rust/templates/axum/web-service', items[3].value.path)
	end)

	it('labels carry the path, family, and source repository', function()
		local items = handoff.picker_items(entries())
		assert.are.equal('cells/android-template  [template]  qompassai/android-template', items[1].label)
		assert.are.equal('cells/c  [language]  qompassai/c', items[2].label)
	end)

	it('keeps every entry when the query is nil or empty', function()
		assert.are.equal(3, #handoff.filter_entries(entries(), nil))
		assert.are.equal(3, #handoff.filter_entries(entries(), ''))
		assert.are.equal(3, #handoff.filter_entries(entries(), '   '))
	end)

	it('filters by case-insensitive substring over the path', function()
		local kept = handoff.filter_entries(entries(), 'ANDROID')
		assert.are.equal(1, #kept)
		assert.are.equal('cells/android-template', kept[1].path)
	end)

	it('filters over family and source, not only the path', function()
		assert.are.equal(1, #handoff.filter_entries(entries(), 'language'))
		local by_source = handoff.filter_entries(entries(), 'qompassai/c@')
		assert.are.equal(1, #by_source)
		assert.are.equal('cells/c', by_source[1].path)
	end)

	it('derives the default target from the last path segment', function()
		local list = entries()
		assert.are.equal('/work/android-template', handoff.target_default(list[2], '/work'))
		assert.are.equal('/work/web-service', handoff.target_default(list[1], '/work'))
	end)

	it('builds a task text carrying the full selection identity', function()
		local task = handoff.task_text(entries()[1], '/work/web-service', '/home/x/.GH/Qompass/wannier')
		assert.is_not_nil(task:find('cells/rust/templates/axum/web-service', 1, true))
		assert.is_not_nil(task:find('40e13939ffdc1f61b4921a4ef54cc61493e89e82', 1, true))
		assert.is_not_nil(task:find('qompassai/web-service@1111111111111111111111111111111111111111', 1, true))
		assert.is_not_nil(task:find('00d7748490a0a2284cf9d91e1ea5a6adcc56c8d75db6e0a49b9cf54198cda4d6', 1, true))
		assert.is_not_nil(task:find('/work/web-service', 1, true))
		assert.is_not_nil(task:find('/home/x/.GH/Qompass/wannier', 1, true))
	end)

	it('builds the same task text for the same inputs (deterministic)', function()
		local entry = entries()[2]
		local first = handoff.task_text(entry, '/tmp/x', '/mirror')
		local second = handoff.task_text(entry, '/tmp/x', '/mirror')
		assert.are.equal(first, second)
	end)

	it('names unrecorded identity fields instead of inventing them', function()
		local task = handoff.task_text({ path = 'cells/mystery' }, '/tmp/x', '/mirror')
		assert.is_not_nil(task:find('not recorded', 1, true))
	end)

	it('carries a prose source verbatim in the task, out of the label', function()
		local entry = {
			path = 'cells/study-notes',
			family = 'template',
			source = 'estate-authored harness-programme-20261207/TEMPLATE-SPEC.md §5 (T-LE-2)',
		}
		local task = handoff.task_text(entry, '/tmp/x', '/mirror')
		assert.is_not_nil(task:find('estate-authored harness-programme-20261207/TEMPLATE-SPEC.md', 1, true))
		local items = handoff.picker_items({ entry })
		assert.are.equal('cells/study-notes  [template]', items[1].label)
	end)

	it('extracts the text payload of a tools/call result', function()
		local result = {
			content = {
				{ type = 'text', text = 'run complete' },
				{ type = 'image', text = 'ignored' },
				{ type = 'text', text = '42 files' },
			},
		}
		assert.are.equal('run complete\n42 files', handoff.result_text(result))
		assert.are.equal('plain', handoff.result_text({ text = 'plain' }))
	end)
end)

describe('project.phorge.handoff adversarial', function()
	it('treats the filter query as plain text, never a Lua pattern', function()
		assert.are.equal(0, #handoff.filter_entries(entries(), '%w+'))
		assert.are.equal(0, #handoff.filter_entries(entries(), 'cells/.*'))
	end)

	it('returns no entries when nothing matches', function()
		assert.are.same({}, handoff.filter_entries(entries(), 'no-such-thing'))
	end)

	it('raises on a non-string query (contract assert)', function()
		assert.has_error(function()
			handoff.filter_entries(entries(), 42)
		end)
	end)

	it('raises on a non-table entry set (contract assert)', function()
		assert.has_error(function()
			handoff.picker_items('not a table')
		end)
		assert.has_error(function()
			handoff.filter_entries(nil, 'x')
		end)
	end)

	it('skips entries without a string path in picker items and filters', function()
		local mixed = { { family = 'template' }, { path = 'cells/ok', family = 'template' }, 'junk' }
		local items = handoff.picker_items(mixed)
		assert.are.equal(1, #items)
		assert.are.equal('cells/ok', items[1].value.path)
		assert.are.equal(1, #handoff.filter_entries(mixed, 'cells'))
	end)

	it('keeps duplicate paths (no silent dedupe)', function()
		local dupes = { { path = 'cells/same' }, { path = 'cells/same' } }
		assert.are.equal(2, #handoff.picker_items(dupes))
	end)

	it('omits the source from the label when it is not recorded', function()
		local items = handoff.picker_items({ { path = 'cells/bare', family = 'template' } })
		assert.are.equal('cells/bare  [template]', items[1].label)
	end)

	it('raises on a task for an entry without a path (contract assert)', function()
		assert.has_error(function()
			handoff.task_text({ family = 'template' }, '/tmp/x', '/mirror')
		end)
		assert.has_error(function()
			handoff.target_default({}, '/work')
		end)
	end)

	it('raises on an empty target or mirror (contract assert)', function()
		assert.has_error(function()
			handoff.task_text(entries()[1], '', '/mirror')
		end)
		assert.has_error(function()
			handoff.task_text(entries()[1], '/tmp/x', '')
		end)
	end)

	it('returns empty text for malformed results instead of throwing', function()
		assert.are.equal('', handoff.result_text(nil))
		assert.are.equal('', handoff.result_text('a string'))
		assert.are.equal('', handoff.result_text({ content = 'not a table' }))
		assert.are.equal('', handoff.result_text({ content = { { type = 'text' } } }))
	end)
end)
