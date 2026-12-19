-- Native Markdown renderer functional test.
-- Run from the repo root: ~/.local/bin/nvim --headless -u NONE -l tests/markdown/markdown_render.lua
-- Exercises config.ui.render end to end: extmarks, conceals,
-- highlights, window options, debounce, the file-size guard and idempotent
-- setup. No plugins, no network.
local api = vim.api
vim.opt.runtimepath:prepend(vim.fn.getcwd())

local passed = 0
local failures = {}
local function check(value, message)
	if value then
		passed = passed + 1
	else
		failures[#failures + 1] = message
	end
end

local render = require('config.ui.render')
check(type(render.setup) == 'function', 'render exposes setup()')
check(type(render.enable) == 'function', 'render exposes enable()')
check(type(render.render) == 'function', 'render exposes render()')

-- Idempotent setup: one augroup, no duplicate autocmds.
render.setup()
local function autocmd_count()
	return #api.nvim_get_autocmds({ group = 'DiverMarkdownRender' })
end
local owned = autocmd_count()
check(owned > 0, 'setup installs DiverMarkdownRender autocmds')
render.setup()
check(autocmd_count() == owned, 'second setup() does not duplicate autocmds')

-- Sample document covering every replicated feature.
local sample = {
	'# Title (headings stay plain)',
	'',
	'```lua',
	"print('hi')",
	'```',
	'',
	'---',
	'',
	'- item one',
	'  - nested item',
	'    - deep item',
	'1. first',
	'2. second',
	'- [ ] todo unchecked',
	'- [x] todo checked',
	'- [-] custom todo',
	'> a quote',
	'>> nested quote',
	'> [!NOTE] callout note',
	'> [!WARNING] callout warn',
	'',
	'| Name | Age |',
	'| ---- | ---:|',
	'| Ada  | 36  |',
	'',
	'A [link](https://github.com/qompassai/diver) and `code` and ==mark==.',
	'Footnote[^1] and [[WikiPage]] and <!-- a comment --> and <a@b.com>.',
	'',
	'[^1]: the footnote',
	'10. tenth item',
	'1) paren item',
	'0. **Bold** lead item',
	'  3. indented ordered',
	'4. [ ] ordered todo',
}
local path = vim.fn.tempname() .. '.md'
vim.fn.writefile(sample, path)
api.nvim_cmd({ cmd = 'edit', args = { path }, magic = { file = false } }, {})
local buf = api.nvim_get_current_buf()
vim.bo[buf].filetype = 'markdown'
api.nvim_exec_autocmds('FileType', { buf = buf })

check(vim.b[buf].diver_markdown_render == true, 'FileType attaches the renderer')
check(vim.wo.conceallevel == 3, 'conceallevel is 3 in the markdown window')
check(vim.wo.concealcursor == 'nvic', 'anti-conceal lifts conceal on the cursor line')

local nsid = api.nvim_get_namespaces()['diver_markdown_render']
check(type(nsid) == 'number', 'namespace diver_markdown_render exists')

---@param row integer 0-based
local function marks_on(row)
	return api.nvim_buf_get_extmarks(buf, nsid, { row, 0 }, { row, -1 }, { details = true })
end

---@param row integer
---@param needle? string plain substring of a virt_text chunk
---@param hl? string expected highlight of that chunk
---@param pos? string 'overlay' or 'inline'
local function has_virt_text(row, needle, hl, pos)
	for _, m in ipairs(marks_on(row)) do
		local d = m[4]
		if d.virt_text ~= nil and (pos == nil or d.virt_text_pos == pos) then
			for _, chunk in ipairs(d.virt_text) do
				if (needle == nil or chunk[1]:find(needle, 1, true) ~= nil) and (hl == nil or chunk[2] == hl) then
					return true
				end
			end
		end
	end
	return false
end

---@param row integer
---@return integer? start_col, integer? end_col of the bullet conceal span
local function bullet_span(row)
	-- The bullet is an inline virt-text mark sitting at the end of the
	-- concealed marker span; the span is the conceal mark ending there.
	local end_col = nil
	for _, m in ipairs(marks_on(row)) do
		local d = m[4]
		if d.virt_text_pos == 'inline' and d.virt_text ~= nil then
			for _, chunk in ipairs(d.virt_text) do
				if chunk[2] == 'DiverMarkdownBullet' then
					end_col = m[3]
				end
			end
		end
	end
	if end_col == nil then
		return nil, nil
	end
	for _, m in ipairs(marks_on(row)) do
		local d = m[4]
		if d.conceal ~= nil and d.end_col == end_col then
			return m[3], d.end_col
		end
	end
	return nil, end_col
end

---@param row integer
---@param hl string
local function has_hl(row, hl)
	for _, m in ipairs(marks_on(row)) do
		local d = m[4]
		if d.hl_group == hl or d.line_hl_group == hl then
			return true
		end
	end
	return false
end

---@param row integer
local function has_conceal(row)
	for _, m in ipairs(marks_on(row)) do
		if m[4].conceal ~= nil then
			return true
		end
	end
	return false
end

---@param row integer
local function has_sign(row)
	for _, m in ipairs(marks_on(row)) do
		if m[4].sign_text ~= nil then
			return true
		end
	end
	return false
end

---@param row integer
---@param needle string plain substring of a virt_lines chunk
local function has_virt_lines(row, needle)
	for _, m in ipairs(marks_on(row)) do
		local d = m[4]
		if d.virt_lines ~= nil then
			for _, line in ipairs(d.virt_lines) do
				for _, chunk in ipairs(line) do
					if chunk[1]:find(needle, 1, true) ~= nil then
						return true
					end
				end
			end
		end
	end
	return false
end

-- Headings: disabled in the old config, untouched here.
check(#marks_on(0) == 0, 'heading line gets no decorations')

-- Fenced code block: label, code background, borders, signs.
check(has_virt_text(2, 'Lua', 'DiverMarkdownCodeInfo', 'inline'), 'fence open shows the language label')
check(has_hl(3, 'DiverMarkdownCode'), 'code line gets the full-row background')
check(has_conceal(2) and has_conceal(4), 'fence markers are concealed')
check(has_sign(2) and has_sign(3) and has_sign(4), 'code block lines get signs')
local top_border = false
for _, m in ipairs(marks_on(2)) do
	if m[4].virt_lines ~= nil then
		top_border = true
	end
end
check(top_border, 'fence open draws the top border')

-- Thematic break.
check(has_virt_text(6, '─', 'DiverMarkdownDash', 'inline'), 'dash line renders the ─ icon')

-- Bullets: nesting cycle ● ○ ◆, indent guide ▎ on the deep item.
check(has_virt_text(8, '●', 'DiverMarkdownBullet', 'inline'), 'level-1 bullet is ●')
check(has_virt_text(9, '○', 'DiverMarkdownBullet', 'inline'), 'level-2 bullet is ○')
check(has_virt_text(10, '◆', 'DiverMarkdownBullet', 'inline'), 'level-3 bullet is ◆')
check(has_virt_text(10, '▎', 'DiverMarkdownIndent', 'overlay'), 'deep indent shows the ▎ guide')

-- Ordered list numbering.
check(has_virt_text(11, '1.', 'DiverMarkdownBullet', 'inline'), 'ordered item shows 1.')
check(has_virt_text(12, '2.', 'DiverMarkdownBullet', 'inline'), 'ordered item shows 2.')

-- Ordered bullet span: the concealed span must cover the whole written
-- marker (digits + delimiter + whitespace). A narrower span lets the
-- full-width icon text paint over the item's first content characters.
local _, first_end = bullet_span(11)
check(first_end == 3, 'ordered bullet spans the full marker (1. )')
local _, second_end = bullet_span(12)
check(second_end == 3, 'ordered bullet spans the full marker (2. )')

-- Regression rows: multi-digit, ')' delimiter, bold-led, indented and
-- checkbox ordered items keep the full marker span.
check(has_virt_text(29, '10.', 'DiverMarkdownBullet', 'inline'), 'multi-digit item shows 10.')
local _, tenth_end = bullet_span(29)
check(tenth_end == 4, 'multi-digit bullet spans the full marker (10. )')
local _, paren_end = bullet_span(30)
check(paren_end == 3, 'paren bullet spans the full marker (1) )')
local _, bold_end = bullet_span(31)
check(bold_end == 3, 'bold-led bullet spans the full marker (0. )')
local ind_start, ind_end = bullet_span(32)
check(ind_start == 2 and ind_end == 5, 'indented bullet spans indent + marker (  3. )')
local _, box_end = bullet_span(33)
check(box_end == 3, 'ordered checkbox bullet spans the full marker (4. )')
check(has_virt_text(33, nil, 'DiverMarkdownUnchecked', 'inline'), 'ordered checkbox icon renders')

-- Checkboxes incl. the custom [-] todo.
check(has_virt_text(13, nil, 'DiverMarkdownUnchecked', 'inline'), 'unchecked box icon')
check(has_virt_text(14, nil, 'DiverMarkdownChecked', 'inline'), 'checked box icon')
check(has_virt_text(15, nil, 'DiverMarkdownTodo', 'inline'), 'custom [-] todo icon')

-- Blockquotes: ▋ per level, cycling quote highlights.
check(has_virt_text(16, '▋', 'DiverMarkdownQuote1', 'inline'), 'quote shows ▋')
check(has_virt_text(17, '▋', 'DiverMarkdownQuote2', 'inline'), 'nested quote cycles the highlight')

-- Callouts: raw marker concealed, rendered label shown.
check(has_virt_text(18, 'Note', 'DiverMarkdownInfo', 'inline'), '[!NOTE] renders its label')
check(has_virt_text(19, 'Warning', 'DiverMarkdownWarn', 'inline'), '[!WARNING] renders its label')
check(has_conceal(18), 'callout raw marker is concealed')

-- Pipe table: header highlight, ━ delimiter, box borders.
check(has_hl(21, 'DiverMarkdownTableHead'), 'table header is highlighted')
check(has_hl(23, 'DiverMarkdownTableRow'), 'table body row is highlighted')
check(has_virt_text(22, '━', 'DiverMarkdownTableBorder', 'inline'), 'delimiter row shows ━')
check(has_virt_lines(21, '┌'), 'table draws the top border')
check(has_virt_lines(23, '└'), 'table draws the bottom border')
check(has_conceal(21), 'table pipes are concealed')

-- Links: brackets concealed, text highlighted, domain icon inline.
check(has_conceal(25), 'link brackets are concealed')
check(has_hl(25, 'DiverMarkdownLink'), 'link text is highlighted')
check(has_virt_text(25, nil, 'DiverMarkdownLink', 'inline'), 'link gets an inline icon')

-- Inline code, ==highlight==, footnote, wiki link, HTML comment, email.
check(has_hl(25, 'DiverMarkdownCodeInline'), 'inline `code` is highlighted')
check(has_conceal(25), 'inline code backticks are concealed')
check(has_hl(25, 'DiverMarkdownInlineHighlight'), '==mark== is highlighted')
check(has_virt_text(26, '¹', 'DiverMarkdownLink', 'inline'), 'footnote renders superscript')
check(has_virt_text(26, nil, 'DiverMarkdownWikiLink', 'inline'), 'wiki link gets its icon')
check(has_hl(26, 'DiverMarkdownHtmlComment'), 'HTML comment is highlighted')
check(has_hl(26, 'DiverMarkdownLink'), 'email autolink is highlighted')

-- Screen-level rendering: what the user actually sees. The conceal +
-- overlay defect this guards only manifests on NON-cursor lines, so the
-- cursor stays on line 1 while later lines are read off the screen grid.
api.nvim_win_set_cursor(0, { 1, 0 })
vim.cmd('redraw')
---@param text string the full visible line, blanks trimmed
---@return boolean whether some screen row shows exactly this text
local function screen_shows(text)
	for r = 1, 40 do
		local cells = {}
		for c = 1, 100 do
			cells[#cells + 1] = vim.fn.screenstring(r, c)
		end
		-- Leading blanks are the signcolumn gutter, not buffer text.
		local visible = (table.concat(cells):gsub('%s+$', ''):gsub('^%s+', ''))
		if visible == text then
			return true
		end
	end
	return false
end
check(screen_shows('1. first'), 'screen: ordered item renders whole off the cursor line')
check(screen_shows('2. second'), 'screen: second ordered item renders whole off the cursor line')
check(screen_shows('● item one'), 'screen: bullet item renders whole off the cursor line')
check(screen_shows('▋ a quote'), 'screen: blockquote renders whole off the cursor line')

-- Treesitter-started screen section: the fence defect the sections above
-- cannot see. Neovim's bundled markdown highlights query hides fence
-- delimiter lines wholesale (conceal_lines), but only once treesitter
-- highlighting is running, and no section above starts it.
-- config.core.tree strips those two directives at startup; this section
-- applies that patch, starts treesitter on the investigation's fixture,
-- and asserts the delimiter lines keep their own screen rows.
local tree = require('config.core.tree')
check(type(tree.patch_markdown_highlights) == 'function', 'tree exposes patch_markdown_highlights()')
tree.patch_markdown_highlights()

local fence_sample = {
	'# Title',
	'',
	'Text before the block.',
	'',
	'```lua',
	'local x = 1',
	'local y = 2',
	'```',
	'',
	'Text after the block.',
}
local fence_path = vim.fn.tempname() .. '.md'
vim.fn.writefile(fence_sample, fence_path)
api.nvim_cmd({ cmd = 'edit', args = { fence_path }, magic = { file = false } }, {})
local fbuf = api.nvim_get_current_buf()
vim.bo[fbuf].filetype = 'markdown'
api.nvim_exec_autocmds('FileType', { buf = fbuf })
check(vim.b[fbuf].diver_markdown_render == true, 'fence fixture attaches the renderer')
vim.treesitter.start(fbuf, 'markdown')
vim.cmd('redraw')

-- Readiness: the highlighter must be active on the fixture, and its
-- decoration pass must have had its chance to run, before the absence
-- of conceal_lines marks can be asserted. In the defect state that pass
-- leaves exactly the two conceal_lines marks; in the cured state it
-- leaves none, so the pump below simply expires.
local ts_ns = api.nvim_get_namespaces()['nvim.treesitter.highlighter']
check(type(ts_ns) == 'number', 'treesitter highlighter namespace exists')
check(
	vim.wait(2000, function()
		local hl = vim.treesitter.highlighter
		return hl ~= nil and hl.active ~= nil and hl.active[fbuf] ~= nil
	end, 20),
	'treesitter highlighter is active on the fixture buffer'
)
vim.wait(1000, function()
	return #api.nvim_buf_get_extmarks(fbuf, ts_ns, 0, -1, {}) > 0
end, 20)
vim.cmd('redraw')

---@param row integer 0-based
---@return boolean whether the highlighter hides the whole line
local function has_conceal_lines(row)
	for _, m in ipairs(api.nvim_buf_get_extmarks(fbuf, ts_ns, { row, 0 }, { row, -1 }, { details = true })) do
		if m[4].conceal_lines ~= nil then
			return true
		end
	end
	return false
end
check(not has_conceal_lines(4), 'opening fence line is not hidden by conceal_lines')
check(not has_conceal_lines(7), 'closing fence line is not hidden by conceal_lines')

---@param lnum integer 1-based buffer line
---@return integer screen row of the line's first cell
local function screen_row(lnum)
	return vim.fn.screenpos(0, lnum, 1).row
end
check(screen_row(5) < screen_row(6), 'opening fence occupies its own screen row')
check(screen_row(8) < screen_row(9), 'closing fence occupies its own screen row')

---@param needle string plain substring
---@return boolean whether some screen row contains it
local function screen_contains(needle)
	for r = 1, 40 do
		local cells = {}
		for c = 1, 100 do
			cells[#cells + 1] = vim.fn.screenstring(r, c)
		end
		if (table.concat(cells)):find(needle, 1, true) ~= nil then
			return true
		end
	end
	return false
end
check(screen_contains('Lua'), 'screen shows the fence language label with treesitter running')

api.nvim_buf_delete(fbuf, { force = true })
vim.fn.delete(fence_path)
api.nvim_set_current_buf(buf)

-- Debounce: TextChanged schedules, it does not render synchronously.
api.nvim_buf_clear_namespace(buf, nsid, 0, -1)
api.nvim_exec_autocmds('TextChanged', { buf = buf })
check(#marks_on(8) == 0, 'scheduled render is debounced, not immediate')
check(
	vim.wait(2000, function()
		return #marks_on(8) > 0
	end, 20),
	'debounced render fires and decorates'
)

-- File-size guard: a tiny limit skips rendering entirely.
render.setup({ max_file_size_mb = 0.000001 })
api.nvim_buf_clear_namespace(buf, nsid, 0, -1)
render.render(buf)
check(#marks_on(8) == 0, 'oversize buffer is not rendered')
render.setup({})
render.render(buf)
check(#marks_on(8) > 0, 'normal buffer renders again after the guard test')

-- enable() accepts the autocmd event table; disable() cleans up.
render.disable()
check(vim.b[buf].diver_markdown_render ~= true, 'disable() detaches')
check(#api.nvim_buf_get_extmarks(buf, nsid, 0, -1, {}) == 0, 'disable() clears extmarks')
check(render.enable({ buf = buf }) == true, 'enable() accepts the event table')
check(vim.b[buf].diver_markdown_render == true, 'enable() re-attaches')

api.nvim_buf_delete(buf, { force = true })
vim.fn.delete(path)

if #failures > 0 then
	print(('FAIL: %d passed, %d failed'):format(passed, #failures))
	for _, message in ipairs(failures) do
		print('  - ' .. message)
	end
	vim.cmd('cquit 1')
else
	print(('PASS: %d checks'):format(passed))
end
