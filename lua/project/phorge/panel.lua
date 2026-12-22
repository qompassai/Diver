-- /qompassai/Diver/lua/project/phorge/panel.lua
-- Qompass AI Diver Phorge Panel
---@module 'project.phorge.panel'
-- A stepped wizard over two families of projects: one screen
-- per step, a breadcrumb of the steps and the choices so far
-- always on top. Steps walk platform, output, then language
-- (programming) or the writing pipeline's own steps, framework,
-- cell (when a framework holds more than one), skills, MCP
-- servers, name, lane. Writing (the documentation platform)
-- walks output, journal or funder, article type or sections,
-- file type, options, then name and lane. The axes
-- (project.phorge.axes) map cells to platform × output; the
-- legacy kind is derived from the axes and kept for favorites
-- and skill relevance. Each step's highlighted entry shows a
-- detail card (project.phorge.wizard + metadata): logo art,
-- description, and for frameworks the docs link and examples.
-- Steps are revisitable in any order; changing an earlier
-- answer re-filters and resets the steps that depend on it.
-- Esc closes with no side effects. The pure state functions
-- (new_state/choose/toggle/move/render_lines/can_generate) carry
-- no UI and are the spec surface; open() is the thin UI shell.
-- SPDX-License-Identifier: Apache-2.0
local axes = require('project.phorge.axes')
local catalogue = require('project.phorge.catalogue')
local favorites = require('project.phorge.favorites')
local metadata = require('project.phorge.metadata')
local wizard = require('project.phorge.wizard')
local writing = require('project.phorge.writing')
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local DOC_LINES_MAX = 30
local KIND_ICONS = {
	desktop = '󰍹',
	library = '󰌱',
	['mcp server'] = '󰒋',
	mobile = '󰄜',
	['research manuscript'] = '󰼭',
	script = '󰯂',
	['web app'] = '󰖟',
	['grant submission'] = '󱨋',
}
local LANES = { 'qompass', 'ntranch' }
local SECTION_TITLES = {
	article_type = 'Article type',
	cell = 'Cell',
	docs = 'Docs',
	favorites = 'Favorites',
	format = 'File type',
	framework = 'Framework',
	funder = 'Funder',
	journal = 'Journal',
	kind = 'Kind',
	lane = 'Lane',
	language = 'Language',
	output = 'Output',
	platform = 'Platform',
	mcps = 'MCP servers (space toggles)',
	name = 'Name',
	options = 'Options (space toggles)',
	sections = 'Sections (space toggles)',
	skills = 'Skills (space toggles)',
}
---@class PhorgePanelState
---@field cells PhorgeCell[]
---@field cursor integer Cursor index within the current section.
---@field description string|nil
---@field docs table { status = string, files = string[], active = integer, text = string|nil, cell = PhorgeCell|nil }
---@field docs_on boolean
---@field favorites PhorgeFavorite[]
---@field favorites_pending table|nil { skills = string[]|nil, mcps = string[]|nil }
---@field framework string|nil
---@field kind string|nil
---@field lane string
---@field output string|nil Wizard output id (axes), nil until chosen.
---@field platform string|nil Wizard platform id (axes), nil until chosen.
---@field language string|nil
---@field mcps table { status = string, items = table[], degraded = string|nil, official_items = table[], official_degraded = string|nil, query = string|nil, view = string }
---@field name string
---@field name_status table|nil { status = string, detail = string }
---@field questions table|nil
---@field section_idx integer
---@field selected_cell PhorgeCell|nil
---@field sha string
---@field skills table { status = string, items = table[], degraded = string|nil, show_all = boolean|nil }
---@field writing table|nil { article_type = string|nil, format = string|nil, funder = string|nil, grant_sections = table[]|nil, journal_key = string|nil, options = table }

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
local icons_cache = nil

---The config's own icon module, loaded lazily (nil-safe).
---@return table|nil
local function ui_icons()
	if icons_cache == nil then
		local ok, icons = pcall(require, 'config.ui.icons')
		icons_cache = ok and type(icons) == 'table' and icons or false
	end
	return icons_cache or nil
end

---Devicon glyph + colour for a language name, when known.
---@param language string|nil
---@return string|nil glyph, string|nil color
local function language_icon(language)
	local icons = ui_icons()
	if icons == nil or type(icons.filetype_icon) ~= 'function' or type(language) ~= 'string' then
		return nil, nil
	end
	local entry = icons.filetype_icon(language)
	if entry == nil then
		return nil, nil
	end
	return entry.glyph, entry.color
end

