-- tests/busted/unit/project_phorge_catalogue_spec.lua
-- Spec for project.phorge.catalogue: catalogue parsing + cell derivation.
-- 10 validation + 10 adversarial = 20 tests.
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_catalogue_spec.lua

local catalogue = require('project.phorge.catalogue')

-- The catalogue's real entry shape: an entry opens on its `- path:`
-- line and carries ref / family / freeze fields.
local CATALOGUE_TEXT = table.concat({
	'- path: cells/rust/templates/axum/web-service',
	'  ref: 40e13939ffdc1f61b4921a4ef54cc61493e89e82',
	'  family: template',
	'  freeze: 00d7748490a0a2284cf9d91e1ea5a6adcc56c8d75db6e0a49b9cf54198cda4d6',
	'- path: cells/rust/templates/clap/cli-tool',
	'  ref: aaaaaaaaaaaaaaaa',
	'  family: template',
	'- path: cells/rust/languages/rust',
	'  family: language',
	'',
}, '\n')

local function cells()
	return catalogue.template_cells(catalogue.parse_catalogue(CATALOGUE_TEXT))
end

describe('project.phorge.catalogue validation', function()
	it('parses entries with their fields', function()
		local entries = catalogue.parse_catalogue(CATALOGUE_TEXT)
		assert.are.equal(3, #entries)
		assert.are.equal('cells/rust/templates/axum/web-service', entries[1].path)
		assert.are.equal('template', entries[1].family)
		assert.are.equal('40e13939ffdc1f61b4921a4ef54cc61493e89e82', entries[1].ref)
		assert.is_not_nil(entries[1].freeze)
	end)

	it('derives a web app cell from a web-service template path', function()
		local derived = cells()
		assert.are.equal('web app', derived[1].kind)
		assert.are.equal('axum', derived[1].framework)
		assert.are.equal('rust', derived[1].language)
		assert.are.equal('web-service', derived[1].cell)
	end)

	it('derives a script cell from a cli-tool template path', function()
		local derived = cells()
		assert.are.equal('script', derived[2].kind)
		assert.are.equal('clap', derived[2].framework)
	end)

	it('keeps only template-family cells (the language entry is not a cell)', function()
		assert.are.equal(2, #cells())
	end)

	it('lists kinds present in taxonomy order', function()
		assert.are.same({ 'web app', 'script' }, catalogue.kinds_present(cells()))
	end)

	it('filters languages and frameworks per kind', function()
		assert.are.same({ 'rust' }, catalogue.languages_for(cells(), 'web app'))
		assert.are.same({ 'axum' }, catalogue.frameworks_for(cells(), 'web app', 'rust'))
		assert.are.equal(1, #catalogue.cells_for(cells(), 'web app', 'rust', 'axum'))
	end)

	it('parses wannier.yml questions into a name-keyed map', function()
		local questions = catalogue.parse_questions(table.concat({
			'questions:',
			'  project_name:',
			'    default: demo',
			'  account:',
			'    choices: [qompassai, ntranch]',
			'_publish:',
			'  type: template',
		}, '\n'))
		assert.are.equal('demo', questions.project_name.default)
		assert.are.same({ 'qompassai', 'ntranch' }, questions.account.choices)
	end)

	it('maps the rmcp framework to the MCP server kind', function()
		local entries =
			catalogue.parse_catalogue('- path: cells/rust/templates/rmcp/mcp-app-server\n  family: template\n')
		local derived = catalogue.template_cells(entries)
		assert.are.equal('MCP server', derived[1].kind)
	end)

	it('derives a desktop cell from a dual-app template path', function()
		local entries =
			catalogue.parse_catalogue('- path: cells/rust/templates/gpui/dual-app\n  family: template\n')
		local derived = catalogue.template_cells(entries)
		assert.are.equal('desktop', derived[1].kind)
		assert.are.equal('gpui', derived[1].framework)
		assert.are.same({ 'gpui' }, catalogue.frameworks_for(derived, 'desktop', 'rust'))
		assert.are.equal(1, #catalogue.cells_for(derived, 'desktop', 'rust', 'gpui'))
	end)
end)

describe('project.phorge.catalogue adversarial', function()
	it('raises on a nil catalogue text (contract assert)', function()
		assert.has_error(function()
			catalogue.parse_catalogue(nil)
		end)
	end)

	it('drops an entry whose path never arrives', function()
		local entries = catalogue.parse_catalogue('- ref: abc\n  family: template\n')
		assert.are.equal(0, #entries)
	end)

	it('ignores paths that do not match the cell shape', function()
		local entries = catalogue.parse_catalogue('- path: somewhere/else/entirely\n  family: template\n')
		assert.are.equal(0, #catalogue.template_cells(entries))
	end)

	it('gives embedded-task cells no kind, so no kind list surfaces them', function()
		local entries =
			catalogue.parse_catalogue('- path: cells/rust/templates/embassy/embedded-task\n  family: template\n')
		local derived = catalogue.template_cells(entries)
		assert.are.equal(1, #derived)
		assert.is_nil(derived[1].kind)
		assert.are.same({}, catalogue.kinds_present(derived))
	end)

	it('surfaces a dual-app cell under no kind but desktop', function()
		local entries =
			catalogue.parse_catalogue('- path: cells/rust/templates/gpui/dual-app\n  family: template\n')
		local derived = catalogue.template_cells(entries)
		assert.are.same({ 'desktop' }, catalogue.kinds_present(derived))
		assert.are.same({}, catalogue.cells_for(derived, 'script', 'rust', 'gpui'))
		assert.are.same({}, catalogue.cells_for(derived, 'web app', 'rust', 'gpui'))
	end)

	it('returns empty filters for an unknown kind', function()
		assert.are.same({}, catalogue.languages_for(cells(), 'mobile'))
		assert.are.same({}, catalogue.cells_for(cells(), 'mobile', 'rust', 'x'))
	end)

	it('raises past the entry bound on an oversized catalogue', function()
		local lines = {}
		for i = 1, 600 do
			lines[#lines + 1] = '- path: cells/rust/templates/axum/web-service'
			lines[#lines + 1] = '  family: template'
			lines[#lines + 1] = '  ref: r' .. i
		end
		assert.has_error(function()
			catalogue.parse_catalogue(table.concat(lines, '\n'))
		end)
	end)

	it('survives junk lines and CRLF endings without crashing', function()
		local text = 'garbage line\r\n- path: cells/rust/templates/axum/web-service\r\n  family: template\r\n'
		local derived = catalogue.template_cells(catalogue.parse_catalogue(text))
		assert.are.equal(1, #derived)
		assert.are.equal('axum', derived[1].framework)
	end)

	it('returns no questions when the block is absent', function()
		assert.are.same({}, catalogue.parse_questions('_spine:\n  required: []\n'))
	end)
end)

describe('project.phorge.catalogue doc_listing validation', function()
	it('lists the README first, then sorted docs/*.md', function()
		local files = catalogue.doc_listing('docs/ZULU.md\ntemplate/Cargo.toml\nREADME.md\ndocs/ALPHA.md\nwannier.yml')
		assert.are.same({ 'README.md', 'docs/ALPHA.md', 'docs/ZULU.md' }, files)
	end)
end)

describe('project.phorge.catalogue doc_listing adversarial', function()
	it('excludes nested template docs and non-Markdown files', function()
		local files = catalogue.doc_listing('docs/notes.txt\ntemplate/docs/INNER.md\ndocs/deep/NESTED.md\nLICENSE')
		assert.are.same({ 'docs/deep/NESTED.md' }, files)
		assert.are.same({}, catalogue.doc_listing(''))
	end)
end)
