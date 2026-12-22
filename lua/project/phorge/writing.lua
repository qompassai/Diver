-- /qompassai/Diver/lua/project/phorge/writing.lua
-- Qompass AI Diver Phorge Writing Kinds
---@module 'project.phorge.writing'
-- The two built-in (non-cell) Phorge kinds: 'research manuscript'
-- and 'grant submission'. Manuscript scaffolds in Markdown and
-- LaTeX come from research.templates (the research suite stays the
-- single source of truth for journal facts and skeletons; journal
-- lists and article types are read from research.journal at
-- runtime, never copied here). HTML and MDX are derived formats:
-- a bounded conversion / post-processing over the Markdown
-- render, owned here because they are presentation machinery the
-- wizard offers, not journal facts. Grant scaffolds are authored
-- here in the research suite's idiom (line arrays, guidance
-- comments, metadata substitution) — funders are not journals and
-- research.journal holds no funder registry. A grant scaffold is
-- section structure plus guidance prompts; it is never a
-- funder-compliance guarantee.
-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local EQUATION_TEX = '\\bar{x} = \\frac{1}{n} \\sum_{i=1}^{n} x_i'
local FORMATS = { 'markdown', 'latex', 'html', 'mdx' }
local FORMAT_EXTENSIONS = { html = 'html', latex = 'tex', markdown = 'md', mdx = 'mdx' }
local FORMAT_LANGUAGES = { html = 'html', latex = 'tex', markdown = 'markdown', mdx = 'markdown' }
local GRANT_SECTIONS_MAX = 16
local KINDS = { 'research manuscript', 'grant submission' }
local OPTION_DEFS = {
	{ default = true, key = 'latex_equations', label = 'LaTeX equations' },
	{ default = true, key = 'css', label = 'Embedded CSS (html)' },
	{ default = true, key = 'mdx_components', label = 'MDX components (mdx)' },
	{ default = true, key = 'markdown_extensions', label = 'Markdown extensions (footnotes, tables, TOC)' },
}

---@class PhorgeFunderSection
---@field guidance string
---@field key string
---@field label string

---@class PhorgeFunder
---@field key string
---@field label string
---@field sections PhorgeFunderSection[]

