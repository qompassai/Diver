-- tests/busted/unit/commands_spec.lua
-- Busted unit specs for ai.harness.commands (Tiger Style): the hybrid
-- :Harness* command contract (Decisions 2): verbatim goal parsing,
-- prompt fallback order, abort atomicity, and run-picker eligibility
-- including the list/act TOCTOU. vim.ui / vim.api are stubbed with
-- scripted responses; everything is restored after each test. The
-- busted process is shared, so harness state is saved and restored too.

local commands = require('ai.harness.commands')
local harness = require('ai.harness')
local registry = require('ai.harness.registry')
local supervisor = require('ai.harness.supervisor')
local types = require('ai.harness.types')

local saved_state = nil
local saved_vim = nil
local registered = {}
local notifications = {}
local buffers = {}
local ui = nil

local function stub_adapter(name)
	local gen = 0
	local adapter = {}
	adapter.name = name
	adapter.probe = function()
		return {
			available = true,
			artifacts = false,
			cancellation = true,
			permissions = false,
			remote = false,
			resume = false,
			streaming = false,
			tools = false,
			wired_start = true,
		}
	end
	adapter.start = function(run, _sink)
		gen = gen + 1
		return { adapter = name, closed = false, generation = gen, run_id = run.id }
	end
	adapter.cancel = function(_handle, _reason)
		return true
	end
	adapter.close = function(handle)
		handle.closed = true
	end
	return adapter
end

