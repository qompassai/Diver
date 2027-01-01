--- Navmap list-availability self-test — proves the <leader>q*/<leader>l*
--- maps install buffer-locally only where list work is available:
--- producer buffers (LSP attached, a linter or formatter configured for
--- the filetype, a SCIP index for the project root, registered DAP
--- configurations), any buffer while the relevant list is populated,
--- and nowhere else.
---
--- Plain-language version: this is a test script, not a feature. It
--- exercises the navmap availability gate against the live registries
--- and reports pass or fail. It runs headless via `nvim -l`; it is not
--- loaded at startup.
---@module 'tests.navmap_availability'
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.g.mapleader, vim.g.maplocalleader = ' ', ','
local api, fn = vim.api, vim.fn
local count, skips = 0, 0
local messages = {}
-- rawset bypasses LuaLS duplicate-set-field; intentional test double.
rawset(vim, 'notify', function(msg)
	messages[#messages + 1] = tostring(msg)
end)
local function check(value, message)
	assert(value, message)
	count = count + 1
end
local function skip(message)
	skips = skips + 1
	print('skip - ' .. message)
end
local function buf_has(bufnr, lhs)
	for _, map in ipairs(api.nvim_buf_get_keymap(bufnr, 'n')) do
		if map.lhs == lhs then
			return true
		end
	end
	return false
end
local function global_has(lhs)
	for _, map in ipairs(api.nvim_get_keymap('n')) do
		if map.lhs == lhs then
			return true
		end
	end
	return false
end
local root = fn.tempname() .. '-navmap-availability'
fn.mkdir(root, 'p')
fn.writefile({ 'plain' }, root .. '/plain.txt')
fn.writefile({ 'local needle = 1' }, root .. '/sample.lua')
vim.cmd.cd(fn.fnameescape(root))
local mappings = require('config.mappings')
check(mappings.setup(), 'Integrated setup')
-- (a) Blank buffer, both lists empty: no list maps anywhere.
fn.setqflist({}, ' ', { title = 'empty', items = {} })
local blank = api.nvim_create_buf(true, true)
api.nvim_set_current_buf(blank)
check(not buf_has(blank, ' qf'), 'Blank buffer has no quickfix maps')
check(not buf_has(blank, ' ln'), 'Blank buffer has no location maps')
check(not global_has(' qf'), 'Quickfix maps are not global')
check(not global_has(' ln'), 'Location maps are not global')
check(global_has(' ng'), 'Navigation maps stay global')
-- (c) A file buffer with no producer and empty lists: no list maps.
vim.cmd.edit(fn.fnameescape(root .. '/plain.txt'))
vim.bo.filetype = 'navmapnone'
local plain = api.nvim_get_current_buf()
check(not buf_has(plain, ' qf'), 'Producerless buffer has no quickfix maps')
check(not buf_has(plain, ' ln'), 'Producerless buffer has no location maps')
-- Override: a populated quickfix list makes the maps appear everywhere;
-- emptying it removes them again (the refresh rides QuickfixCmdPost).
vim.cmd("cgetexpr ['" .. root .. "/sample.lua:1:1:probe']")
check(fn.getqflist({ size = 0 }).size == 1, 'Quickfix list populated')
check(buf_has(plain, ' qf'), 'Populated quickfix list grants quickfix maps')
check(buf_has(blank, ' qf'), 'Populated quickfix list grants maps to blank buffer')
vim.cmd('cexpr []')
check(not buf_has(plain, ' qf'), 'Emptied quickfix list revokes quickfix maps')
-- Override, location leg: scoped to the window's own location list.
vim.cmd("lgetexpr ['" .. root .. "/sample.lua:1:1:probe']")
check(#fn.getloclist(0) == 1, 'Location list populated')
check(buf_has(plain, ' ln'), 'Populated location list grants location maps')
vim.cmd('lexpr []')
check(not buf_has(plain, ' ln'), 'Emptied location list revokes location maps')
-- Producer legs read the live registries, so isolation is checked
-- against them: a leg counts alone only when the others are empty.
local linters = require('config.core.linters')
local formatters = require('config.core.formatters')
local dap = require('config.core.dap')
local function other_legs_empty(filetype, except)
	local formatted = formatters.formatters_by_ft[filetype]
	local linted = linters.linters_by_ft[filetype]
	local debugged = dap.registry().configurations[filetype]
	if except ~= 'formatter' and formatted ~= nil and #formatted > 0 then
		return false
	end
	if except ~= 'linter' and linted ~= nil and #linted > 0 then
		return false
	end
	if except ~= 'dap' and debugged ~= nil and #debugged > 0 then
		return false
	end
	return true
end
-- Producer via the linter registry alone.
local linter_ft
for filetype, configured in pairs(linters.linters_by_ft) do
	if #configured > 0 and other_legs_empty(filetype, 'linter') then
		linter_ft = filetype
		break
	end
end
if linter_ft then
	fn.writefile({ 'x' }, root .. '/linted.probe')
	vim.cmd.edit(fn.fnameescape(root .. '/linted.probe'))
	vim.bo.filetype = linter_ft
	check(buf_has(api.nvim_get_current_buf(), ' qf'), 'Linter-configured filetype grants list maps')
else
	skip('No linter-only filetype in the live registries')
end
-- Producer via the formatter registry alone.
local formatter_ft
for filetype, configured in pairs(formatters.formatters_by_ft) do
	if #configured > 0 and other_legs_empty(filetype, 'formatter') then
		formatter_ft = filetype
		break
	end
end
if formatter_ft then
	fn.writefile({ 'x' }, root .. '/formatted.probe')
	vim.cmd.edit(fn.fnameescape(root .. '/formatted.probe'))
	vim.bo.filetype = formatter_ft
	check(buf_has(api.nvim_get_current_buf(), ' qf'), 'Formatter-configured filetype grants list maps')
else
	skip('No formatter-only filetype in the live registries')
end
-- Producer via a SCIP index: a marker root holding the configured index
-- file, with a filetype no other leg claims.
local scip_home = root .. '-scip'
fn.mkdir(scip_home .. '/.git', 'p')
fn.writefile({ 'x' }, scip_home .. '/indexed.probe')
local scip_config = require('dev.scip.config')
fn.writefile({}, scip_config.index_path(scip_home))
vim.cmd.edit(fn.fnameescape(scip_home .. '/indexed.probe'))
vim.bo.filetype = 'navmapnone'
check(buf_has(api.nvim_get_current_buf(), ' qf'), 'SCIP-indexed project grants list maps')
-- Producer via the DAP registry: configurations register lazily, so the
-- maps appear only after dap.load_filetype registers them for 'mojo'
-- (the catalog filetype with no linter or formatter entry).
fn.writefile({ 'x' }, root .. '/debugged.probe')
vim.cmd.edit(fn.fnameescape(root .. '/debugged.probe'))
vim.bo.filetype = 'mojo'
local dap_buf = api.nvim_get_current_buf()
if other_legs_empty('mojo', 'dap') and not buf_has(dap_buf, ' qf') then
	dap.load_filetype('mojo', dap_buf)
	api.nvim_set_current_buf(blank)
	api.nvim_set_current_buf(dap_buf)
	check(buf_has(dap_buf, ' qf'), 'Registered DAP configurations grant list maps')
else
	skip('DAP registry leg could not be isolated')
end
-- (d) Producer via LSP, attached after the buffer opened: the mapping
-- watcher rides LspAttach, so the maps arrive with the client.
api.nvim_set_current_buf(plain)
check(not buf_has(plain, ' qf'), 'Producerless again before LSP attach')
local function fake_server(dispatchers)
	local closing = false
	return {
		request = function(method, params, callback)
			if method == 'initialize' then
				callback(nil, { capabilities = {} })
			elseif method == 'shutdown' then
				callback(nil, nil)
			end
			return true, 1
		end,
		notify = function()
			return true
		end,
		is_closing = function()
			return closing
		end,
		terminate = function()
			closing = true
		end,
	}
end
local client_id = vim.lsp.start(
	{ name = 'navmap-availability-fake', cmd = fake_server, root_dir = root },
	{ bufnr = plain }
)
check(client_id ~= nil, 'Fake LSP client starts')
local attached = vim.wait(5000, function()
	local clients = vim.lsp.get_clients({ bufnr = plain })
	return #clients > 0 and clients[1].initialized == true
end, 50)
check(attached, 'Fake LSP client attaches')
check(vim.wait(2000, function()
	return buf_has(plain, ' qf')
end, 50), 'LspAttach grants list maps')
if client_id then
	vim.lsp.stop_client(client_id)
end
-- The quickfix window keeps its own keys.
local qf = require('config.core.qf')
qf.open('qf')
check(vim.bo.filetype == 'qf', 'Quickfix window opens')
check(
	fn.maparg('dd', 'n', false, true).desc == 'Remove quickfix entries into history',
	'Quickfix window keys intact'
)
vim.cmd.cclose()
mappings.teardown()
check(not global_has(' ng'), 'Teardown removes owned navigation keys')
fn.delete(root, 'rf')
fn.delete(scip_home, 'rf')
print(('PASS: %d navmap availability checks, %d skipped on %s'):format(count, skips, tostring(vim.version())))