---@type PhorgeFunder[]
local FUNDERS = {
	{
		key = 'generic',
		label = 'Generic',
		sections = {
			{
				guidance = 'One page: the problem, the ask, and the outcome a funder is buying.',
				key = 'summary',
				label = 'Summary',
			},
			{
				guidance = 'Numbered, measurable aims; each aim maps to an approach element below.',
				key = 'aims',
				label = 'Aims',
			},
			{
				guidance = 'Methods per aim, with risks and the fallback for each risk.',
				key = 'approach',
				label = 'Approach',
			},
			{
				guidance = 'Phases with dates or durations; name the milestone that ends each phase.',
				key = 'timeline',
				label = 'Timeline',
			},
			{
				guidance = 'Every cost line traced to an approach element; indirect costs stated at the institution rate.',
				key = 'budget_justification',
				label = 'Budget Justification',
			},
		},
	},
	{
		key = 'nih',
		label = 'NIH',
		sections = {
			{
				guidance = 'One page: the gap, the central hypothesis, and the numbered aims the strategy delivers.',
				key = 'specific_aims',
				label = 'Specific Aims',
			},
			{
				guidance = 'Research Strategy part 1: the problem, the gap this work fills, and the impact if it succeeds.',
				key = 'significance',
				label = 'Significance',
			},
			{
				guidance = 'Research Strategy part 2: what is new — conceptual, technical, or methodological — over the prior work.',
				key = 'innovation',
				label = 'Innovation',
			},
			{
				guidance = 'Research Strategy part 3: per aim — design, methods, expected outcomes, pitfalls and alternatives.',
				key = 'approach',
				label = 'Approach',
			},
			{
				guidance = 'NIH biosketch format, five pages per contributor: education, positions, contributions to science, selected publications.',
				key = 'biosketch',
				label = 'Biosketch (placeholder)',
			},
		},
	},
	{
		key = 'nsf',
		label = 'NSF',
		sections = {
			{
				guidance = 'One page, self-contained: overview, intellectual merit, and broader impacts, each under its own heading.',
				key = 'project_summary',
				label = 'Project Summary',
			},
			{
				guidance = 'The full narrative: background, plan, and evaluation; broader impacts woven in or under their own heading.',
				key = 'project_description',
				label = 'Project Description',
			},
			{
				guidance = 'Every work cited in the summary and description, in the funder-prescribed style.',
				key = 'references_cited',
				label = 'References Cited',
			},
			{
				guidance = 'Each budget category explained and justified; subawards and equipment named explicitly.',
				key = 'budget_justification',
				label = 'Budget Justification',
			},
		},
	},
	{
		key = 'dod',
		label = 'DoD',
		sections = {
			{
				guidance = 'The work to be performed, in contract language: tasks, scope, and period of performance.',
				key = 'statement_of_work',
				label = 'Statement of Work',
			},
			{
				guidance = 'How each task is executed: methods, facilities, and the technical risks with mitigations.',
				key = 'technical_approach',
				label = 'Technical Approach',
			},
			{
				guidance = 'A table-ready list: each deliverable with its milestone date and acceptance criterion.',
				key = 'deliverables_milestones',
				label = 'Deliverables and Milestones',
			},
			{
				guidance = 'Cost by task and period, with labor categories and rates stated.',
				key = 'budget',
				label = 'Budget',
			},
		},
	},
}

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Insert block lines just before the first line matching pred,
---or append them at the end when no line matches.
---@param lines string[]
---@param pred fun(line: string): boolean
---@param block string[]
---@return string[]
local function insert_before(lines, pred, block)
	local out = {}
	local inserted = false
	for _, line in ipairs(lines) do
		if not inserted and pred(line) then
			for _, extra in ipairs(block) do
				out[#out + 1] = extra
			end
			inserted = true
		end
		out[#out + 1] = line
	end
	if not inserted then
		for _, extra in ipairs(block) do
			out[#out + 1] = extra
		end
	end
	return out
end

---Escape text for an HTML text node.
---@param text string
---@return string
local function escape_html(text)
	return (text:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'))
end

---One metadata field with a fallback (research-suite idiom).
---@param metadata table
---@param key string
---@param fallback string
---@return string
local function field(metadata, key, fallback)
	local value = metadata[key]
	if type(value) == 'string' and value ~= '' then
		return value
	end
	return fallback
end

---The funder entry for a key.
---@param key string
---@return PhorgeFunder|nil
local function funder_for(key)
	for _, funder in ipairs(FUNDERS) do
		if funder.key == key then
			return funder
		end
	end
	return nil
end

---Merge caller options over the defaults. Only known keys with
---boolean values override; anything else is ignored (the panel
---always supplies booleans, so a non-boolean is a caller bug the
---render tolerates rather than propagates).
---@param overrides table|nil
---@return table options { key = boolean }
local function merged_options(overrides)
	local out = {}
	for _, def in ipairs(OPTION_DEFS) do
		out[def.key] = def.default
	end
	if type(overrides) == 'table' then
		for _, def in ipairs(OPTION_DEFS) do
			if type(overrides[def.key]) == 'boolean' then
				out[def.key] = overrides[def.key]
			end
		end
	end
	return out
end

---research.journal, loaded lazily (keeps this module loadable
---wherever the panel loads, and the dependency explicit).
---@return table
local function journal_module()
	return require('research.journal')
end

---The $$ equation example block (markdown/mdx source form).
---@return string[]
local function equation_block_markdown()
	return { '$$', EQUATION_TEX, '$$', '' }
end

---Apply the markdown-domain options to markdown lines:
---the equation example (before the References heading) and the
---markdown extensions (TOC marker after the frontmatter, a table
---skeleton after the 'Table 1.' line, a footnote stub at the end).
---@param lines string[]
---@param options table
---@return string[]
local function markdown_post(lines, options)
	local out = lines
	if options.latex_equations then
		out = insert_before(out, function(line)
			return line:match('^#+%s+References') ~= nil
		end, equation_block_markdown())
	end
	if options.markdown_extensions then
		local with_toc = {}
		local frontmatter_closed = false
		local toc_done = false
		for index, line in ipairs(out) do
			with_toc[#with_toc + 1] = line
			if index > 1 and line == '---' then
				frontmatter_closed = true
			end
			if frontmatter_closed and not toc_done then
				with_toc[#with_toc + 1] = ''
				with_toc[#with_toc + 1] = '<!-- toc -->'
				toc_done = true
			end
		end
		if toc_done then
			out = with_toc
		end
		local with_table = {}
		local table_done = false
		for _, line in ipairs(out) do
			with_table[#with_table + 1] = line
			if not table_done and line:match('^Table 1%.') ~= nil then
				with_table[#with_table + 1] = ''
				with_table[#with_table + 1] = '| Column 1 | Column 2 | Column 3 |'
				with_table[#with_table + 1] = '| --- | --- | --- |'
				with_table[#with_table + 1] = '| <value> | <value> | <value> |'
				table_done = true
			end
		end
		out = with_table
		out[#out + 1] = ''
		out[#out + 1] = '[^1]: <footnote text>'
	end
	return out
end

---Convert guidance comment blocks and the figure placeholder to
---MDX components (the mdx_components option). Other lines pass
---through untouched.
---@param lines string[]
---@return string[]
local function mdx_components_pass(lines)
	local out = {}
	local index = 1
	while index <= #lines do
		local line = lines[index]
		if line:match('^%s*<!%-%-') ~= nil then
			local parts = {}
			local text = line:gsub('^%s*<!%-%-%s?', ''):gsub('%-%->%s*$', '')
			if text ~= '' then
				parts[#parts + 1] = text
			end
			while line:match('%-%->%s*$') == nil and index < #lines do
				index = index + 1
				line = lines[index]
				local piece = line:gsub('%-%->%s*$', ''):gsub('^%s+', ''):gsub('%s+$', '')
				if piece ~= '' then
					parts[#parts + 1] = piece
				end
			end
			out[#out + 1] = '<Callout type="note">'
			out[#out + 1] = table.concat(parts, ' ')
			out[#out + 1] = '</Callout>'
		elseif line:match('^Figure 1%.') ~= nil then
			local caption = line:gsub('"', "'")
			out[#out + 1] = '<Figure caption="' .. caption .. '" />'
		else
			out[#out + 1] = line
		end
		index = index + 1
	end
	return out
end

---Inline markdown emphasis for the HTML converter: **bold** pairs
---on one line become <strong>. Applied after escaping, so the
---markers are the only markup honoured.
---@param text string
---@return string
local function html_inline(text)
	return (escape_html(text):gsub('%*%*(.-)%*%*', '<strong>%1</strong>'))
end

---Bounded Markdown → semantic HTML conversion. Frontmatter
---becomes <head> metadata + <title>; headings, lists, comments,
---$$ math blocks, and paragraphs are converted; anything else
---becomes an escaped paragraph. Never errors.
---@param lines string[]
---@param options table
---@return string[]
local function html_convert(lines, options)
	local out = { '<!DOCTYPE html>', '<html lang="en">', '<head>', '<meta charset="utf-8">' }
	local body = {}
	local index = 1
	local title = 'Document'
	if lines[1] == '---' then
		index = 2
		while index <= #lines and lines[index] ~= '---' do
			local value = lines[index]:match('^title:%s*"(.*)"%s*$')
			if value ~= nil and value ~= '' then
				title = value
			end
			index = index + 1
		end
		index = index + 1
	end
	local has_math = false
	local in_list = false
	local function close_list()
		if in_list then
			body[#body + 1] = '</ul>'
			in_list = false
		end
	end
	while index <= #lines do
		local line = lines[index]
		if line == '$$' then
			close_list()
			local tex = {}
			index = index + 1
			while index <= #lines and lines[index] ~= '$$' do
				tex[#tex + 1] = lines[index]
				index = index + 1
			end
			has_math = true
			body[#body + 1] = '<p class="math">\\(' .. escape_html(table.concat(tex, ' ')) .. '\\)</p>'
		elseif line:match('^%s*<!%-%-') ~= nil then
			close_list()
			body[#body + 1] = line
			while line:match('%-%->%s*$') == nil and index < #lines do
				index = index + 1
				line = lines[index]
				body[#body + 1] = line
			end
		elseif line:match('^###%s+') ~= nil then
			close_list()
			body[#body + 1] = '<h3>' .. html_inline(line:gsub('^###%s+', '')) .. '</h3>'
		elseif line:match('^##%s+') ~= nil then
			close_list()
			body[#body + 1] = '<h2>' .. html_inline(line:gsub('^##%s+', '')) .. '</h2>'
		elseif line:match('^#%s+') ~= nil then
			close_list()
			body[#body + 1] = '<h1>' .. html_inline(line:gsub('^#%s+', '')) .. '</h1>'
		elseif line:match('^%-%s+') ~= nil or line:match('^%*%s+') ~= nil then
			if not in_list then
				body[#body + 1] = '<ul>'
				in_list = true
			end
			body[#body + 1] = '<li>' .. html_inline(line:gsub('^[%-%*]%s+', '')) .. '</li>'
		elseif line == '' then
			close_list()
		else
			close_list()
			body[#body + 1] = '<p>' .. html_inline(line) .. '</p>'
		end
		index = index + 1
	end
	close_list()
	out[#out + 1] = '<title>' .. escape_html(title) .. '</title>'
	if options.css then
		out[#out + 1] = '<style>'
		out[#out + 1] =
			'body { font-family: system-ui, sans-serif; margin: 2rem auto; max-width: 44rem; padding: 0 1rem; line-height: 1.55; }'
		out[#out + 1] = 'h1, h2, h3 { line-height: 1.25; }'
		out[#out + 1] = '.math { text-align: center; }'
		out[#out + 1] = '</style>'
	end
	if has_math and options.latex_equations then
		out[#out + 1] = '<script src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-mml-chtml.js"></script>'
	end
	out[#out + 1] = '</head>'
	out[#out + 1] = '<body>'
	for _, line in ipairs(body) do
		out[#out + 1] = line
	end
	out[#out + 1] = '</body>'
	out[#out + 1] = '</html>'
	return out
end

---The grant honesty note, in the comment idiom of the format.
---@param funder PhorgeFunder
---@param format string 'markdown' | 'latex'
---@return string
local function grant_note(funder, format)
	local text = (
		'Scaffold generated by Phorge from the %s section set. Section structure and guidance only — '
		.. 'verify against the current funding opportunity announcement before submission.'
	):format(funder.label)
	if format == 'latex' then
		return '% ' .. text
	end
	return '<!-- ' .. text .. ' -->'
end

---A grant scaffold in Markdown: frontmatter, one headed section
---per chosen section with its guidance comment, the honesty note.
---@param funder PhorgeFunder
---@param chosen table Set: section key → true.
---@param metadata table
---@return string[]
local function grant_markdown(funder, chosen, metadata)
	local lines = {
		'---',
		'title: "' .. field(metadata, 'title', '') .. '"',
		'funder: "' .. funder.label .. '"',
		'document: "Grant submission"',
		'---',
		'',
	}
	for _, section in ipairs(funder.sections) do
		if chosen[section.key] then
			lines[#lines + 1] = '# ' .. section.label
			lines[#lines + 1] = ''
			lines[#lines + 1] = '<!-- ' .. section.guidance .. ' -->'
			lines[#lines + 1] = ''
		end
	end
	lines[#lines + 1] = grant_note(funder, 'markdown')
	lines[#lines + 1] = ''
	return lines
end

---A grant scaffold in LaTeX, mirroring the Markdown one's shape.
---@param funder PhorgeFunder
---@param chosen table Set: section key → true.
---@param metadata table
---@return string[]
local function grant_latex(funder, chosen, metadata)
	local lines = {
		'% ' .. funder.label .. ' grant submission skeleton (LaTeX).',
		'\\documentclass[12pt]{article}',
		'\\usepackage[margin=1in]{geometry}',
		'',
		'\\title{' .. field(metadata, 'title', '<title>') .. '}',
		'\\author{<names, degrees, affiliations>}',
		'\\date{}',
		'',
		'\\begin{document}',
		'',
		'\\maketitle',
		'',
	}
	for _, section in ipairs(funder.sections) do
		if chosen[section.key] then
			lines[#lines + 1] = '\\section{' .. section.label .. '}'
			lines[#lines + 1] = '% ' .. section.guidance
			lines[#lines + 1] = ''
		end
	end
	lines[#lines + 1] = grant_note(funder, 'latex')
	lines[#lines + 1] = ''
	lines[#lines + 1] = '\\end{document}'
	lines[#lines + 1] = ''
	return lines
end

---Insert the example equation in LaTeX form before \end{document}.
---@param lines string[]
---@return string[]
local function latex_equation_insert(lines)
	return insert_before(lines, function(line)
		return line == '\\end{document}'
	end, { '\\begin{equation}', EQUATION_TEX, '\\end{equation}', '' })
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Article type labels for one journal, derived exactly as the
---research picker derives them: the requirements table's labels
---first, else the profile's plain article_types list, sorted.
---@param journal_key string
---@return string[] labels ({} for an unknown journal)
function M.article_types(journal_key)
	local journal = journal_module()
	local profile = journal.get(journal_key)
	if profile == nil then
		return {}
	end
	local labels = {}
	local requirements = profile.requirements
	if requirements ~= nil and requirements.article_types ~= nil then
		for _, entry in pairs(requirements.article_types) do
			if type(entry) == 'table' and type(entry.label) == 'string' then
				labels[#labels + 1] = entry.label
			end
		end
	end
	if #labels == 0 and profile.article_types ~= nil then
		for _, label in ipairs(profile.article_types) do
			labels[#labels + 1] = label
		end
	end
	table.sort(labels)
	return labels
end

---The default option state (all options default on).
---@return table options { key = boolean }
function M.default_options()
	return merged_options(nil)
end

---The file extension for a format ('md', 'tex', 'html', 'mdx').
---@param format string
---@return string|nil
function M.format_extension(format)
	return FORMAT_EXTENSIONS[format]
end

---The config language a format's document is written in (the
---manifest keymap derivation consumes this).
---@param format string
---@return string|nil
function M.format_language(format)
	return FORMAT_LANGUAGES[format]
end

---The four writing formats, in panel order.
---@return string[]
function M.formats()
	local out = {}
	for _, format in ipairs(FORMATS) do
		out[#out + 1] = format
	end
	return out
end

---One funder's fresh section list, every section checked.
---@param funder_key string
---@return table[]|nil sections { key, label, checked }
function M.funder_sections(funder_key)
	local funder = funder_for(funder_key)
	if funder == nil then
		return {}
	end
	assert(#funder.sections <= GRANT_SECTIONS_MAX, 'funder section set exceeds bound')
	local out = {}
	for _, section in ipairs(funder.sections) do
		out[#out + 1] = { checked = true, key = section.key, label = section.label }
	end
	return out
end

---The funder list, in panel order: { key, label }.
---@return table[]
function M.funders()
	local out = {}
	for _, funder in ipairs(FUNDERS) do
		out[#out + 1] = { key = funder.key, label = funder.label }
	end
	return out
end

---A funder's display label.
---@param funder_key string
---@return string|nil
function M.funder_label(funder_key)
	local funder = funder_for(funder_key)
	if funder == nil then
		return nil
	end
	return funder.label
end

---Whether a kind name is one of the built-in writing kinds.
---@param kind string|nil
---@return boolean
function M.is_writing_kind(kind)
	return kind == KINDS[1] or kind == KINDS[2]
end

---A journal's display name from its profile.
---@param journal_key string
---@return string|nil
function M.journal_name(journal_key)
	local profile = journal_module().get(journal_key)
	if profile == nil then
		return nil
	end
	return profile.name or journal_key
end

---The journal list for the panel: research.journal.list()
---projected to { key, name }, in the registry's own order.
---@return table[]
function M.journals()
	local out = {}
	for _, entry in ipairs(journal_module().list()) do
		out[#out + 1] = { key = entry.key, name = entry.name }
	end
	return out
end

---The built-in kind names, in panel order.
---@return string[]
function M.kinds()
	local out = {}
	for _, kind in ipairs(KINDS) do
		out[#out + 1] = kind
	end
	return out
end

---The option definitions, in panel order:
---{ key, label, default }.
---@return table[]
function M.option_defs()
	local out = {}
	for _, def in ipairs(OPTION_DEFS) do
		out[#out + 1] = { default = def.default, key = def.key, label = def.label }
	end
	return out
end

---Render one writing document. spec:
---{ kind, journal_key | funder, article_type, format,
---options = { key = boolean }, metadata = table,
---grant_sections = string[] (chosen keys; nil = all) }.
---@param spec table
---@return string[]|nil lines, string|nil error
function M.render(spec)
	if type(spec) ~= 'table' or not M.is_writing_kind(spec.kind) then
		return nil, 'spec.kind must be a writing kind'
	end
	local format = spec.format
	if FORMAT_EXTENSIONS[format] == nil then
		return nil, 'unknown writing format: ' .. tostring(format)
	end
	local options = merged_options(spec.options)
	local metadata = type(spec.metadata) == 'table' and spec.metadata or {}
	local base_format = format == 'latex' and 'latex' or 'markdown'
	local lines ---@type string[]
	if spec.kind == KINDS[1] then
		if type(spec.journal_key) ~= 'string' or spec.journal_key == '' then
			return nil, 'spec.journal_key is required for a manuscript'
		end
		if type(spec.article_type) ~= 'string' or spec.article_type == '' then
			return nil, 'spec.article_type is required for a manuscript'
		end
		local templates = require('research.templates')
		local rendered, err = templates.render(spec.journal_key, spec.article_type, base_format, metadata)
		if rendered == nil then
			return nil, err
		end
		lines = rendered
	else
		local funder = type(spec.funder) == 'string' and funder_for(spec.funder) or nil
		if funder == nil then
			return nil, 'unknown funder: ' .. tostring(spec.funder)
		end
		local chosen = {}
		if type(spec.grant_sections) == 'table' then
			for _, key in ipairs(spec.grant_sections) do
				chosen[key] = true
			end
		else
			for _, section in ipairs(funder.sections) do
				chosen[section.key] = true
			end
		end
		if base_format == 'latex' then
			lines = grant_latex(funder, chosen, metadata)
		else
			lines = grant_markdown(funder, chosen, metadata)
		end
	end
	if format == 'latex' then
		if options.latex_equations then
			lines = latex_equation_insert(lines)
		end
		return lines
	end
	lines = markdown_post(lines, options)
	if format == 'mdx' then
		if options.mdx_components then
			lines = mdx_components_pass(lines)
		end
		return lines
	end
	if format == 'html' then
		return html_convert(lines, options)
	end
	return lines
end

return M