local function install_stubs()
	saved_vim = {
		api_create_buf = vim.api.nvim_create_buf,
		api_buf_set_lines = vim.api.nvim_buf_set_lines,
		api_buf_set_name = vim.api.nvim_buf_set_name,
		api_create_command = vim.api.nvim_create_user_command,
		api_set_current_buf = vim.api.nvim_set_current_buf,
		log = vim.log,
		notify = vim.notify,
		ui = vim.ui,
	}
	registered = {}
	notifications = {}
	buffers = {}
	ui = { calls = {}, manual = false, pending = nil, responses = {} }
	vim.log = { levels = { ERROR = 4, INFO = 2, WARN = 3 } }
	vim.notify = function(message, level)
		notifications[#notifications + 1] = { level = level, message = message }
	end
	vim.api.nvim_create_user_command = function(name, cb, opts)
		registered[name] = { cb = cb, opts = opts }
	end
	vim.api.nvim_create_buf = function()
		local buf = #buffers + 1
		buffers[buf] = {}
		return buf
	end
	vim.api.nvim_buf_set_lines = function(buf, _first, _last, _strict, lines)
		buffers[buf].lines = lines
	end
	vim.api.nvim_buf_set_name = function() end
	vim.api.nvim_set_current_buf = function(buf)
		buffers.current = buf
	end
	vim.ui = {
		input = function(opts, cb)
			ui.calls[#ui.calls + 1] = { kind = 'input', prompt = opts and opts.prompt }
			if ui.manual then
				ui.pending = cb
			else
				cb(table.remove(ui.responses, 1))
			end
		end,
		select = function(items, opts, cb)
			ui.calls[#ui.calls + 1] = { items = items, kind = 'select', prompt = opts and opts.prompt }
			if ui.manual then
				ui.pending = function(choice)
					cb(choice)
				end
				ui.pending_items = items
			else
				cb(table.remove(ui.responses, 1))
			end
		end,
	}
end

local function remove_stubs()
	vim.api.nvim_create_buf = saved_vim.api_create_buf
	vim.api.nvim_buf_set_lines = saved_vim.api_buf_set_lines
	vim.api.nvim_buf_set_name = saved_vim.api_buf_set_name
	vim.api.nvim_create_user_command = saved_vim.api_create_command
	vim.api.nvim_set_current_buf = saved_vim.api_set_current_buf
	vim.log = saved_vim.log
	vim.notify = saved_vim.notify
	vim.ui = saved_vim.ui
end

local function fresh_state()
	harness._state = nil
	assert(harness.setup({ policy = { default = 'allow' } }))
	local reg = harness._state.registry
	if registry.get_adapter(reg, 'stub') == nil then
		assert(registry.register_adapter(reg, 'stub', stub_adapter('stub')))
	end
	if registry.get_workflow(reg, 'code_change') == nil then
		assert(registry.register_workflow(reg, 'code_change', { adapter = 'stub' }))
	end
	return harness._state
end

local function start_run(goal)
	local id, err = harness.run({
		adapter = 'stub',
		goal = goal or 'do the thing',
		workflow = 'code_change',
		workspace = '/tmp/ws',
	})
	assert(id ~= nil, err)
	return id
end

local function last_notification()
	return notifications[#notifications]
end

describe('commands registration', function()
	before_each(function()
		saved_state = harness._state
		install_stubs()
	end)
	after_each(function()
		remove_stubs()
		harness._state = saved_state
	end)

	it('registers exactly the four commands, idempotently', function()
		assert.is_true(commands.register())
		assert.is_true(commands.register())
		local names = {}
		for name in pairs(registered) do
			names[#names + 1] = name
		end
		table.sort(names)
		assert.are.same({ 'HarnessCancel', 'HarnessContext', 'HarnessResume', 'HarnessRun', 'HarnessStatus' }, names)
		assert.are.same(names, commands.names())
	end)

	it('harness.setup registers the commands too', function()
		fresh_state()
		local count = 0
		for _ in pairs(registered) do
			count = count + 1
		end
		assert.are.equal(5, count)
	end)

	it('register returns false without the editor API', function()
		vim.api.nvim_create_user_command = nil
		assert.is_false(commands.register())
	end)
end)

describe('commands parse_run_args', function()
	it('parses adapter, workflow and a verbatim goal', function()
		local parsed = commands.parse_run_args('a2a deploy -- fix the "quoted" thing | properly')
		assert.are.equal('a2a', parsed.adapter)
		assert.are.equal('deploy', parsed.workflow)
		assert.are.equal('fix the "quoted" thing | properly', parsed.goal)
	end)

	it('only the first -- separates; a goal may contain --', function()
		local parsed = commands.parse_run_args('a2a w -- -- -- --')
		assert.are.equal('-- -- --', parsed.goal)
	end)

	it('an empty goal after -- falls back to prompting (goal is nil)', function()
		local parsed = commands.parse_run_args('a2a deploy --')
		assert.are.equal('a2a', parsed.adapter)
		assert.are.equal('deploy', parsed.workflow)
		assert.is_nil(parsed.goal)
	end)

	it('bare args parse to all-nil; % and # survive in the goal', function()
		local parsed = commands.parse_run_args('')
		assert.is_nil(parsed.adapter)
		assert.is_nil(parsed.workflow)
		assert.is_nil(parsed.goal)
		local with_marks = commands.parse_run_args('stub code_change -- 100% done, see #42')
		assert.are.equal('100% done, see #42', with_marks.goal)
	end)

	it('a third positional without -- is an error, never silently dropped', function()
		local parsed, err = commands.parse_run_args('a2a deploy stray')
		assert.is_nil(parsed)
		assert.is_truthy(err:find('unexpected argument', 1, true))
	end)
end)

describe('commands :HarnessRun', function()
	before_each(function()
		saved_state = harness._state
		install_stubs()
		fresh_state()
		commands.register()
	end)
	after_each(function()
		remove_stubs()
		harness._state = saved_state
	end)

	it('full args create exactly one run with no prompts', function()
		registered.HarnessRun.cb({ args = 'stub code_change -- do it now' })
		local st = harness._state
		assert.are.equal(1, st.supervisor.run_count)
		assert.are.equal(0, #ui.calls)
		local run = supervisor.list(st.supervisor)[1]
		assert.are.equal('do it now', run.goal)
		assert.are.equal('running', run.state)
	end)

	it('bare invocation prompts adapter, workflow, goal in order', function()
		ui.responses = { 'stub', 'code_change', 'prompted goal' }
		registered.HarnessRun.cb({ args = '' })
		assert.are.equal(3, #ui.calls)
		assert.are.equal('select', ui.calls[1].kind)
		assert.are.equal('input', ui.calls[2].kind)
		assert.are.equal('Workflow: ', ui.calls[2].prompt)
		assert.are.equal('input', ui.calls[3].kind)
		assert.are.equal('Goal: ', ui.calls[3].prompt)
		local run = supervisor.list(harness._state.supervisor)[1]
		assert.are.equal('prompted goal', run.goal)
	end)

	it('partial args prompt only for the missing pieces', function()
		ui.responses = { 'code_change', 'the goal' }
		registered.HarnessRun.cb({ args = 'stub' })
		assert.are.equal(2, #ui.calls)
		assert.are.equal('input', ui.calls[1].kind)
		assert.are.equal(1, harness._state.supervisor.run_count)
	end)

	it('aborting at any prompt stage creates no run and appends no events', function()
		local st = harness._state
		for _, responses in ipairs({
			{ nil },
			{ 'stub', nil },
			{ 'stub', 'code_change', '' },
			{ 'stub', 'code_change', '   ' },
		}) do
			ui.calls = {}
			ui.responses = responses
			local events_before = st.sink:count()
			registered.HarnessRun.cb({ args = '' })
			assert.are.equal(0, st.supervisor.run_count)
			assert.are.equal(events_before, st.sink:count())
		end
	end)

	it('errors cleanly when the harness is not set up', function()
		harness._state = nil
		registered.HarnessRun.cb({ args = 'stub code_change -- x' })
		local note = last_notification()
		assert.are.equal(vim.log.levels.ERROR, note.level)
		assert.is_truthy(note.message:find('not set up', 1, true))
	end)
end)

describe('commands :HarnessCancel / :HarnessResume pickers', function()
	before_each(function()
		saved_state = harness._state
		install_stubs()
		fresh_state()
		commands.register()
	end)
	after_each(function()
		remove_stubs()
		harness._state = saved_state
	end)

	it('cancel picker lists live runs and cancels only the chosen one', function()
		local st = harness._state
		local id_a = start_run('first')
		local id_b = start_run('second')
		ui.manual = true
		registered.HarnessCancel.cb({ args = '' })
		assert.are.equal(2, #ui.pending_items)
		ui.pending(ui.pending_items[2])
		assert.are.equal('running', supervisor.get(st.supervisor, id_a).state)
		assert.are.equal('cancelled', supervisor.get(st.supervisor, id_b).state)
	end)

	it('cancel after the run went terminal reports cleanly (TOCTOU)', function()
		local st = harness._state
		local id = start_run()
		ui.manual = true
		registered.HarnessCancel.cb({ args = '' })
		local chosen = ui.pending_items[1]
		assert(supervisor.finish(st.supervisor, id, 'completed', 'adapter finished first'))
		ui.pending(chosen)
		local note = last_notification()
		assert.are.equal(vim.log.levels.ERROR, note.level)
		assert.is_truthy(note.message:find('already terminal', 1, true))
		assert.are.equal('completed', supervisor.get(st.supervisor, id).state)
		assert(types.is_terminal(supervisor.get(st.supervisor, id).state))
	end)

	it('an unknown run id is a clean error', function()
		registered.HarnessCancel.cb({ args = 'nope' })
		local note = last_notification()
		assert.is_truthy(note.message:find('unknown run', 1, true))
	end)

	it('resume picker offers only resumable runs (never completed, never running)', function()
		local st = harness._state
		local failed_id = start_run('will fail')
		local completed_id = start_run('will complete')
		start_run('stays running')
		assert(supervisor.finish(st.supervisor, failed_id, 'failed', 'boom'))
		assert(supervisor.finish(st.supervisor, completed_id, 'completed', 'done'))
		ui.manual = true
		registered.HarnessResume.cb({ args = '' })
		assert.are.equal(1, #ui.pending_items)
		assert.are.equal(failed_id, ui.pending_items[1].id)
		ui.pending(ui.pending_items[1])
		local run = supervisor.get(st.supervisor, failed_id)
		assert.are.equal('running', run.state)
		assert.are.equal(2, run.attempt)
	end)
end)

describe('commands :HarnessStatus', function()
	before_each(function()
		saved_state = harness._state
		install_stubs()
		fresh_state()
		commands.register()
	end)
	after_each(function()
		remove_stubs()
		harness._state = saved_state
	end)

	it('renders runs into a scratch buffer with id, workflow, adapter, state, attempt', function()
		local id = start_run()
		registered.HarnessStatus.cb({ args = '' })
		local lines = buffers[buffers.current].lines
		assert.are.equal(2, #lines)
		assert.is_truthy(lines[2]:find(id, 1, true))
		assert.is_truthy(lines[2]:find('code_change', 1, true))
		assert.is_truthy(lines[2]:find('stub', 1, true))
		assert.is_truthy(lines[2]:find('running', 1, true))
		assert.is_truthy(lines[2]:find('attempt=1', 1, true))
	end)

	it('renders an explicit empty state with no runs', function()
		registered.HarnessStatus.cb({ args = '' })
		local lines = buffers[buffers.current].lines
		assert.are.equal(2, #lines)
		assert.are.equal('(no runs)', lines[2])
	end)
end)

describe('commands :HarnessContext', function()
	before_each(function()
		saved_state = harness._state
		install_stubs()
		fresh_state()
		commands.register()
	end)
	after_each(function()
		remove_stubs()
		harness._state = saved_state
	end)

	it('renders the budget arithmetic for the only run without prompting', function()
		local id = start_run()
		registered.HarnessContext.cb({ args = '' })
		local lines = buffers[buffers.current].lines
		local text = table.concat(lines, '\n')
		assert.is_truthy(text:find(id, 1, true))
		assert.is_truthy(text:find('hard caps', 1, true))
		assert.is_truthy(text:find('Compaction: not enabled for this run', 1, true))
		assert.is_truthy(text:find('TTFT / first-token timing: no model completion recorded', 1, true))
		assert.is_truthy(text:find('token: used 0 of', 1, true))
	end)

	it('renders arithmetic for an explicit run id', function()
		local id = start_run()
		registered.HarnessContext.cb({ args = id })
		local lines = buffers[buffers.current].lines
		assert.is_truthy(lines[1]:find(id, 1, true))
	end)

	it('reports an unknown run id as an error and opens no buffer', function()
		start_run()
		registered.HarnessContext.cb({ args = 'nope' })
		assert.is_nil(buffers.current)
		local note = last_notification()
		assert.are.equal(4, note.level)
		assert.is_truthy(note.message:find('unknown run: nope', 1, true))
	end)
end)
