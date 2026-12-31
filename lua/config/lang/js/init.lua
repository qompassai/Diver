-- /qompassai/Diver/lua/config/lang/js/init.lua
-- Qompass AI Diver Javascript Lang Config
-- qompassai/Diver/lua/config/lang/js/init.lua
---@module 'config.lang.js'
local M = {}
local modernize = require('config.lang.modernize')

---@param dap any
---@param languages string[]
local function apply_default_dap_configs(dap, languages)
	for _, language in ipairs(languages) do
		dap.configurations[language] = {
			{
				type = 'pwa-node',
				request = 'launch',
				name = 'Launch file',
				program = '${file}',
				cwd = '${workspaceFolder}',
			},
			{
				type = 'pwa-node',
				request = 'attach',
				name = 'Attach',
				processId = require('config.core.dap.utils').pick_process,
				cwd = '${workspaceFolder}',
			},
			{
				type = 'pwa-node',
				request = 'launch',
				name = 'Debug Jest Tests',
				runtimeExecutable = 'node',
				runtimeArgs = { './node_modules/jest/bin/jest.js', '--runInBand' },
				rootPath = '${workspaceFolder}',
				cwd = '${workspaceFolder}',
				console = 'integratedTerminal',
				internalConsoleOptions = 'neverOpen',
			},
			{
				type = 'pwa-node',
				request = 'launch',
				name = 'Debug Vitest Tests',
				runtimeExecutable = 'node',
				runtimeArgs = { './node_modules/vitest/vitest.mjs', '--run' },
				rootPath = '${workspaceFolder}',
				cwd = '${workspaceFolder}',
				console = 'integratedTerminal',
				internalConsoleOptions = 'neverOpen',
			},
			{
				type = 'pwa-chrome',
				request = 'launch',
				name = 'Launch Chrome against localhost',
				url = 'http://localhost:3000',
				webRoot = '${workspaceFolder}',
			},
		}
	end
end

---@param opts table|nil
---@return any|nil
local function base_dap_setup(opts)
	opts = opts or {}
	local dap_ok, dap = pcall(require, 'config.core.dap')
	if not dap_ok then
		return nil
	end
	local dap_js_ok, dap_js = pcall(require, 'dap-vscode-js')
	if not dap_js_ok then
		return nil
	end
	dap_js.setup({
		debugger_path = opts.debugger_path or (vim.fn.stdpath('data') .. '/lazy/vscode-js-debug'),
		adapters = {
			'pwa-node',
			'pwa-chrome',
			'pwa-msedge',
			'node-terminal',
			'pwa-extensionHost',
		},
	})

	return dap
end

-- A2A SDK: <LocalLeader>aa* maps (card/send/stream/get/cancel/install)
-- are wired for this filetype by ai.a2a.sdks.setup().

---Create a buffer-local user command when a JS/TS buffer opens.
---Lang commands only exist in buffers of their own language: they never
---pollute `:` completion elsewhere.
---@param name string command name
---@param fn function|string command implementation
---@param opts? table nvim_create_user_command options
local function buf_command(name, fn, opts)
	local patterns = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' }
	vim.api.nvim_create_autocmd('FileType', {
		pattern = patterns,
		desc = ('Buffer-local command: %s'):format(name),
		callback = function(args)
			vim.api.nvim_buf_create_user_command(args.buf, name, fn, opts or {})
		end,
	})
	-- This module loads lazily on the first JS/TS FileType event, too late
	-- for that event's own autocmds: install into matching buffers that
	-- already exist (the loading buffer included).
	for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
		if vim.tbl_contains(patterns, vim.bo[bufnr].filetype) then
			vim.api.nvim_buf_create_user_command(bufnr, name, fn, opts or {})
		end
	end
end