---Header glyph for a section (the language section carries the
---chosen language's own devicon once one is picked).
---@param state PhorgePanelState
---@param section string
---@return string glyph ('' when none)
local function section_icon(state, section)
	if section == 'favorites' then
		return ''
	elseif section == 'platform' then
		return '󰀻'
	elseif section == 'output' then
		return '󰈔'
	elseif section == 'kind' then
		return '󰀻'
	elseif section == 'language' then
		return language_icon(state.language) or '󰈔'
	elseif section == 'framework' then
		return '󰐱'
	elseif section == 'cell' then
		return '󰌨'
	elseif section == 'skills' then
		return '󰠱'
	elseif section == 'mcps' then
		return '󰒋'
	elseif section == 'name' then
		return '󰓹'
	elseif section == 'lane' then
		return '󰇧'
	elseif section == 'journal' then
		return '󰀨'
	elseif section == 'article_type' then
		return '󰖰'
	elseif section == 'funder' then
		return '󱨋'
	elseif section == 'sections' then
		return '󰋘'
	elseif section == 'format' then
		return '󰈚'
	elseif section == 'options' then
		return '󰘮'
	elseif section == 'docs' then
		return '󱓷'
	end
	return ''
end

---The MCP items the MCP section currently displays and
---toggles: the official search results while the official view
---is up, the fleet listing otherwise.
---@param state PhorgePanelState
---@return table[] items
local function active_mcps(state)
	if state.mcps ~= nil and state.mcps.view == 'official' then
		return state.mcps.official_items or {}
	end
	return state.mcps.items or {}
end

---Every kind the panel offers: the catalogue's kinds first,
---then the built-in writing kinds.
---@param state PhorgePanelState
---@return string[]
local function all_kinds(state)
	local out = catalogue.kinds_present(state.cells)
	for _, kind in ipairs(writing.kinds()) do
		out[#out + 1] = kind
	end
	return out
end

---Candidate cells for the current selection. With a wizard
---output chosen the axes decide; without one (the favorites /
---kind-compat path) the legacy kind decides, unfiltered.
---@param state PhorgePanelState
---@return PhorgeCell[]
local function candidate_cells(state)
	if state.language == nil or state.framework == nil then
		return {}
	end
	if state.output ~= nil and state.platform ~= nil then
		return axes.cells_for(state.cells, state.platform, state.output, state.language, state.framework)
	end
	if state.kind == nil then
		return {}
	end
	return catalogue.cells_for(state.cells, state.kind, state.language, state.framework)
end

---Languages the language step offers for the current
---selection (axes when an output is chosen, kind otherwise).
---@param state PhorgePanelState
---@return string[]
local function panel_languages(state)
	if state.output ~= nil and state.platform ~= nil then
		return axes.languages_for(state.cells, state.platform, state.output)
	end
	if state.kind ~= nil then
		return catalogue.languages_for(state.cells, state.kind)
	end
	return {}
end

---Frameworks the framework step offers (same rule as
---panel_languages).
---@param state PhorgePanelState
---@return string[]
local function panel_frameworks(state)
	if state.output ~= nil and state.platform ~= nil and state.language ~= nil then
		return axes.frameworks_for(state.cells, state.platform, state.output, state.language)
	end
	if state.kind ~= nil and state.language ~= nil then
		return catalogue.frameworks_for(state.cells, state.kind, state.language)
	end
	return {}
end

---The detail-card metadata entry for the highlighted row of
---one of the wizard's described steps (nil for steps without
---cards). Mirrors section_rows' row order exactly.
---@param state PhorgePanelState
---@param section string
---@param index integer
---@return table|nil entry
local function detail_entry(state, section, index)
	if section == 'platform' then
		local rows = axes.platforms_for(state.cells)
		local row = rows[index]
		if row == nil then
			return nil
		end
		for _, platform in ipairs(metadata.PLATFORMS) do
			if platform.id == row.id then
				return {
					available = row.available,
					description = platform.description,
					mark = platform.mark,
				}
			end
		end
	elseif section == 'output' then
		if state.platform == nil then
			return nil
		end
		local row = axes.outputs_for(state.cells, state.platform)[index]
		if row == nil then
			return nil
		end
		local entry = metadata.OUTPUTS[row.id]
		if entry == nil then
			return nil
		end
		return { available = row.available, description = entry.description, mark = entry.mark or entry.label:sub(1, 2) }
	elseif section == 'language' then
		local language = panel_languages(state)[index]
		if language == nil then
			return nil
		end
		local entry = metadata.LANGUAGES[language]
		return {
			description = entry ~= nil and entry.description or ('The ' .. language .. ' language templates.'),
			mark = entry ~= nil and entry.mark or language:sub(1, 2),
		}
	elseif section == 'framework' then
		local framework = panel_frameworks(state)[index]
		if framework == nil then
			return nil
		end
		return metadata.FRAMEWORKS[framework]
	elseif section == 'format' then
		local filetype = metadata.FILETYPES[index]
		if filetype == nil then
			return nil
		end
		return { available = filetype.available, description = filetype.description, mark = filetype.mark }
	elseif section == 'cell' then
		local cell = candidate_cells(state)[index]
		if cell == nil then
			return nil
		end
		return {
			description = ('Template cell ' .. cell.path .. ' (freeze ' .. tostring(cell.freeze or 'unpinned'):sub(1, 12) .. ').'),
			mark = 'Ce',
		}
	end
	return nil
end

---Word tokens of a text (lowercased, at least three characters):
---the relevance signal's atoms. Punctuation and dashes split, so
---'web app' yields { web, app } and 'tiger-style-rust' yields
---{ tiger, style, rust }.
---@param text string|nil
---@return table<string, boolean> tokens
local function word_tokens(text)
	local tokens = {}
	if type(text) ~= 'string' then
		return tokens
	end
	for token in text:lower():gmatch('[%w]+') do
		if #token >= 3 then
			tokens[token] = true
		end
	end
	return tokens
end

---The context a skill is judged against: the chosen kind, refined
---by the chosen language and framework once picked.
---@param state PhorgePanelState
---@return table<string, boolean> tokens
local function skill_context_tokens(state)
	local tokens = word_tokens(state.kind)
	for token in pairs(word_tokens(state.language)) do
		tokens[token] = true
	end
	for token in pairs(word_tokens(state.framework)) do
		tokens[token] = true
	end
	return tokens
end

---One skill's relevance score: how many context tokens appear in
---the skill's own signal (frontmatter name + description, carried
---on the item as detail; the bloch route's items carry a name
---only, so the name alone is their signal).
---@param item table
---@param context table<string, boolean>
---@return integer score
local function skill_score(item, context)
	local signal = word_tokens(item.name)
	for token in pairs(word_tokens(item.detail or item.description)) do
		signal[token] = true
	end
	local score = 0
	for token in pairs(context) do
		if signal[token] then
			score = score + 1
		end
	end
	return score
end

---The skills the section presents, as item references (checked
---state lives on the items, so view switches never lose a check
---and the full listing in state.skills.items is never reordered).
---Deterministic order: score descending, then name ascending,
---then original position. With no kind chosen there is nothing
---to be relevant to, so every item presents; with a kind chosen
---only scoring items present unless show_all is set, in which
---case every item presents, relevant first.
---@param state PhorgePanelState
---@return table[] items
local function presented_skills(state)
	local listing = state.skills
	if type(listing) ~= 'table' or type(listing.items) ~= 'table' then
		return {}
	end
	local context = skill_context_tokens(state)
	local scored = {}
	for index, item in ipairs(listing.items) do
		scored[#scored + 1] = { index = index, item = item, score = skill_score(item, context) }
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		if a.item.name ~= b.item.name then
			return a.item.name < b.item.name
		end
		return a.index < b.index
	end)
	local out = {}
	local include_unscored = state.kind == nil or listing.show_all == true
	for _, entry in ipairs(scored) do
		if entry.score > 0 or include_unscored then
			out[#out + 1] = entry.item
		end
	end
	return out
end

---The skills section's view-state note (nil when the listing is
---not ready): the section always says whether it is filtered,
---and by what.
---@param state PhorgePanelState
---@return string|nil note
local function skills_view_note(state)
	local listing = state.skills
	if type(listing) ~= 'table' or listing.status ~= 'ready' then
		return nil
	end
	if state.kind == nil then
		return 'all skills shown (choose a kind to filter by relevance)'
	end
	if listing.show_all == true then
		return 'all skills shown, relevant first (a: relevant only)'
	end
	return 'relevant skills only (a: show all)'
end

