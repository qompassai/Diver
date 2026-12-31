-- /qompassai/Diver/lua/launcher/menu.lua
-- Qompass AI Diver Launcher Menu
---@module 'launcher.menu'
-- The one genuinely new piece of the launcher (Leg F finding F-1):
-- an editable, live-filtering float menu. Line 1 is the query line;
-- lines 2..N are the filtered results, rewritten in place on every
-- keystroke through utils.completion.matcher (reused, never
-- reimplemented). The cursor IS the selection: results are real
-- buffer lines, so j/k/gg/G are the buffer's own motions. The menu
-- owns no registry or launch knowledge -- it reports acts to the
-- sink passed at open time (the fzf_pick items/sink shape).
-- SPDX-License-Identifier: Apache-2.0
local api = vim.api
local matcher = require('utils.completion.matcher')

local M = {}
M.pure = {}

local QUERY_BYTES_MAX = 128
local PROMPT = '> '
local NO_MATCH_LINE = '  (no matches)'
local EMPTY_LINE = '  No apps yet.'

M.bounds = { QUERY_BYTES_MAX = QUERY_BYTES_MAX }

---@class LauncherMenuSink
---@field launch fun(entry: table): boolean true when the float opened
---@field edit_config fun(entry: table)
---@field edit_registry fun()
---@field reload fun()
---@field close fun()

---Adapt registry entries to the matcher's entry shape, once per
---load: { text = name, lower = name:lower(), entry = row }.
---@param entries table[] registry entries in file order
---@return table[] adapted
function M.pure.adapt(entries)
	local adapted = {}
	for index, entry in ipairs(entries) do
		adapted[index] = { text = entry.name, lower = entry.name:lower(), entry = entry }
	end
	return adapted
end

