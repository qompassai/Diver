-- tests/busted/unit/project_phorge_writing_spec.lua
-- Spec for project.phorge.writing: the built-in writing kinds
-- (research manuscript + grant submission), their renderers,
-- and the option machinery.
-- 12 validation + 12 adversarial = 24 tests.
-- Run: scripts/run-specs.sh (sharded busted; never nvim -c).

local writing = require('project.phorge.writing')

local function count(lines, needle)
	local n = 0
	for _, line in ipairs(lines) do
		if line:find(needle, 1, true) ~= nil then
			n = n + 1
		end
	end
	return n
end

local function manuscript(format, options)
	return writing.render({
		article_type = 'Original Research',
		format = format,
		journal_key = 'jgme',
		kind = 'research manuscript',
		options = options,
	})
end

describe('project.phorge.writing validation', function()
	it('names exactly the two built-in kinds', function()
		assert.are.same({ 'research manuscript', 'grant submission' }, writing.kinds())
		assert.is_true(writing.is_writing_kind('research manuscript'))
		assert.is_true(writing.is_writing_kind('grant submission'))
		assert.is_false(writing.is_writing_kind('web app'))
		assert.is_false(writing.is_writing_kind(nil))
	end)

	it('reads the journal list from research.journal at runtime', function()
		local journals = writing.journals()
		assert.are.equal(28, #journals)
		assert.are.equal('Journal of Graduate Medical Education', writing.journal_name('jgme'))
		local found = false
		for _, entry in ipairs(journals) do
			if entry.key == 'jgme' then
				found = true
			end
		end
		assert.is_true(found)
	end)

	it('derives sorted article types for a journal', function()
		local types = writing.article_types('jgme')
		assert.is_true(#types > 1)
		local sorted = {}
		for i, label in ipairs(types) do
			sorted[i] = label
		end
		table.sort(sorted)
		assert.are.same(sorted, types)
		local found = false
		for _, label in ipairs(types) do
			if label == 'Original Research' then
				found = true
			end
		end
		assert.is_true(found)
	end)

	it('renders a markdown manuscript with the extensions on', function()
		local lines = manuscript('markdown')
		assert.is_not_nil(lines)
		assert.is_true(#lines > 100)
		assert.are.equal(1, count(lines, '<!-- toc -->'))
		assert.are.equal(1, count(lines, '[^1]:'))
		assert.are.equal(2, count(lines, '$$'))
	end)

	it('renders a latex manuscript with one equation environment', function()
		local lines = manuscript('latex')
		assert.is_not_nil(lines)
		assert.are.equal(1, count(lines, '\\begin{equation}'))
		assert.are.equal(1, count(lines, '\\end{document}'))
	end)

	it('renders an html manuscript with css and mathjax by default', function()
		local lines = manuscript('html')
		assert.is_not_nil(lines)
		assert.are.equal('<!DOCTYPE html>', lines[1])
		assert.are.equal(1, count(lines, '<style>'))
		assert.are.equal(1, count(lines, 'mathjax'))
		assert.is_true(count(lines, '<h1') >= 1)
	end)

	it('renders an mdx manuscript with components by default', function()
		local lines = manuscript('mdx')
		assert.is_not_nil(lines)
		assert.is_true(count(lines, '<Callout type="note">') >= 1)
		assert.are.equal(1, count(lines, '<Figure'))
	end)

	it('honours the css and markdown_extensions toggles off', function()
		local html = manuscript('html', { css = false })
		assert.are.equal(0, count(html, '<style>'))
		local md = manuscript('markdown', { markdown_extensions = false })
		assert.are.equal(0, count(md, '<!-- toc -->'))
		assert.are.equal(0, count(md, '[^1]:'))
	end)

	it('renders the NIH grant scaffold with its sections', function()
		local lines = writing.render({ format = 'markdown', funder = 'nih', kind = 'grant submission' })
		assert.is_not_nil(lines)
		assert.are.equal(1, count(lines, '# Specific Aims'))
		assert.are.equal(1, count(lines, '# Significance'))
		assert.are.equal(1, count(lines, 'against the current funding opportunity announcement'))
	end)

	it('omits unchecked grant sections from the render', function()
		local lines = writing.render({
			format = 'markdown',
			funder = 'nih',
			grant_sections = { 'specific_aims' },
			kind = 'grant submission',
		})
		assert.is_not_nil(lines)
		assert.are.equal(1, count(lines, '# Specific Aims'))
		assert.are.equal(0, count(lines, 'Biosketch'))
	end)

	it('lists the four funders with fully checked section sets', function()
		local keys = {}
		for i, entry in ipairs(writing.funders()) do
			keys[i] = entry.key
		end
		assert.are.same({ 'generic', 'nih', 'nsf', 'dod' }, keys)
		local nsf = writing.funder_sections('nsf')
		local section_keys = {}
		for i, entry in ipairs(nsf) do
			section_keys[i] = entry.key
			assert.is_true(entry.checked)
		end
		assert.are.same(
			{ 'project_summary', 'project_description', 'references_cited', 'budget_justification' },
			section_keys
		)
	end)

	it('maps formats to extensions and keymap languages', function()
		assert.are.equal('md', writing.format_extension('markdown'))
		assert.are.equal('tex', writing.format_extension('latex'))
		assert.are.equal('html', writing.format_extension('html'))
		assert.are.equal('mdx', writing.format_extension('mdx'))
		assert.are.equal('markdown', writing.format_language('mdx'))
		assert.are.equal('tex', writing.format_language('latex'))
	end)
end)

describe('project.phorge.writing adversarial', function()
	it('refuses an unknown kind', function()
		local lines, err = writing.render({ format = 'markdown', kind = 'web app' })
		assert.is_nil(lines)
		assert.is_not_nil(err)
	end)

	it('refuses a manuscript with no journal key', function()
		local lines, err =
			writing.render({ article_type = 'Original Research', format = 'markdown', kind = 'research manuscript' })
		assert.is_nil(lines)
		assert.is_not_nil(err:find('journal_key', 1, true))
	end)

	it('refuses a manuscript for an unknown journal', function()
		local lines, err = writing.render({
			article_type = 'Original Research',
			format = 'markdown',
			journal_key = 'no-such-journal',
			kind = 'research manuscript',
		})
		assert.is_nil(lines)
		assert.is_not_nil(err)
	end)

	it('refuses an unknown format', function()
		local lines, err = writing.render({
			article_type = 'Original Research',
			format = 'pdf',
			journal_key = 'jgme',
			kind = 'research manuscript',
		})
		assert.is_nil(lines)
		assert.is_not_nil(err:find('unknown writing format', 1, true))
	end)

	it('refuses a grant for an unknown funder', function()
		local lines, err = writing.render({ format = 'markdown', funder = 'no-such-funder', kind = 'grant submission' })
		assert.is_nil(lines)
		assert.is_not_nil(err)
	end)

	it('answers empty and nil for unknown lookups', function()
		assert.are.same({}, writing.article_types('no-such-journal'))
		assert.is_nil(writing.journal_name('no-such-journal'))
		assert.are.same({}, writing.funder_sections('no-such-funder'))
		assert.is_nil(writing.funder_label('no-such-funder'))
		assert.is_nil(writing.format_extension('pdf'))
	end)

	it('ignores a non-boolean option value and keeps the default', function()
		local lines = manuscript('html', { css = 'yes' })
		assert.is_not_nil(lines)
		assert.are.equal(1, count(lines, '<style>'))
	end)

	it('renders a grant with an empty section selection without error', function()
		local lines =
			writing.render({ format = 'markdown', funder = 'generic', grant_sections = {}, kind = 'grant submission' })
		assert.is_not_nil(lines)
		assert.are.equal(1, count(lines, 'against the current funding opportunity announcement'))
		assert.are.equal(0, count(lines, '# Project Summary'))
	end)

	it('omits the equation when latex_equations is off', function()
		local lines = manuscript('latex', { latex_equations = false })
		assert.is_not_nil(lines)
		assert.are.equal(0, count(lines, '\\begin{equation}'))
	end)

	it('keeps guidance comments as comments when mdx_components is off', function()
		local lines = manuscript('mdx', { mdx_components = false })
		assert.is_not_nil(lines)
		assert.are.equal(0, count(lines, '<Callout'))
		assert.is_true(count(lines, '<!--') >= 1)
	end)

	it('refuses a render with no format', function()
		local lines, err =
			writing.render({ article_type = 'Original Research', journal_key = 'jgme', kind = 'research manuscript' })
		assert.is_nil(lines)
		assert.is_not_nil(err)
	end)

	it('refuses a non-table spec', function()
		local lines, err = writing.render('research manuscript')
		assert.is_nil(lines)
		assert.is_not_nil(err)
	end)
end)
