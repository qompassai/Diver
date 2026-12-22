-- /qompassai/Diver/lua/dev/apps/android/commands.lua
-- Qompass AI Diver Commands
-- /qompassai/lua/dev/apps/android/commands.lua
---@module 'dev.apps.android.commands'
local M = {}
local actions = require('dev.apps.android.actions')
local api = vim.api
local map = vim.keymap.set
function M.setup()
	M.setup_commands()
	M.setup_keymaps()
end

function M.setup_commands()
	local action_list = actions.get_actions()

	api.nvim_create_user_command('Android', function()
		actions.show_menu()
	end, {
		desc = 'Open Android action menu',
	})

	api.nvim_create_user_command('AndroidAction', function(opts)
		actions.run_action_by_id(opts.args)
	end, {
		nargs = 1,
		complete = function(arg_lead)
			return actions.get_action_ids(action_list, arg_lead)
		end,
		desc = 'Run an Android action by id',
	})
	for i = 1, #action_list do
		local action = action_list[i]
		local command_name = 'Android' .. actions.snake_to_pascal(action.id)

		api.nvim_create_user_command(command_name, function()
			actions.run_action(action)
		end, {
			desc = action.label,
		})
	end
end

---Project-root markers that mark an Android project, for the keymap
---gate below. The same list gates the stub keymaps in utils/init.lua
---(utils.gated_commands) - keep the two in step. The markers are the
---ones the suite's own tooling keys on: a Gradle settings file (the
---suite's gradle readers), the app manifest (the lazy-load autocmd in
---utils/init.lua) and the Gradle wrapper (util.find_gradlew).
local ROOT_MARKERS = { 'settings.gradle', 'settings.gradle.kts', 'AndroidManifest.xml', 'gradlew' }

---Install the Android keymaps in the current buffer only, under
---<leader>b (b for build; Owner ruling 2026-12-18), and only when the
---buffer sits in an Android project. The root check is what keeps the
---group honest: dev/init.lua runs setup() at startup with whatever
---buffer happens to be current, and utils/init.lua's gated stubs cover
---Android buffers the suite has not been loaded in yet - so without
---the check, the startup buffer would collect Android maps in any
---project. Emulator start/stop are NOT keymaps: they are the
---:AndroidstartEmulator / :AndroidstopEmulator commands registered
---in setup_commands() above.
function M.setup_keymaps()
	local bufnr = api.nvim_get_current_buf()

	if vim.fs.root(bufnr, ROOT_MARKERS) == nil then
		return
	end

	map('n', '<leader>bb', function()
		actions.run_action_by_id('build_release')
	end, {
		buffer = bufnr,
		desc = 'Android: Build release',
	})

	map('n', '<leader>bc', function()
		actions.run_action_by_id('clean')
	end, {
		buffer = bufnr,
		desc = 'Android: Clean project',
	})

	map('n', '<leader>bd', function()
		actions.run_action_by_id('doctor')
	end, {
		buffer = bufnr,
		desc = 'Android: Run doctor',
	})

	map('n', '<leader>br', function()
		actions.run_action_by_id('run_debug')
	end, {
		buffer = bufnr,
		desc = 'Android: Run debug',
	})

	map('n', '<leader>bs', function()
		actions.run_action_by_id('capture_screen')
	end, {
		buffer = bufnr,
		desc = 'Android: Capture screen',
	})
end
return M