---Filter adapted entries by query. When the new query extends the
---previous one, matcher.refilter over the previous results is exact
---(subsequence matching is monotone under query extension); a shrunk
---or diverged query re-filters the full set. Ties keep file order --
---the matcher guarantees it and the menu never re-sorts.
---@param adapted table[] full adapted set
---@param previous table[]|nil previous result set
---@param previous_query string
---@param query string
---@return table[] results, string? err
function M.pure.filter(adapted, previous, previous_query, query)
	if #query > QUERY_BYTES_MAX then
		return {}, ('query exceeds QUERY_BYTES_MAX (%d)'):format(QUERY_BYTES_MAX)
	end
	local extends = previous ~= nil and #query > #previous_query
		and query:sub(1, #previous_query) == previous_query
	if extends then
		return matcher.refilter(previous, query)
	end
	return matcher.filter(adapted, query)
end

---The result-region lines for a result set.
---@param results table[] adapted entries (may be empty)
---@param total_count integer registry size (0 = empty registry)
---@return string[] lines
function M.pure.result_lines(results, total_count)
	if #results == 0 then
		if total_count == 0 then
			return { EMPTY_LINE }
		end
		return { NO_MATCH_LINE }
	end
	local lines = {}
	for index, item in ipairs(results) do
		lines[index] = '  ' .. item.text
	end
	return lines
end

---The footer line naming the keys, shown under the results.
---@param registry_path string
---@return string
function M.pure.footer_line(registry_path)
	return '  Enter launch | e edit config | E registry | r reload | q close   ' .. registry_path
end

---@type table? the one open menu session
local session = nil

---@return boolean
function M.is_open()
	return session ~= nil and api.nvim_win_is_valid(session.win)
end

---Close the menu window and wipe its buffer. Idempotent.
function M.close()
	if session == nil then
		return
	end
	local closing = session
	session = nil
	if api.nvim_win_is_valid(closing.win) then
		api.nvim_win_close(closing.win, true)
	end
	if api.nvim_buf_is_valid(closing.buf) then
		api.nvim_buf_delete(closing.buf, { force = true })
	end
end

---Re-render the result region (lines 2..end) from the query line.
---@param state table menu session
local function render_results(state)
	local query_line = api.nvim_buf_get_lines(state.buf, 0, 1, false)[1] or PROMPT
	local query = query_line:sub(#PROMPT + 1)
	local results, err = M.pure.filter(state.adapted, state.results, state.query, query)
	if err ~= nil then
		results = state.results
	end
	state.results = results
	state.query = query
	local lines = M.pure.result_lines(results, #state.adapted)
	if state.status ~= nil then
		lines[#lines + 1] = '  ! ' .. state.status
	end
	lines[#lines + 1] = M.pure.footer_line(state.registry_path)
	api.nvim_buf_set_lines(state.buf, 1, -1, false, lines)
end

---The entry under the cursor, or nil for placeholder lines.
---@param state table menu session
---@return table? entry
local function selected_entry(state)
	local row = api.nvim_win_get_cursor(state.win)[1]
	local index = row - 1
	if index < 1 or index > #state.results then
		return nil
	end
	return state.results[index].entry
end

---Open the menu float over the origin window.
---@param opts table { entries, registry_path, status, sink }
---@return boolean|nil ok, string? err
function M.open(opts)
	assert(type(opts) == 'table' and type(opts.sink) == 'table', 'menu.open requires opts with a sink')
	M.close()
	local buf = api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = 'wipe'
	vim.bo[buf].filetype = 'launcher'
	local width = math.max(40, math.floor(vim.o.columns * 0.6))
	local height = math.min(#opts.entries + 4, math.max(6, math.floor(vim.o.lines * 0.5)))
	local win = api.nvim_open_win(buf, true, {
		relative = 'editor',
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2),
		col = math.floor((vim.o.columns - width) / 2),
		border = 'rounded',
		style = 'minimal',
		title = ' Apps ',
		title_pos = 'center',
	})
	local state = {
		buf = buf,
		win = win,
		adapted = M.pure.adapt(opts.entries),
		results = {},
		query = '',
		status = opts.status,
		registry_path = opts.registry_path,
		sink = opts.sink,
	}
	session = state
	api.nvim_buf_set_lines(buf, 0, -1, false, { PROMPT })
	render_results(state)
	api.nvim_win_set_cursor(win, { 1, #PROMPT })

	local function map(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc, nowait = true })
	end
	map('n', '<CR>', function()
		local entry = selected_entry(state)
		if entry ~= nil and state.sink.launch(entry) then
			-- The sink closed the menu on a successful launch.
			return
		end
	end, 'Launch selected app')
	map('i', '<CR>', function()
		local entry = state.results[1] and state.results[1].entry or nil
		if entry ~= nil then
			state.sink.launch(entry)
		end
	end, 'Launch first match')
	map('n', 'e', function()
		local entry = selected_entry(state)
		if entry ~= nil then
			state.sink.edit_config(entry)
		end
	end, 'Edit selected app config')
	map('n', 'E', function()
		state.sink.edit_registry()
	end, 'Edit the launcher registry')
	map('n', 'r', function()
		state.sink.reload()
	end, 'Reload the launcher registry')
	map('n', 'q', function()
		state.sink.close()
	end, 'Close the launcher menu')
	map('n', '<Esc>', function()
		state.sink.close()
	end, 'Close the launcher menu')

	local group = api.nvim_create_augroup('LauncherMenu', { clear = true })
	api.nvim_create_autocmd('TextChangedI', {
		group = group,
		buffer = buf,
		callback = function()
			if session == state then
				render_results(state)
			end
		end,
	})
	api.nvim_create_autocmd('CursorMovedI', {
		group = group,
		buffer = buf,
		callback = function()
			-- The query line is the only insert-mode line.
			if session == state and api.nvim_win_get_cursor(win)[1] ~= 1 then
				api.nvim_win_set_cursor(win, { 1, #PROMPT })
			end
		end,
	})
	vim.cmd.startinsert({ bang = true })
	return true
end

---Replace the menu contents after a reload (r key / BufWritePost).
---@param entries table[] registry entries in file order
---@param status string? status line to show
function M.refresh(entries, status)
	if session == nil then
		return
	end
	session.adapted = M.pure.adapt(entries)
	session.results = {}
	session.query = ''
	session.status = status
	render_results(session)
end

return M