---Items of one section as display rows.
---@param state PhorgePanelState
---@param section string
---@return table[] rows { label = string, marker = string }
local function section_rows(state, section)
	local rows = {}
	if section == 'favorites' then
		for _, fav in ipairs(state.favorites or {}) do
			rows[#rows + 1] = {
				icon = '',
				icon_hl = 'PhorgeKindIcon',
				label = fav.name .. '  · ' .. favorites.summary(fav),
				marker = ' ',
			}
		end
	elseif section == 'platform' then
		for _, row in ipairs(axes.platforms_for(state.cells)) do
			local glyph = nil
			for _, platform in ipairs(metadata.PLATFORMS) do
				if platform.id == row.id then
					glyph = platform.glyph
				end
			end
			rows[#rows + 1] = {
				icon = glyph,
				icon_hl = 'PhorgeKindIcon',
				label = row.id:sub(1, 1):upper() .. row.id:sub(2) .. (row.available and '' or ' (unavailable)'),
				marker = state.platform == row.id and '●' or '○',
			}
		end
	elseif section == 'output' then
		if state.platform ~= nil then
			for _, row in ipairs(axes.outputs_for(state.cells, state.platform)) do
				local entry = metadata.OUTPUTS[row.id]
				rows[#rows + 1] = {
					label = (entry ~= nil and entry.label or row.id) .. (row.available and '' or ' (unavailable)'),
					marker = state.output == row.id and '●' or '○',
				}
			end
		end
	elseif section == 'kind' then
		for _, kind in ipairs(all_kinds(state)) do
			rows[#rows + 1] = {
				icon = KIND_ICONS[kind:lower()],
				icon_hl = 'PhorgeKindIcon',
				label = kind,
				marker = state.kind == kind and '●' or '○',
			}
		end
	elseif section == 'language' then
		local languages = panel_languages(state)
		for _, language in ipairs(languages) do
			local glyph, color = language_icon(language)
			rows[#rows + 1] = {
				icon = glyph,
				icon_color = color,
				label = language,
				marker = state.language == language and '●' or '○',
			}
		end
	elseif section == 'framework' then
		local frameworks = panel_frameworks(state)
		local glyph, color = language_icon(state.language)
		for _, framework in ipairs(frameworks) do
			rows[#rows + 1] = {
				icon = glyph,
				icon_color = color,
				label = framework,
				marker = state.framework == framework and '●' or '○',
			}
		end
	elseif section == 'cell' then
		for _, cell in ipairs(candidate_cells(state)) do
			rows[#rows + 1] = {
				icon = '󰌨',
				icon_hl = 'PhorgeCellIcon',
				label = cell.cell,
				marker = state.selected_cell == cell and '●' or '○',
			}
		end
	elseif section == 'skills' then
		local listing = state[section]
		if listing.status == 'not_loaded' then
			rows[#rows + 1] = { label = '(press l to load skills)', marker = ' ' }
		elseif listing.status ~= 'ready' then
			rows[#rows + 1] = { label = '(loading…)', marker = ' ' }
		else
			local presented = presented_skills(state)
			if #presented == 0 and state.kind ~= nil and listing.show_all ~= true then
				rows[#rows + 1] = { label = '(no skills match this kind — press a to show all)', marker = ' ' }
			end
			for _, item in ipairs(presented) do
				rows[#rows + 1] = { label = item.name, marker = item.checked and '[x]' or '[ ]' }
			end
		end
	elseif section == 'mcps' then
		if state.mcps.view == 'official' then
			if state.mcps.query == nil then
				rows[#rows + 1] = { label = '(press / to search the official registry)', marker = ' ' }
			elseif #active_mcps(state) == 0 then
				rows[#rows + 1] = { label = '(no official results)', marker = ' ' }
			else
				for _, item in ipairs(active_mcps(state)) do
					rows[#rows + 1] = {
						label = item.name .. '  [official]',
						marker = item.checked and '[x]' or '[ ]',
					}
				end
			end
		elseif state.mcps.status ~= 'ready' then
			rows[#rows + 1] = { label = '(loading…)', marker = ' ' }
		else
			for _, item in ipairs(state.mcps.items) do
				rows[#rows + 1] = {
					label = item.name .. '  [' .. (item.source or 'fleet') .. ']',
					marker = item.checked and '[x]' or '[ ]',
				}
			end
		end
	elseif section == 'docs' then
		local docs = state.docs
		if writing.is_writing_kind(state.kind) then
			rows[#rows + 1] = { label = '(no cell documentation for built-in kinds)', marker = ' ' }
		elseif state.selected_cell == nil then
			rows[#rows + 1] = { label = '(choose a framework first)', marker = ' ' }
		elseif docs == nil or docs.status == 'idle' or docs.status == 'loading' then
			rows[#rows + 1] = { label = '(loading…)', marker = ' ' }
		elseif docs.status == 'error' then
			rows[#rows + 1] = { label = '(docs unavailable)', marker = ' ' }
		elseif #docs.files == 0 then
			rows[#rows + 1] = { label = '(no docs in this cell)', marker = ' ' }
		else
			for index, file in ipairs(docs.files) do
				rows[#rows + 1] = {
					icon = '󰈙',
					icon_hl = 'PhorgeDocIcon',
					label = file,
					marker = docs.active == index and '●' or '○',
				}
			end
		end
	elseif section == 'journal' then
		for _, entry in ipairs(writing.journals()) do
			rows[#rows + 1] = {
				icon = '󱓷',
				icon_hl = 'PhorgeKindIcon',
				label = entry.name,
				marker = state.writing ~= nil and state.writing.journal_key == entry.key and '●' or '○',
			}
		end
	elseif section == 'article_type' then
		local types = {}
		if state.writing ~= nil and state.writing.journal_key ~= nil then
			types = writing.article_types(state.writing.journal_key)
		end
		for _, label in ipairs(types) do
			rows[#rows + 1] = {
				label = label,
				marker = state.writing ~= nil and state.writing.article_type == label and '●' or '○',
			}
		end
	elseif section == 'funder' then
		for _, entry in ipairs(writing.funders()) do
			rows[#rows + 1] = {
				icon = '󱨋',
				icon_hl = 'PhorgeKindIcon',
				label = entry.label,
				marker = state.writing ~= nil and state.writing.funder == entry.key and '●' or '○',
			}
		end
	elseif section == 'sections' then
		if state.writing ~= nil and state.writing.grant_sections ~= nil then
			for _, entry in ipairs(state.writing.grant_sections) do
				rows[#rows + 1] = { label = entry.label, marker = entry.checked and '[x]' or '[ ]' }
			end
		end
	elseif section == 'format' then
		for _, filetype in ipairs(metadata.FILETYPES) do
			local label = '.' .. filetype.ext
			if filetype.format ~= nil then
				label = label .. ' — ' .. filetype.format
			end
			if not filetype.available then
				label = label .. ' (unavailable — no generator)'
			end
			rows[#rows + 1] = {
				label = label,
				marker = state.writing ~= nil and filetype.format ~= nil and state.writing.format == filetype.format and '●'
					or '○',
			}
		end
	elseif section == 'options' then
		if state.writing ~= nil then
			for _, def in ipairs(writing.option_defs()) do
				rows[#rows + 1] = { label = def.label, marker = state.writing.options[def.key] and '[x]' or '[ ]' }
			end
		end
	elseif section == 'name' then
		local label = state.name == '' and '(press Enter to name the project)' or state.name
		rows[#rows + 1] = { label = label, marker = ' ' }
	elseif section == 'lane' then
		for _, lane in ipairs(LANES) do
			rows[#rows + 1] = { label = lane, marker = state.lane == lane and '●' or '○' }
		end
	end
	return rows
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Whether generation may proceed, and why not when it may not.
---@param state PhorgePanelState
---@return boolean ok, string reason
function M.can_generate(state)
	if writing.is_writing_kind(state.kind) then
		local w = state.writing
		if w == nil then
			return false, 'choose a kind first'
		end
		if state.kind == 'research manuscript' then
			if w.journal_key == nil then
				return false, 'choose a journal first'
			end
			if w.article_type == nil then
				return false, 'choose an article type first'
			end
		elseif w.funder == nil then
			return false, 'choose a funder first'
		end
		if w.format == nil then
			return false, 'choose a format first'
		end
	elseif state.selected_cell == nil then
		return false, 'choose a kind, language, and framework first'
	end
	if state.name == '' then
		return false, 'name the project first'
	end
	if state.name_status ~= nil and state.name_status.status == 'taken' then
		return false, 'name refused: ' .. state.name_status.detail
	end
	if state.name_status == nil then
		return false, 'name check has not run yet'
	end
	return true, ''
end

---Apply a single-choice selection in a section, resetting the
---sections that depend on it.
---@param state PhorgePanelState
---@param section string
---@param index integer
function M.choose(state, section, index)
	if section == 'platform' then
		local rows = axes.platforms_for(state.cells)
		local row = rows[index]
		if row ~= nil and row.available and row.id ~= state.platform then
			state.platform = row.id
			state.output = nil
			state.kind = nil
			state.language = nil
			state.framework = nil
			state.selected_cell = nil
			state.questions = nil
			state.writing = nil
		end
	elseif section == 'output' then
		if state.platform ~= nil then
			local row = axes.outputs_for(state.cells, state.platform)[index]
			if row ~= nil and row.available and row.id ~= state.output then
				if state.platform == 'writing' then
					local kind = row.id == 'manuscript' and 'research manuscript' or 'grant submission'
					local kinds = all_kinds(state)
					for i, candidate in ipairs(kinds) do
						if candidate == kind then
							M.choose(state, 'kind', i)
						end
					end
				else
					local kind = axes.kind_for(state.platform, row.id)
					if kind ~= nil then
						state.output = row.id
						state.kind = kind
						state.language = nil
						state.framework = nil
						state.selected_cell = nil
						state.questions = nil
						state.writing = nil
					end
				end
			end
		end
	elseif section == 'kind' then
		local kinds = all_kinds(state)
		if kinds[index] ~= nil and kinds[index] ~= state.kind then
			state.kind = kinds[index]
			state.platform = axes.platform_for_kind(state.kind)
			state.output = state.kind == 'research manuscript' and 'manuscript'
				or state.kind == 'grant submission' and 'grant'
				or nil
			state.language = nil
			state.framework = nil
			state.selected_cell = nil
			state.questions = nil
			if writing.is_writing_kind(state.kind) then
				state.writing = {
					article_type = nil,
					format = nil,
					funder = nil,
					grant_sections = nil,
					journal_key = nil,
					options = writing.default_options(),
				}
			else
				state.writing = nil
			end
		end
	elseif section == 'language' then
		local languages = panel_languages(state)
		if languages[index] ~= nil and languages[index] ~= state.language then
			state.language = languages[index]
			state.framework = nil
			state.selected_cell = nil
			state.questions = nil
		end
	elseif section == 'framework' then
		local frameworks = panel_frameworks(state)
		if frameworks[index] ~= nil and frameworks[index] ~= state.framework then
			state.framework = frameworks[index]
			state.questions = nil
			local cells = candidate_cells(state)
			state.selected_cell = #cells == 1 and cells[1] or nil
		end
	elseif section == 'cell' then
		local cells = candidate_cells(state)
		if cells[index] ~= nil then
			state.selected_cell = cells[index]
			state.questions = nil
		end
	elseif section == 'docs' then
		if state.docs ~= nil and state.docs.files[index] ~= nil then
			state.docs.active = index
			state.docs.text = nil
		end
	elseif section == 'journal' then
		local journals = writing.journals()
		if state.writing ~= nil and journals[index] ~= nil and journals[index].key ~= state.writing.journal_key then
			state.writing.journal_key = journals[index].key
			state.writing.article_type = nil
		end
	elseif section == 'article_type' then
		if state.writing ~= nil and state.writing.journal_key ~= nil then
			local types = writing.article_types(state.writing.journal_key)
			if types[index] ~= nil then
				state.writing.article_type = types[index]
			end
		end
	elseif section == 'funder' then
		local funders = writing.funders()
		if state.writing ~= nil and funders[index] ~= nil and funders[index].key ~= state.writing.funder then
			state.writing.funder = funders[index].key
			state.writing.grant_sections = writing.funder_sections(funders[index].key)
		end
	elseif section == 'format' then
		local filetype = metadata.FILETYPES[index]
		if state.writing ~= nil and filetype ~= nil and filetype.available and filetype.format ~= nil then
			state.writing.format = filetype.format
		end
	elseif section == 'lane' then
		if LANES[index] ~= nil then
			state.lane = LANES[index]
		end
	end
end

---Move the section cursor by one (Tab direction).
---@param state PhorgePanelState
---@param delta integer
function M.goto_section(state, delta)
	local sections = M.sections(state)
	state.section_idx = ((state.section_idx - 1 + delta) % #sections) + 1
	state.cursor = 1
end

---The lane names, in panel order (a copy — callers may not
---mutate the panel's own list).
---@return string[]
function M.lanes()
	local out = {}
	for _, lane in ipairs(LANES) do
		out[#out + 1] = lane
	end
	return out
end

---Reload the favorites store into the state (the panel shell
---calls this on open and after every save/delete), clamping
---the section cursor if the sections shrank.
---@param state PhorgePanelState
---@return string[] notices
function M.load_favorites(state)
	local list, notices = favorites.load()
	state.favorites = list
	if state.section_idx > #M.sections(state) then
		state.section_idx = #M.sections(state)
		state.cursor = 1
	end
	return notices
end

---Move the item cursor within the current section (bounded).
---@param state PhorgePanelState
---@param delta integer
function M.move(state, delta)
	local section = M.sections(state)[state.section_idx]
	local rows = section_rows(state, section)
	if #rows == 0 then
		state.cursor = 1
		return
	end
	state.cursor = math.max(1, math.min(#rows, state.cursor + delta))
end

---A fresh panel state over a loaded catalogue.
---@param cells PhorgeCell[]
---@param sha string
---@return PhorgePanelState
function M.new_state(cells, sha)
	return {
		cells = cells,
		cursor = 1,
		description = nil,
		docs = { active = 1, cell = nil, files = {}, status = 'idle', text = nil },
		docs_on = false,
		favorites = {},
		framework = nil,
		kind = nil,
		lane = LANES[1],
		language = nil,
		mcps = {
			degraded = nil,
			items = {},
			official_degraded = nil,
			official_items = {},
			query = nil,
			status = 'loading',
			view = 'fleet',
		},
		name = '',
		name_status = nil,
		os = nil,
		output = nil,
		platform = nil,
		questions = nil,
		section_idx = 1,
		selected_cell = nil,
		sha = sha,
		skills = { degraded = nil, items = {}, show_all = false, status = 'not_loaded' },
		writing = nil,
	}
end

---The skills the section currently presents (see the local
---presented_skills for the mechanism). Exported so favorites
---application and specs resolve the same presented order the
---user sees.
---@param state PhorgePanelState
---@return table[] items
function M.presented_skills(state)
	return presented_skills(state)
end

---The active document's body lines for the docs section (bounded
---to DOC_LINES_MAX, with a named remainder line).
---@param state PhorgePanelState
---@return string[] lines
local function doc_body_lines(state)
	local docs = state.docs
	if docs == nil or docs.status ~= 'ready' or type(docs.text) ~= 'string' then
		return {}
	end
	local out = {}
	local total = 0
	for line in (docs.text .. '\n'):gmatch('(.-)\n') do
		total = total + 1
		if total <= DOC_LINES_MAX then
			out[#out + 1] = '   ' .. line
		end
	end
	if total > DOC_LINES_MAX then
		out[#out + 1] = ('   … %d more lines in %s'):format(total - DOC_LINES_MAX, docs.files[docs.active] or '')
	end
	return out
end

---Render the wizard to lines: the title, the breadcrumb of
---steps and choices so far, ONLY the current step's screen —
---the highlighted entry's detail card (image, then its short
---description) ABOVE the step's choice rows — the summary, a
---one-line status for steps whose state the user must not
---lose sight of (the skills listing), and the footer.
---Also returns the line number the cursor belongs on, the
---highlight spans for the UI shell, and the byte column of the
---selected row's icon (its marker when the row carries no icon;
---0 when the step has no rows), so the shell can park the real
---cursor on the travelling icon.
---A span is { line = integer, role = string, ranges = table[] },
---a range { col, end_col, role, hl|nil, color|nil } in byte columns.
---@param state PhorgePanelState
---@return string[] lines, integer cursor_line, table[] spans, integer cursor_col
function M.render_lines(state)
	local lines = {}
	local spans = {}
	local function add_span(line_no, role, ranges)
		spans[#spans + 1] = { line = line_no, ranges = ranges or {}, role = role }
	end
	lines[#lines + 1] = '󰢛 PHORGE — new project  (catalogue ' .. state.sha:sub(1, 8) .. ')'
	add_span(#lines, 'title')
	local steps = M.sections(state)
	local current = steps[state.section_idx]
	local labels = {}
	if state.platform ~= nil then
		labels.platform = state.platform:sub(1, 1):upper() .. state.platform:sub(2)
	end
	if state.output ~= nil then
		local entry = metadata.OUTPUTS[state.output]
		labels.output = entry ~= nil and entry.label or state.output
	end
	if state.language ~= nil then
		labels.language = state.language
	end
	if state.framework ~= nil then
		labels.framework = state.framework
	end
	if writing.is_writing_kind(state.kind) and state.writing ~= nil and state.writing.format ~= nil then
		labels.format = '.' .. writing.format_extension(state.writing.format)
	end
	if state.name ~= '' then
		labels.name = state.name
	end
	labels.lane = state.lane
	lines[#lines + 1] = wizard.breadcrumb(steps, state.section_idx, labels)
	add_span(#lines, 'note')
	local cursor_line = 1
	local cursor_col = 0
	local section = current
	lines[#lines + 1] = ''
	local icon = section_icon(state, section)
	lines[#lines + 1] = '── ' .. (icon ~= '' and (icon .. ' ') or '') .. SECTION_TITLES[section] .. ' ──'
	add_span(#lines, 'section')
	local rows = section_rows(state, section)
	if #rows == 0 then
		lines[#lines + 1] = '   (choose above first)'
		add_span(#lines, 'note')
	end
	local entry = detail_entry(state, section, state.cursor)
	if entry ~= nil then
		lines[#lines + 1] = ''
		local art = entry.mark ~= nil and wizard.load_art(entry.mark) or nil
		for _, card_line in ipairs(wizard.detail_lines(entry, art)) do
			lines[#lines + 1] = card_line
			add_span(#lines, 'note')
		end
		lines[#lines + 1] = ''
	end
	for index, row in ipairs(rows) do
		local is_cursor = index == state.cursor
		local pointer = is_cursor and '▸' or ' '
		local marker_col = #pointer + 1
		local ranges = {}
		if row.marker == '●' then
			ranges[#ranges + 1] = { col = marker_col, end_col = marker_col + #row.marker, role = 'selected' }
		elseif row.marker == '[x]' then
			ranges[#ranges + 1] = { col = marker_col, end_col = marker_col + #row.marker, role = 'checked' }
		elseif row.marker == '○' or row.marker == '[ ]' then
			ranges[#ranges + 1] = { col = marker_col, end_col = marker_col + #row.marker, role = 'dim' }
		end
		local row_cursor_col = marker_col
		local text = pointer .. ' ' .. row.marker .. ' '
		if row.icon ~= nil then
			local icon_col = #text
			row_cursor_col = icon_col
			ranges[#ranges + 1] = {
				col = icon_col,
				color = row.icon_color,
				end_col = icon_col + #row.icon,
				hl = row.icon_hl,
				role = 'icon',
			}
			text = text .. row.icon .. ' '
		end
		text = text .. row.label
		lines[#lines + 1] = text
		add_span(#lines, is_cursor and 'cursor' or 'row', ranges)
		if is_cursor then
			cursor_line = #lines
			cursor_col = row_cursor_col
		end
	end
	if section == 'name' and state.name_status ~= nil then
		lines[#lines + 1] = '   name check: ' .. state.name_status.detail
		add_span(#lines, 'note')
	end
	local listing = (section == 'skills' or section == 'mcps') and state[section] or nil
	if listing ~= nil and listing.degraded ~= nil then
		lines[#lines + 1] = '   ⚠ ' .. listing.degraded
		add_span(#lines, 'warn')
	end
	if section == 'skills' then
		local note = skills_view_note(state)
		if note ~= nil then
			lines[#lines + 1] = '   ' .. note
			add_span(#lines, 'note')
		end
	end
	if section == 'mcps' and state.mcps.view == 'official' then
		lines[#lines + 1] = '   official registry results for "'
			.. (state.mcps.query or '')
			.. '"  (/ search again · f fleet list)'
		add_span(#lines, 'note')
		if state.mcps.official_degraded ~= nil then
			lines[#lines + 1] = '   ⚠ ' .. state.mcps.official_degraded
			add_span(#lines, 'warn')
		end
	end
	if section == 'docs' then
		for _, body_line in ipairs(doc_body_lines(state)) do
			lines[#lines + 1] = body_line
			add_span(#lines, 'doc')
		end
	end
	lines[#lines + 1] = ''
	local summary = '→ '
	if writing.is_writing_kind(state.kind) and state.writing ~= nil then
		local w = state.writing
		summary = summary .. state.kind
		local venue = nil
		if w.journal_key ~= nil then
			venue = writing.journal_name(w.journal_key)
		elseif w.funder ~= nil then
			venue = writing.funder_label(w.funder)
		end
		if venue ~= nil then
			summary = summary .. ' · ' .. venue
		end
		if w.article_type ~= nil then
			summary = summary .. ' · ' .. w.article_type
		end
		if w.format ~= nil then
			summary = summary .. ' · ' .. w.format
		end
	else
		summary = summary .. (state.selected_cell ~= nil and state.selected_cell.path or '(no cell chosen)')
	end
	if state.name ~= '' then
		summary = summary .. '  as  ' .. state.name .. '  [' .. state.lane .. ']'
	end
	lines[#lines + 1] = summary
	add_span(#lines, 'summary')
	if current ~= 'skills' then
		local skills_status = nil
		if state.skills.status == 'not_loaded' then
			skills_status = '(press l to load skills)'
		elseif state.skills.status == 'ready' then
			if #presented_skills(state) == 0 and state.kind ~= nil and state.skills.show_all ~= true then
				skills_status = '(no skills match this kind — press a to show all)'
			else
				skills_status = skills_view_note(state)
			end
		end
		if skills_status ~= nil then
			lines[#lines + 1] = '   skills: ' .. skills_status
			add_span(#lines, 'note')
		end
	end
	local footer = 'j/k move · Tab next step · S-Tab back · Space choose · Enter choose + next · d docs · G generate · q close'
	if current == 'mcps' then
		footer = footer .. ' · / search official registry · f fleet list'
	end
	if current == 'skills' then
		footer = footer .. ' · l load skills · a show all/relevant'
	end
	if current == 'favorites' then
		footer = footer .. ' · x delete favorite (re-save to undo)'
	elseif current == 'name' or current == 'lane' then
		footer = footer .. ' · s save favorite'
	end
	lines[#lines + 1] = footer
	add_span(#lines, 'footer')
	return lines, cursor_line, spans, cursor_col
end

---The wizard's steps, in order (cell only when it
---discriminates). Platform and Output lead; Writing walks its
---own downstream steps once its output (the writing kind) is
---chosen; before that, only Platform, Output, Name, Lane show.
---@param state PhorgePanelState
---@return string[] sections
function M.sections(state)
	local has_favorites = state.favorites ~= nil and #state.favorites > 0
	if writing.is_writing_kind(state.kind) then
		return wizard.steps({
			docs = state.docs_on,
			favorites = has_favorites,
			manuscript = state.kind == 'research manuscript',
			writing = true,
		})
	end
	if state.platform == 'writing' then
		local out = {}
		if has_favorites then
			out[#out + 1] = 'favorites'
		end
		out[#out + 1] = 'platform'
		out[#out + 1] = 'output'
		out[#out + 1] = 'name'
		out[#out + 1] = 'lane'
		return out
	end
	return wizard.steps({
		docs = state.docs_on,
		favorites = has_favorites,
		multi_cell = #candidate_cells(state) > 1,
		writing = false,
	})
end

---The generation selection for a state: exactly the table
---open()'s generate path hands to ctx.on_generate. Pure, so
---specs can compare what two differently-reached states would
---generate (the manifest built from it is the contract).
---@param state PhorgePanelState
---@return table selection
function M.selection(state)
	local selection = {
		cell = state.selected_cell,
		description = state.description,
		lane = state.lane,
		mcps = {},
		name = state.name,
		name_status = state.name_status,
		sha = state.sha,
		skills = {},
	}
	if writing.is_writing_kind(state.kind) and state.writing ~= nil then
		local w = state.writing
		local chosen_sections = {}
		for _, entry in ipairs(w.grant_sections or {}) do
			if entry.checked then
				chosen_sections[#chosen_sections + 1] = entry.key
			end
		end
		local options_copy = {}
		for key, value in pairs(w.options) do
			options_copy[key] = value
		end
		selection.writing = {
			article_type = w.article_type,
			format = w.format,
			format_extension = writing.format_extension(w.format),
			funder = w.funder,
			grant_sections = chosen_sections,
			journal_key = w.journal_key,
			journal_name = w.journal_key ~= nil and writing.journal_name(w.journal_key) or nil,
			kind = state.kind,
			options = options_copy,
		}
	end
	for _, item in ipairs(state.skills.items) do
		if item.checked then
			selection.skills[#selection.skills + 1] = item
		end
	end
	for _, item in ipairs(state.mcps.items) do
		if item.checked then
			selection.mcps[#selection.mcps + 1] = item
		end
	end
	for _, item in ipairs(state.mcps.official_items or {}) do
		if item.checked then
			selection.mcps[#selection.mcps + 1] = item
		end
	end
	selection.degradations = {
		mcps_source = state.mcps.degraded,
		name_check = state.name_status ~= nil and state.name_status.detail or nil,
		official_registry = state.mcps.official_degraded,
		skills_source = state.skills.degraded,
	}
	return selection
end

---Set one skill's checked flag by name, over the full listing
---(favorites application checks skills by name; a favorite's
---skill may be filtered out of the presented view, and checking
---it must not depend on what is currently presented).
---@param state PhorgePanelState
---@param name string
---@param checked boolean
---@return boolean found
function M.set_skill_checked(state, name, checked)
	if type(state.skills) ~= 'table' or type(state.skills.items) ~= 'table' then
		return false
	end
	for _, item in ipairs(state.skills.items) do
		if item.name == name then
			item.checked = checked
			return true
		end
	end
	return false
end

---Show the fleet MCP listing (the MCP section's home view).
---@param state PhorgePanelState
function M.show_fleet_mcps(state)
	state.mcps.view = 'fleet'
	state.cursor = 1
end

---Show official-registry search results in the MCP section.
---Checked state lives on the items themselves, so switching
---views never loses a selection made in the other view.
---@param state PhorgePanelState
---@param query string
---@param result PhorgeListing
function M.show_official_mcps(state, query, result)
	assert(type(result) == 'table' and type(result.items) == 'table', 'result must be a listing')
	state.mcps.official_items = result.items
	state.mcps.official_degraded = result.degraded
	state.mcps.query = query
	state.mcps.view = 'official'
	state.cursor = 1
end

---Toggle one item in a multi-select section (the writing
---options and a grant's sections included).
---@param state PhorgePanelState
---@param section string "skills" | "mcps" | "options" | "sections"
---@param index integer
function M.toggle(state, section, index)
	if section == 'options' then
		if state.writing ~= nil then
			local defs = writing.option_defs()
			if defs[index] ~= nil then
				local key = defs[index].key
				state.writing.options[key] = not state.writing.options[key]
			end
		end
		return
	end
	if section == 'sections' then
		if
			state.writing ~= nil
			and state.writing.grant_sections ~= nil
			and state.writing.grant_sections[index] ~= nil
		then
			local entry = state.writing.grant_sections[index]
			entry.checked = not entry.checked
		end
		return
	end
	if section == 'mcps' then
		local items = active_mcps(state)
		if items[index] ~= nil then
			items[index].checked = not items[index].checked
		end
		return
	end
	if section == 'skills' then
		-- The index addresses the presented rows, exactly what the
		-- user sees; the check lands on the item itself, so it
		-- survives view switches.
		local presented = presented_skills(state)
		if presented[index] ~= nil then
			presented[index].checked = not presented[index].checked
		end
		return
	end
	local listing = state[section]
	if type(listing) == 'table' and listing.items[index] ~= nil then
		listing.items[index].checked = not listing.items[index].checked
	end
end

---Flip the skills section between the relevant-only view and
---the show-all view, clamping the cursor to the rows the new
---view actually has.
---@param state PhorgePanelState
function M.toggle_skills_view(state)
	if type(state.skills) ~= 'table' then
		return
	end
	state.skills.show_all = not state.skills.show_all
	local rows = section_rows(state, 'skills')
	if state.cursor > #rows then
		state.cursor = math.max(1, #rows)
	end
end

-- ── 5. UI shell ───────────────────────────────────────────────────
---Open the panel. ctx supplies the live routes:
---{ assists = { check_name = fn, list_skills = fn, list_mcps = fn,
---search_official_mcps = fn, fetch_questions = fn },
---lane_roots = string[],
---on_generate = fun(selection: table) }.
---@param state PhorgePanelState
---@param ctx table
function M.open(state, ctx)
	assert(type(ctx) == 'table' and type(ctx.on_generate) == 'function', 'ctx.on_generate is required')
	local bufnr = vim.api.nvim_create_buf(false, true)
	vim.bo[bufnr].bufhidden = 'wipe'
	vim.bo[bufnr].filetype = 'forge'
	local function define_highlights()
		local links = {
			PhorgeCellIcon = 'Type',
			PhorgeChecked = 'String',
			PhorgeCursorRow = 'CursorLine',
			PhorgeDim = 'Comment',
			PhorgeDoc = 'Comment',
			PhorgeDocIcon = 'Directory',
			PhorgeFooter = 'Comment',
			PhorgeKindIcon = 'Constant',
			PhorgeNote = 'Comment',
			PhorgeSection = 'Directory',
			PhorgeSelected = 'String',
			PhorgeSummary = 'Directory',
			PhorgeTitle = 'Title',
			PhorgeWarn = 'WarningMsg',
		}
		for group, link in pairs(links) do
			vim.api.nvim_set_hl(0, group, { link = link })
		end
	end
	define_highlights()
	---The float's window config for one screen's lines: sized to
	---the content (wizard.fit_size against the editor minus a
	---margin) and centred on the editor, the border included in
	---the centring. Recomputed on every refresh, so the float
	---grows and shrinks with the step it shows.
	---@param lines string[]
	---@return table config
	local function fit_config(lines)
		local max_width = math.max(20, vim.o.columns - 4)
		local max_height = math.max(5, vim.o.lines - 4)
		local width, height = wizard.fit_size(lines, max_width, max_height)
		return {
			border = 'rounded',
			col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
			height = height,
			relative = 'editor',
			row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
			style = 'minimal',
			title = ' Phorge ',
			width = width,
		}
	end
	local initial_lines = M.render_lines(state)
	local winid = vim.api.nvim_open_win(bufnr, true, fit_config(initial_lines))
	vim.wo[winid].winblend = 5
	for _, notice in ipairs(M.load_favorites(state)) do
		vim.notify('Phorge: ' .. notice, vim.log.levels.WARN)
	end
	local generation = 1
	local ns = vim.api.nvim_create_namespace('phorge.panel')
	local function apply_spans(spans)
		vim.api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)
		local line_hl = {
			cursor = 'PhorgeCursorRow',
			footer = 'PhorgeFooter',
			section = 'PhorgeSection',
			summary = 'PhorgeSummary',
			title = 'PhorgeTitle',
		}
		local role_hl = { doc = 'PhorgeDoc', note = 'PhorgeNote', warn = 'PhorgeWarn' }
		local range_hl = { checked = 'PhorgeChecked', dim = 'PhorgeDim', selected = 'PhorgeSelected' }
		for _, span in ipairs(spans) do
			local row = span.line - 1
			local group = line_hl[span.role] or role_hl[span.role]
			if group ~= nil then
				vim.api.nvim_buf_set_extmark(bufnr, ns, row, 0, { line_hl_group = group })
			end
			for _, range in ipairs(span.ranges) do
				local hl = range_hl[range.role]
				if range.role == 'icon' then
					if range.color ~= nil then
						hl = 'PhorgeIcon_' .. range.color:gsub('[^%w]', '')
						vim.api.nvim_set_hl(0, hl, { fg = range.color })
					else
						hl = range.hl or 'PhorgeKindIcon'
					end
				end
				if hl ~= nil then
					vim.api.nvim_buf_set_extmark(bufnr, ns, row, range.col, { end_col = range.end_col, hl_group = hl })
				end
			end
		end
	end
	local function refresh()
		if not vim.api.nvim_buf_is_valid(bufnr) then
			return
		end
		local lines, cursor_line, spans, cursor_col = M.render_lines(state)
		vim.bo[bufnr].modifiable = true
		vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
		vim.bo[bufnr].modifiable = false
		apply_spans(spans)
		if vim.api.nvim_win_is_valid(winid) then
			if type(vim.api.nvim_win_set_config) == 'function' then
				vim.api.nvim_win_set_config(winid, fit_config(lines))
			end
			vim.api.nvim_win_set_cursor(winid, { cursor_line, cursor_col })
		end
	end
	local function close()
		generation = generation + 1
		if vim.api.nvim_win_is_valid(winid) then
			vim.api.nvim_win_close(winid, true)
		end
	end
	local function current_section()
		return M.sections(state)[state.section_idx]
	end
	local function ensure_questions()
		local cell = state.selected_cell
		if cell == nil or state.questions ~= nil then
			return
		end
		local gen = generation
		ctx.assists.fetch_questions(cell, function(questions)
			if gen ~= generation or questions == nil then
				return
			end
			state.questions = questions
			if state.description == nil and questions.project_description ~= nil then
				state.description = questions.project_description.default
			end
			refresh()
		end)
	end
	local function fetch_doc_text()
		local docs = state.docs
		if docs == nil or docs.status ~= 'ready' or state.selected_cell == nil then
			return
		end
		local relpath = docs.files[docs.active]
		if relpath == nil or type(ctx.assists.fetch_doc) ~= 'function' then
			return
		end
		local gen = generation
		docs.text = nil
		ctx.assists.fetch_doc(state.selected_cell, relpath, function(text)
			if gen ~= generation then
				return
			end
			state.docs.text = text
			refresh()
		end)
	end
	local function ensure_docs()
		if not state.docs_on or state.selected_cell == nil then
			return
		end
		if state.docs ~= nil and state.docs.cell == state.selected_cell and state.docs.status ~= 'idle' then
			return
		end
		if type(ctx.assists.fetch_docs) ~= 'function' then
			state.docs = { active = 1, cell = state.selected_cell, files = {}, status = 'error', text = nil }
			refresh()
			return
		end
		local gen = generation
		local cell = state.selected_cell
		state.docs = { active = 1, cell = cell, files = {}, status = 'loading', text = nil }
		ctx.assists.fetch_docs(cell, function(files)
			if gen ~= generation then
				return
			end
			if files == nil then
				state.docs.status = 'error'
			else
				state.docs.files = files
				state.docs.status = 'ready'
			end
			refresh()
			fetch_doc_text()
		end)
	end
	local function reset_docs()
		state.docs = { active = 1, cell = nil, files = {}, status = 'idle', text = nil }
		if state.docs_on then
			ensure_docs()
		end
	end
	local function run_name_check()
		local gen = generation
		ctx.assists.check_name(state.name, function(result)
			if gen ~= generation then
				return
			end
			state.name_status = result
			refresh()
		end)
	end
	local function name_flow()
		vim.ui.input({ prompt = 'Project name: ', default = state.name }, function(name)
			if name == nil or name == '' then
				return
			end
			state.name = name
			state.name_status = nil
			run_name_check()
			ensure_questions()
			local default = state.description or ''
			vim.ui.input({ prompt = 'Description: ', default = default }, function(description)
				if description ~= nil and description ~= '' then
					state.description = description
				end
				refresh()
			end)
			refresh()
		end)
	end
	local function generate()
		local ok, reason = M.can_generate(state)
		if not ok then
			vim.notify('Phorge: ' .. reason, vim.log.levels.WARN)
			return
		end
		local selection = M.selection(state)
		close()
		ctx.on_generate(selection)
	end
	local function apply_favorite()
		local fav = (state.favorites or {})[state.cursor]
		if fav == nil then
			return
		end
		M.show_fleet_mcps(state)
		local skipped = favorites.apply(fav, state)
		for index, section in ipairs(M.sections(state)) do
			if section == 'name' then
				state.section_idx = index
			end
		end
		state.cursor = 1
		ensure_questions()
		reset_docs()
		refresh()
		if #skipped > 0 then
			vim.notify(
				'Phorge: favorite "' .. fav.name .. '" applied; skipped: ' .. table.concat(skipped, ', '),
				vim.log.levels.WARN
			)
		else
			vim.notify('Phorge: favorite applied: ' .. fav.name, vim.log.levels.INFO)
		end
	end
	local function save_favorite()
		vim.ui.input({ prompt = 'Favorite name: ' }, function(name)
			if name == nil then
				return
			end
			local fav, err, replaced = favorites.add(state, name)
			if fav == nil then
				vim.notify('Phorge: ' .. tostring(err), vim.log.levels.WARN)
				return
			end
			M.load_favorites(state)
			refresh()
			if replaced then
				vim.notify('Phorge: favorite replaced: ' .. fav.name, vim.log.levels.INFO)
			else
				vim.notify('Phorge: favorite saved: ' .. fav.name, vim.log.levels.INFO)
			end
		end)
	end
	local function delete_favorite()
		local fav = (state.favorites or {})[state.cursor]
		if fav == nil then
			return
		end
		local removed, err = favorites.remove(fav.name)
		if not removed then
			vim.notify('Phorge: ' .. tostring(err or ('favorite not found: ' .. fav.name)), vim.log.levels.WARN)
			return
		end
		M.load_favorites(state)
		if state.cursor > #(state.favorites or {}) then
			state.cursor = math.max(1, #(state.favorites or {}))
		end
		refresh()
		vim.notify('Phorge: favorite deleted: ' .. fav.name .. ' (re-save to undo)', vim.log.levels.INFO)
	end
	local function search_official()
		vim.ui.input({ prompt = 'Official MCP registry search: ' }, function(query)
			if query == nil or query == '' then
				return
			end
			if type(ctx.assists.search_official_mcps) ~= 'function' then
				vim.notify('Phorge: official registry search is not wired in this context', vim.log.levels.WARN)
				return
			end
			local gen = generation
			ctx.assists.search_official_mcps(query, function(result)
				if gen ~= generation or not vim.api.nvim_buf_is_valid(bufnr) then
					return
				end
				M.show_official_mcps(state, query, result)
				refresh()
			end)
		end)
	end
	-- The skills listing loads ONLY from here: one explicit press
	-- of the load key in the skills section. Opening the panel
	-- never calls the skills assist, so opening can no longer
	-- summon the assist routes' message output (the bloch vet
	-- notification that raised a hit-enter prompt over the fresh
	-- panel in the Owner's session) while the user starts typing.
	-- The status guard makes repeat presses no-ops: exactly one
	-- assist call per panel.
	local function load_skills()
		if state.skills.status ~= 'not_loaded' then
			return
		end
		state.skills.status = 'loading'
		refresh()
		ctx.assists.list_skills(function(result)
			if vim.api.nvim_buf_is_valid(bufnr) then
				state.skills = {
					degraded = result.degraded,
					items = result.items,
					show_all = state.skills.show_all,
					status = 'ready',
				}
				local skipped = favorites.apply_pending(state)
				if #skipped > 0 then
					local message = 'Phorge: favorite skipped: ' .. table.concat(skipped, ', ')
					vim.notify(message, vim.log.levels.WARN)
				end
				refresh()
			end
		end)
	end
	local keys = {
		['<Esc>'] = close,
		['<S-Tab>'] = function()
			M.goto_section(state, -1)
			refresh()
		end,
		['<Space>'] = function()
			local section = current_section()
			if section == 'favorites' then
				return
			end
			if section == 'skills' or section == 'mcps' or section == 'options' or section == 'sections' then
				M.toggle(state, section, state.cursor)
			else
				M.choose(state, section, state.cursor)
				ensure_questions()
				reset_docs()
			end
			refresh()
		end,
		['<Tab>'] = function()
			M.goto_section(state, 1)
			refresh()
		end,
		['<Down>'] = function()
			M.move(state, 1)
			refresh()
		end,
		['<Up>'] = function()
			M.move(state, -1)
			refresh()
		end,
		['/'] = function()
			if current_section() == 'mcps' then
				search_official()
			end
		end,
		G = generate,
		a = function()
			if current_section() == 'skills' then
				M.toggle_skills_view(state)
				refresh()
			end
		end,
		d = function()
			state.docs_on = not state.docs_on
			if state.docs_on then
				ensure_docs()
			elseif state.section_idx > #M.sections(state) then
				state.section_idx = #M.sections(state)
				state.cursor = 1
			end
			refresh()
		end,
		f = function()
			if current_section() == 'mcps' then
				M.show_fleet_mcps(state)
				refresh()
			end
		end,
		j = function()
			M.move(state, 1)
			refresh()
		end,
		k = function()
			M.move(state, -1)
			refresh()
		end,
		l = function()
			if current_section() == 'skills' then
				load_skills()
			end
		end,
		q = close,
		s = function()
			local section = current_section()
			if section == 'name' or section == 'lane' then
				save_favorite()
			end
		end,
		x = function()
			if current_section() == 'favorites' then
				delete_favorite()
			end
		end,
	}
	keys['<CR>'] = function()
		local section = current_section()
		if section == 'favorites' then
			apply_favorite()
		elseif section == 'name' then
			name_flow()
		elseif section == 'docs' then
			M.choose(state, section, state.cursor)
			fetch_doc_text()
			refresh()
		elseif section == 'skills' or section == 'mcps' or section == 'options' or section == 'sections' then
			M.goto_section(state, 1)
			refresh()
		else
			M.choose(state, section, state.cursor)
			ensure_questions()
			reset_docs()
			M.goto_section(state, 1)
			refresh()
		end
	end
	for lhs, rhs in pairs(keys) do
		vim.keymap.set('n', lhs, rhs, { buffer = bufnr, nowait = true, silent = true })
	end
	ctx.assists.list_mcps(function(result)
		if vim.api.nvim_buf_is_valid(bufnr) then
			state.mcps.status = 'ready'
			state.mcps.items = result.items
			state.mcps.degraded = result.degraded
			local skipped = favorites.apply_pending(state)
			if #skipped > 0 then
				vim.notify('Phorge: favorite skipped: ' .. table.concat(skipped, ', '), vim.log.levels.WARN)
			end
			refresh()
		end
	end)
	if type(vim.api.nvim_create_autocmd) == 'function' then
		local resize_group = vim.api.nvim_create_augroup('phorge.panel.resize', { clear = true })
		vim.api.nvim_create_autocmd('VimResized', {
			callback = function()
				if vim.api.nvim_win_is_valid(winid) then
					refresh()
				end
			end,
			group = resize_group,
		})
	end
	refresh()
end

return M