---Publish the current package to the npm registry. Dry-run by default:
---`npm publish --dry-run` packs and reports without uploading. Use the
---bang form (:JsPublish!) to publish for real. Credentials stay in npm's
---own chain (~/.npmrc, NPM_TOKEN); this hook never reads, stores, or
---logs them.
---@param bang boolean true to publish for real
local function publish_package(bang)
	local cmd = { 'npm', 'publish' }
	if not bang then
		cmd[#cmd + 1] = '--dry-run'
	end
	vim.notify('publish: ' .. table.concat(cmd, ' '), vim.log.levels.INFO)
	vim.fn.jobstart(cmd, {
		cwd = vim.fn.expand('%:p:h'),
		stdout_buffered = true,
		on_stdout = function(_, data, _)
			if data then
				vim.schedule(function()
					vim.notify(table.concat(data, '\n'), vim.log.levels.INFO)
				end)
			end
		end,
		on_stderr = function(_, data, _)
			if data then
				vim.schedule(function()
					vim.notify(table.concat(data, '\n'), vim.log.levels.ERROR)
				end)
			end
		end,
		on_exit = function(_, code, _)
			vim.schedule(function()
				vim.notify(
					('publish exited with code %d'):format(code),
					code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
				)
			end)
		end,
	})
end

buf_command('JsPublish', function(args)
	publish_package(args.bang)
end, { bang = true, desc = 'npm publish --dry-run; :JsPublish! publishes to the npm registry' })

---Scan the current project's npm dependencies for known
---vulnerabilities with OSV-Scanner (the local/free route of record:
---the OSV database via the installed `osv-scanner` binary, no hosted
---service, no account). Silent absence, per the config's standing
---discipline: no osv-scanner on PATH, or no package-lock.json at or
---above the buffer, and the command does nothing at all. Findings
---are reported as a count plus the scanner's own table output; the
---scanner exits 1 when vulnerabilities are found, which is a
---finding, not a failure of the command.
local function osv_scan()
	if vim.fn.executable('osv-scanner') == 0 then
		return
	end
	local bufdir = vim.fn.expand('%:p:h')
	local found = vim.fs.find('package-lock.json', { path = bufdir, upward = true })[1]
	if not found then
		return
	end
	local cmd = { 'osv-scanner', 'scan', 'source', '--lockfile', found }
	vim.notify('osv-scan: ' .. table.concat(cmd, ' '), vim.log.levels.INFO)
	vim.fn.jobstart(cmd, {
		cwd = vim.fs.dirname(found),
		stdout_buffered = true,
		on_stdout = function(_, data, _)
			if data then
				vim.schedule(function()
					vim.notify(table.concat(data, '\n'), vim.log.levels.INFO)
				end)
			end
		end,
		on_exit = function(_, code, _)
			vim.schedule(function()
				vim.notify(
					('osv-scan exited with code %d (1 = vulnerabilities found)'):format(code),
					code == 0 and vim.log.levels.INFO or vim.log.levels.WARN
				)
			end)
		end,
	})
end

buf_command('NpmOsvScan', osv_scan, { desc = 'OSV-Scanner scan of the project package-lock.json' })

buf_command('VitestFile', function()
	local file = vim.fn.expand('%:p')
	vim.fn.jobstart({
		'vitest',
		'run',
		file,
	}, {
		detach = true,
	})
end, { desc = 'Run Vitest for current file' })

---Type-check the current buffer's project with `tsc --noEmit` and put
---the findings in the quickfix list. Project root is the nearest
---tsconfig.json at or above the buffer (the buffer's directory when
---there is none, in which case tsc checks the file alone).
local function typecheck()
	local bufdir = vim.fn.expand('%:p:h')
	local found = vim.fs.find('tsconfig.json', { path = bufdir, upward = true })[1]
	local root = found and vim.fs.dirname(found) or bufdir
	local cmd = { 'tsc', '--noEmit', '--pretty', 'false' }
	if found then
		cmd[#cmd + 1] = '-p'
		cmd[#cmd + 1] = root
	else
		cmd[#cmd + 1] = vim.fn.expand('%:p')
	end
	vim.notify('typecheck: ' .. table.concat(cmd, ' '), vim.log.levels.INFO)
	vim.fn.jobstart(cmd, {
		cwd = root,
		stdout_buffered = true,
		on_stdout = function(_, data, _)
			if not data then
				return
			end
			local items = {}
			for _, line in ipairs(data) do
				local file, lnum, col, msg = line:match('^(.+)%((%d+),(%d+)%):%s*(.+)$')
				if file then
					items[#items + 1] = {
						filename = vim.fn.isabsolutepath(file) == 1 and file or (root .. '/' .. file),
						lnum = tonumber(lnum),
						col = tonumber(col),
						text = msg,
						type = 'E',
					}
				end
			end
			vim.schedule(function()
				vim.fn.setqflist({}, 'r', { title = 'tsc --noEmit', items = items })
				if #items > 0 then
					vim.cmd('copen')
				end
				vim.notify(('typecheck: %d finding(s)'):format(#items), vim.log.levels.INFO)
			end)
		end,
	})
end

buf_command('TsTypecheck', typecheck, { desc = 'tsc --noEmit for this project, findings to quickfix' })

local REPLACEMENTS = {}

---@param opts table|nil
---@return table
function M.javascript_dap(opts)
	local dap = base_dap_setup(opts)
	if not dap then
		return {}
	end

	apply_default_dap_configs(dap, {
		'javascript',
		'javascriptreact',
	})
	return { dap = dap.configurations }
end

---Modernize deprecated js syntax in the current buffer.
function M.modernize()
	modernize.buffer('js', REPLACEMENTS, 'js')
end

---Neotest adapters for this family: Jest and Vitest, the runners
---this config already drives from the terminal (the Jest/Vitest DAP
---shapes above and :VitestFile). An adapter whose plugin is not
---installed is skipped silently — the returned list holds only the
---adapters that loaded, and the result is nil when none did, which
---is what setup_javascript/setup_typescript already expect.
---Playwright has no adapter here: the tree carries no Playwright
---adapter idiom (the name appears only as a UI icon), so it is not
---wired — see the Batch R record.
---@param _opts table|nil unused option overrides
---@return table|nil adapters loaded neotest adapter objects, or nil
function M.js_neotest(_opts)
	local adapters = {}
	local jest_ok, jest = pcall(require, 'neotest-jest')
	if jest_ok then
		adapters[#adapters + 1] = jest({})
	end
	local vitest_ok, vitest = pcall(require, 'neotest-vitest')
	if vitest_ok then
		adapters[#adapters + 1] = vitest({})
	end
	if #adapters == 0 then
		return nil
	end
	return adapters
end

---@param opts table|nil
---@return table
function M.setup_javascript(opts)
	opts = opts or {}
	return {
		dap = M.javascript_dap(opts),
		neotest = M.js_neotest and M.js_neotest(opts) or nil,
	}
end

---@param opts table|nil
---@return table
function M.setup_typescript(opts)
	opts = opts or {}
	return {
		dap = M.typescript_dap(opts),
		neotest = M.js_neotest and M.js_neotest(opts) or nil,
	}
end

---@param opts table|nil
---@return table
function M.typescript_dap(opts)
	local dap = base_dap_setup(opts)
	if not dap then
		return {}
	end

	apply_default_dap_configs(dap, {
		'typescript',
		'typescriptreact',
	})
	return { dap = dap.configurations }
end

return M
