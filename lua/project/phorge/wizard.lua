-- /qompassai/Diver/lua/project/phorge/wizard.lua
-- Qompass AI Diver Phorge Wizard Flow
---@module 'project.phorge.wizard'
-- The stepped flow over the panel state: one screen per step —
-- Platform, Output, then Language (or File type for Writing),
-- Framework, and the panel's downstream steps (cell when it
-- discriminates, skills, MCP servers, name, lane, docs when
-- toggled). This module is pure: it computes the step list, the
-- breadcrumb line, and the detail card for the highlighted
-- entry. Navigation lives in the panel (Tab / Shift-Tab move
-- between steps, Enter chooses and advances); selections are
-- panel state, so moving back never loses them.
--
-- Images: the Owner's terminal is foot, which speaks Sixel;
-- Neovim cannot inline Sixel (its terminal layer swallows the
-- sequences — the config's own config/ui/image.lua documents
-- this), and vim.ui.img speaks the Kitty protocol foot does not
-- accept. The designed in-panel image is therefore the logo
-- card's pre-rendered terminal-cell art (assets/<mark>.art.txt,
-- rendered from the card PNG with chafa --format symbols),
-- shown in the detail card; the PNG itself
-- (assets/<mark>.png) is viewable full-size through the
-- config's established sixel route (:ImagePreviewSixel). When
-- no art file is readable, the card falls back to the entry's
-- mark and colour — the fallback is the designed behaviour on
-- any machine without the assets, never an error.
-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local ART_LINES_MAX = 12
local CARD_WIDTH = 68
local FIT_WIDTH_MIN = 32
local STEP_LABELS = {
	article_type = 'Article type',
	cell = 'Cell',
	docs = 'Docs',
	favorites = 'Favorites',
	format = 'File type',
	framework = 'Framework',
	funder = 'Funder',
	journal = 'Journal',
	lane = 'Lane',
	language = 'Language',
	mcps = 'MCP servers',
	name = 'Name',
	options = 'Options',
	output = 'Output',
	platform = 'Platform',
	sections = 'Sections',
	skills = 'Skills',
}

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Terminal-cell width of one Unicode codepoint: zero for
---combining marks, variation selectors, zero-width characters,
---and control characters; two for the wide East-Asian and emoji
---ranges; one otherwise.
---@param cp integer
---@return integer width
local function codepoint_width(cp)
	if cp < 0x20 or (cp >= 0x7f and cp < 0xa0) then
		return 0
	end
	if
		(cp >= 0x0300 and cp <= 0x036f)
		or (cp >= 0x1ab0 and cp <= 0x1aff)
		or (cp >= 0x1dc0 and cp <= 0x1dff)
		or (cp >= 0x20d0 and cp <= 0x20ff)
		or (cp >= 0xfe00 and cp <= 0xfe0f)
		or (cp >= 0xfe20 and cp <= 0xfe2f)
		or (cp >= 0x200b and cp <= 0x200f)
		or cp == 0xfeff
	then
		return 0
	end
	if
		(cp >= 0x1100 and cp <= 0x115f)
		or (cp >= 0x2e80 and cp <= 0x303e)
		or (cp >= 0x3041 and cp <= 0x33ff)
		or (cp >= 0x3400 and cp <= 0x4dbf)
		or (cp >= 0x4e00 and cp <= 0x9fff)
		or (cp >= 0xa000 and cp <= 0xa4cf)
		or (cp >= 0xac00 and cp <= 0xd7a3)
		or (cp >= 0xf900 and cp <= 0xfaff)
		or (cp >= 0xfe10 and cp <= 0xfe19)
		or (cp >= 0xfe30 and cp <= 0xfe6f)
		or (cp >= 0xff00 and cp <= 0xff60)
		or (cp >= 0xffe0 and cp <= 0xffe6)
		or (cp >= 0x1f300 and cp <= 0x1f9ff)
		or (cp >= 0x20000 and cp <= 0x2fffd)
		or (cp >= 0x30000 and cp <= 0x3fffd)
	then
		return 2
	end
	return 1
