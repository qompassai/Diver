-- tests/busted/unit/launcher_lifecycle_spec.lua
-- Busted unit specs for the launcher float lifecycle (Leg F §5.4.5)
-- plus the genmap re-home coverage the F-2 ruling requires in this
-- batch's spec gate. Window-level behaviour is driven against a
-- fake vim.api + a fake config.ui.float installed through
-- package.loaded; assertions the stub cannot carry (real window
-- layout, real terminal) are session-route-only and are named in
-- the p-stack bundle, not faked here.
-- Run from repo root: scripts/run-specs.sh (lua5.1 busted route).

local cjson = require('cjson')

-- ---- fake editor state -------------------------------------------------
local state = {}
local function reset_state()
	state = {
		buffers = {}, windows = {}, lines = {}, cursors = {},
		next_buf = 100, next_win = 200,
		current_win = 1, current_buf = 1,
		keymaps = {}, autocmds = {}, commands = {},
		notifications = {}, stopinsert_count = 0, startinsert_count = 0,
		deleted_buffers = {}, closed_windows = {},
		float = { open_result = true, open_err = nil, close_calls = 0, term_buf = 900 },
	}
	state.windows[1] = true
	state.buffers[1] = true
end
reset_state()

_G.vim.json = {
	decode = function(text) return cjson.decode(text) end,
	encode = function(t) return cjson.encode(t) end,
}
_G.vim.log = { levels = { INFO = 2, WARN = 3, ERROR = 4 } }
_G.vim.notify = function(message, level)
	state.notifications[#state.notifications + 1] = { message = message, level = level }
end
_G.vim.schedule = function(f) f() end
_G.vim.cmd = {
	startinsert = function() state.startinsert_count = state.startinsert_count + 1 end,
	stopinsert = function() state.stopinsert_count = state.stopinsert_count + 1 end,
}
_G.vim.o = { columns = 120, lines = 40, shell = 'sh' }
_G.vim.bo = setmetatable({}, { __index = function(_, buf)
	local per = rawget(_G.vim.bo, 'cache') or {}
	_G.vim.bo.cache = per
	per[buf] = per[buf] or {}
	return per[buf]
end })
_G.vim.keymap = {
	set = function(mode, lhs, rhs, opts)
		state.keymaps[#state.keymaps + 1] = { mode = mode, lhs = lhs, rhs = rhs, opts = opts }
	end,
	del = function(_, _) end,
}
_G.vim.fs = {
	joinpath = function(...) return table.concat({ ... }, '/') end,
	dirname = function(path) return path:match('^(.*)/[^/]*$') or '/' end,
	root = function(_, _) return nil end,
}
_G.vim.fn.getcwd = function() return '/work' end
_G.vim.fn.expand = function(path) return (path:gsub('^~', '/home/test')) end
_G.vim.fn.isdirectory = function(_) return 0 end
_G.vim.fn.mkdir = function(_) return 1 end
_G.vim.fn.filereadable = function(_) return 0 end
_G.vim.fn.stdpath = function(_) return '/cfg' end

local api = {}
api.nvim_create_buf = function(_, _)
	state.next_buf = state.next_buf + 1
	state.buffers[state.next_buf] = true
	return state.next_buf
end
api.nvim_buf_is_valid = function(buf) return state.buffers[buf] == true end
api.nvim_win_is_valid = function(win) return state.windows[win] == true end
api.nvim_open_win = function(buf, _, _)
	state.next_win = state.next_win + 1
	state.windows[state.next_win] = true
	state.current_win = state.next_win
	state.current_buf = buf
	return state.next_win
end
api.nvim_win_close = function(win, _)
	state.windows[win] = nil
	state.closed_windows[#state.closed_windows + 1] = win
end
api.nvim_buf_delete = function(buf, _)
	state.buffers[buf] = nil
	state.deleted_buffers[#state.deleted_buffers + 1] = buf
end
api.nvim_buf_set_lines = function(buf, first, last, _, lines)
	local stored = state.lines[buf] or {}
	if first == 0 and last == -1 then
		stored = {}
	end
	for i, line in ipairs(lines) do
		stored[first + i] = line
	end
	state.lines[buf] = stored
end
api.nvim_buf_get_lines = function(buf, first, _, _)
	local stored = state.lines[buf] or {}
	return { stored[first + 1] or '' }
end
api.nvim_win_set_cursor = function(win, pos) state.cursors[win] = pos end
api.nvim_win_get_cursor = function(win) return state.cursors[win] or { 1, 0 } end
api.nvim_get_current_win = function() return state.current_win end
api.nvim_get_current_buf = function() return state.current_buf end
api.nvim_set_current_win = function(win) state.current_win = win end
api.nvim_buf_get_name = function(_) return '' end
api.nvim_create_augroup = function(_, _) return 42 end
api.nvim_create_autocmd = function(event, opts)
	state.autocmds[#state.autocmds + 1] = { event = event, opts = opts }
	return #state.autocmds
end
api.nvim_create_user_command = function(name, _, _) state.commands[name] = true end
api.nvim_del_user_command = function(name) state.commands[name] = nil end
api.nvim_delete_augroup_by_id = function(_) end
api.nvim_cmd = function(_) end
_G.vim.api = api

-- Fake platform helper (the Leg E §7 contract, linux flavour).
package.loaded['utils.platform'] = {
	is_windows = false, is_wsl = false, is_termux = false, is_macos = false,
	join = function(...) return table.concat({ ... }, '/') end,
	config_home = function() return '/cfg' end,
	expand = function(path) return (path:gsub('^~', '/home/test')) end,
	bin = function(name)
		if name == 'missing-bin' then return nil end
		return '/usr/bin/' .. name
	end,
}

-- Fake config.ui.float instance.
package.loaded['config.ui.float'] = {
	setup = function(_)
		local instance = { terms = {} }
		instance.open = function(_)
			if not state.float.open_result then
				instance.terms['launcher-app'] = { buf = state.float.term_buf }
				state.buffers[state.float.term_buf] = true
				return nil, state.float.open_err
			end
			instance.terms['launcher-app'] = { buf = state.float.term_buf }
			state.buffers[state.float.term_buf] = true
			return true
		end
		instance.close = function(_)
			state.float.close_calls = state.float.close_calls + 1
			return true
		end
		instance.is_open = function(_) return false end
		return instance
	end,
}

os.execute('mkdir -p /tmp/launcher_lifecycle')
local REG_PATH2 = '/tmp/launcher_lifecycle/apps.json'
local function write_registry(text)
	local file = assert(io.open(REG_PATH2, 'w'))
	file:write(text)
	file:close()
end
write_registry('{"version":1,"apps":['
	.. '{"name":"Fakeapp","cmd":["fakeapp"],"config":"/c/fake.conf"},'
	.. '{"name":"Ghost","cmd":["missing-bin"],"config":"/c/ghost.conf"}]}')

local launcher = require('launcher')

local function buffer_map(buf, lhs)
	for _, map in ipairs(state.keymaps) do
		if map.opts and map.opts.buffer == buf and map.lhs == lhs then
			return map
		end
	end
	return nil
end

local function open_menu()
	launcher.open()
	-- The menu buffer is the most recently created buffer.
	return state.next_buf, state.next_win
end

describe('launcher lifecycle (validation)', function()
	setup(function()
		reset_state()
		launcher.setup({ registry_path = REG_PATH2 })
	end)

	it('setup installs <leader>t, :Launcher, and the BufWritePost reload', function()
		local found = false
		for _, map in ipairs(state.keymaps) do
			if map.lhs == '<leader>t' then found = true end
		end
		assert.is_true(found)
		assert.is_true(state.commands['Launcher'] == true)
		local reload_wired = false
		for _, autocmd in ipairs(state.autocmds) do
			if autocmd.event == 'BufWritePost' then reload_wired = true end
		end
		assert.is_true(reload_wired)
	end)

	it('open records the origin; close restores it in normal mode', function()
		local menu_buf, _ = open_menu()
		local session = launcher.pure.session_state()
		assert.is_table(session)
		assert.are.equal(1, session.origin_win)
		assert.is_true(session.menu_open)
		-- q closes through the sink.
		buffer_map(menu_buf, 'q').rhs()
		assert.is_nil(launcher.pure.session_state())
		assert.are.equal(1, state.current_win)
		assert.is_true(state.stopinsert_count >= 1)
		assert.is_false(api.nvim_buf_is_valid(menu_buf))
	end)

	it('double-open yields a single session', function()
		open_menu()
		local first = launcher.pure.session_state()
		open_menu()
		local second = launcher.pure.session_state()
		assert.is_table(second)
		assert.are.equal(first.generation + 1, second.generation)
	end)

	it('launch opens the float; TermClose closes/wipes it, restores origin', function()
		local menu_buf, menu_win = open_menu()
		state.cursors[menu_win] = { 2, 0 } -- first result row
		local before = state.stopinsert_count
		buffer_map(menu_buf, '<CR>').rhs()
		-- The TermClose autocmd was layered on the terminal buffer.
		local term_close = nil
		for _, autocmd in ipairs(state.autocmds) do
			if autocmd.event == 'TermClose' and autocmd.opts.buffer == state.float.term_buf then
				term_close = autocmd
			end
		end
		assert.is_table(term_close)
		term_close.opts.callback()
		assert.is_true(state.float.close_calls >= 1)
		assert.is_false(api.nvim_buf_is_valid(state.float.term_buf))
		assert.are.equal(1, state.current_win)
		assert.is_true(state.stopinsert_count > before)
	end)

	it('teardown twice is a no-op the second time', function()
		launcher.teardown()
		assert.is_nil(launcher.pure.session_state())
		launcher.teardown()
		assert.is_nil(state.commands['Launcher'])
	end)
end)

describe('launcher lifecycle (adversarial)', function()
	setup(function()
		reset_state()
		launcher.setup({ registry_path = REG_PATH2 })
	end)

	it('a missing binary never opens a float and the menu stays open', function()
		local menu_buf, menu_win = open_menu()
		state.cursors[menu_win] = { 3, 0 } -- Ghost row (missing-bin)
		local closes_before = state.float.close_calls
		buffer_map(menu_buf, '<CR>').rhs()
		assert.are.equal(closes_before, state.float.close_calls)
		assert.is_table(launcher.pure.session_state())
		local notified = false
		for _, note in ipairs(state.notifications) do
			if note.message:find('Ghost is not installed') then notified = true end
		end
		assert.is_true(notified)
	end)

	it('a failed jobstart closes the float and wipes its buffer (F-6 contract)', function()
		state.float.open_result = false
		state.float.open_err = 'terminal command not executable'
		local menu_buf, menu_win = open_menu()
		state.cursors[menu_win] = { 2, 0 }
		buffer_map(menu_buf, '<CR>').rhs()
		assert.is_true(state.float.close_calls >= 1)
		assert.is_false(api.nvim_buf_is_valid(state.float.term_buf))
		assert.are.equal(1, state.current_win)
		state.float.open_result = true
	end)
end)

describe('genmap re-home (F-2 ruling)', function()
	local function read_file(path)
		local file = assert(io.open(path, 'r'))
		local text = file:read('*a')
		file:close()
		return text
	end

	it('genmap installs zt/zT/zn and none of tt/tT/tn', function()
		local text = read_file('lua/config/mappings/genmap.lua')
		assert.is_true(text:find("lhs = '<Leader>zt'", 1, true) ~= nil)
		assert.is_true(text:find("lhs = '<Leader>zT'", 1, true) ~= nil)
		assert.is_true(text:find("lhs = '<Leader>zn'", 1, true) ~= nil)
		assert.is_nil(text:find("lhs = '<Leader>tt'", 1, true))
		assert.is_nil(text:find("lhs = '<Leader>tT'", 1, true))
		assert.is_nil(text:find("lhs = '<Leader>tn'", 1, true))
	end)

	it('the re-homed keys keep their commands', function()
		local text = read_file('lua/config/mappings/genmap.lua')
		assert.is_true(text:find('DiverTest', 1, true) ~= nil)
		assert.is_true(text:find('DiverTestAll', 1, true) ~= nil)
		assert.is_true(text:find('Neotest', 1, true) ~= nil)
	end)

	it('render <leader>tm is not displaced', function()
		local text = read_file('lua/config/ui/render.lua')
		assert.is_true(text:find("'<leader>tm'", 1, true) ~= nil)
	end)
end)