end

---Wrap one description to the card width (word-boundary,
---bounded lines).
---@param text string
---@param width integer
---@return string[] lines
local function wrap(text, width)
	local lines = {}
	local current = ''
	for word in text:gmatch('%S+') do
		if current == '' then
			current = word
		elseif #current + 1 + #word <= width then
			current = current .. ' ' .. word
		else
			lines[#lines + 1] = current
			current = word
		end
	end
	if current ~= '' then
		lines[#lines + 1] = current
	end
	return lines
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---The breadcrumb line: every step in order, the current step
---bracketed, chosen values appended where the caller supplies
---them (labels maps step id -> chosen label).
---@param steps string[]
---@param current integer Index of the current step.
---@param labels table<string, string>
---@return string line
function M.breadcrumb(steps, current, labels)
	local parts = {}
	for index, step in ipairs(steps) do
		local label = STEP_LABELS[step] or step
		local chosen = labels[step]
		if chosen ~= nil and chosen ~= '' then
			label = label .. ': ' .. chosen
		end
		if index == current then
			label = '[' .. label .. ']'
		end
		parts[#parts + 1] = label
	end
	return table.concat(parts, ' › ')
end

---The detail card lines for one metadata entry: the entry art
---(or the mark fallback), the description, and — for framework
---entries — the docs link and examples. `art` is the entry's
---pre-rendered cell-art lines or nil. The art block is CENTRED
---in the card's text column: one left pad, computed from the
---block's widest line, is applied to every art line, so the
---picture keeps its own internal alignment while sitting in
---the middle of the card (Owner ruling 2026-12-15: the image
---is centred, and platform/output art depicts its subject).
---@param entry table|nil { mark, description, docs?, examples?, available? }
---@param art string[]|nil
---@return string[] lines
function M.detail_lines(entry, art)
	if entry == nil then
		return {}
	end
	local lines = {}
	if art ~= nil and #art > 0 then
		local block_width = 0
		for _, line in ipairs(art) do
			local line_width = M.display_width(line)
			if line_width > block_width then
				block_width = line_width
			end
		end
		local pad = '   '
		if block_width < CARD_WIDTH then
			pad = pad .. string.rep(' ', math.floor((CARD_WIDTH - block_width) / 2))
		end
		for _, line in ipairs(art) do
			lines[#lines + 1] = pad .. line
		end
	else
		lines[#lines + 1] = '   [ ' .. (entry.mark or '?') .. ' ]'
	end
	for _, line in ipairs(wrap(entry.description or '', CARD_WIDTH)) do
		lines[#lines + 1] = '   ' .. line
	end
	if entry.available == false then
		lines[#lines + 1] = '   (unavailable — no template backs this choice yet)'
	end
	if entry.docs ~= nil then
		lines[#lines + 1] = '   Docs: ' .. entry.docs
	end
	if entry.examples ~= nil then
		for _, line in ipairs(wrap('Built with it: ' .. entry.examples, CARD_WIDTH)) do
			lines[#lines + 1] = '   ' .. line
		end
	end
	return lines
end

---The terminal-cell width of a rendered line, decoded as UTF-8
---(continuation bytes are not validated — a damaged line still
---sizes sanely, one cell per stray byte). The panel sizes its
---float from this, so the number must track what the terminal
---actually draws: wide codepoints count two, combining marks
---and zero-width characters count zero.
---@param text string
---@return integer width
function M.display_width(text)
	local width = 0
	local index = 1
	local length = #text
	while index <= length do
		local byte = text:byte(index)
		local cp, size = byte, 1
		if byte >= 0xc2 and byte <= 0xdf and index + 1 <= length then
			cp = (byte - 0xc0) * 0x40 + (text:byte(index + 1) - 0x80)
			size = 2
		elseif byte >= 0xe0 and byte <= 0xef and index + 2 <= length then
			cp = (byte - 0xe0) * 0x1000 + (text:byte(index + 1) - 0x80) * 0x40 + (text:byte(index + 2) - 0x80)
			size = 3
		elseif byte >= 0xf0 and byte <= 0xf4 and index + 3 <= length then
			cp = (byte - 0xf0) * 0x40000
				+ (text:byte(index + 1) - 0x80) * 0x1000
				+ (text:byte(index + 2) - 0x80) * 0x40
				+ (text:byte(index + 3) - 0x80)
			size = 4
		end
		width = width + codepoint_width(cp)
		index = index + size
	end
	return width
end

---The float size for one screen's rendered lines: as wide as
---the widest line plus breathing room (never below the floor,
---never above the caller's bound) and exactly as tall as the
---content (clamped to the caller's bound — past it the window
---scrolls to the cursor, as it always has).
---@param lines string[]
---@param max_width integer
---@param max_height integer
---@return integer width, integer height
function M.fit_size(lines, max_width, max_height)
	local width = 0
	for _, line in ipairs(lines) do
		local line_width = M.display_width(line)
		if line_width > width then
			width = line_width
		end
	end
	width = width + 2
	if width < FIT_WIDTH_MIN then
		width = FIT_WIDTH_MIN
	end
	if width > max_width then
		width = max_width
	end
	local height = #lines
	if height < 1 then
		height = 1
	end
	if height > max_height then
		height = max_height
	end
	return width, height
end

---Read one logo card's pre-rendered cell art from the module's
---assets directory (bounded). Returns nil when the file is not
---readable — the designed fallback, not an error.
---@param mark string Logo-card initials (e.g. "Gp").
---@return string[]|nil lines
function M.load_art(mark)
	if type(mark) ~= 'string' or mark == '' or vim == nil or vim.fn == nil or type(vim.fn.filereadable) ~= 'function' then
		return nil
	end
	local source = debug.getinfo(1, 'S').source:gsub('^@', '')
	local dir = source:match('^(.*)/[^/]*$')
	if dir == nil then
		return nil
	end
	local path = dir .. '/assets/' .. mark:lower() .. '.art.txt'
	if vim.fn.filereadable(path) ~= 1 then
		return nil
	end
	local ok, lines = pcall(vim.fn.readfile, path, '', ART_LINES_MAX)
	if not ok or type(lines) ~= 'table' or #lines == 0 then
		return nil
	end
	return lines
end

---The step list for a flow position. Writing walks its own
---downstream steps after Output; programming walks language,
---framework, and cell (only when it discriminates).
---@param opts table { favorites = boolean, writing = boolean, manuscript = boolean, multi_cell = boolean, docs = boolean }
---@return string[] steps
function M.steps(opts)
	local out = {}
	if opts.favorites then
		out[#out + 1] = 'favorites'
	end
	out[#out + 1] = 'platform'
	out[#out + 1] = 'output'
	if opts.writing then
		if opts.manuscript then
			out[#out + 1] = 'journal'
			out[#out + 1] = 'article_type'
		else
			out[#out + 1] = 'funder'
			out[#out + 1] = 'sections'
		end
		out[#out + 1] = 'format'
		out[#out + 1] = 'options'
	else
		out[#out + 1] = 'language'
		out[#out + 1] = 'framework'
		if opts.multi_cell then
			out[#out + 1] = 'cell'
		end
		out[#out + 1] = 'skills'
		out[#out + 1] = 'mcps'
	end
	out[#out + 1] = 'name'
	out[#out + 1] = 'lane'
	if opts.docs then
		out[#out + 1] = 'docs'
	end
	return out
end

---Step labels, for the panel's section titles.
---@return table<string, string>
function M.step_labels()
	return STEP_LABELS
end

return M
