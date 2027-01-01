-- /qompassai/Diver/lua/config/mappings/navmap.lua
-- Qompass AI Diver Config Mappings Navmap
-- Navigation owns leader n*, quickfix q*, location lists l*; LSP actions are buffer-local.
---@module 'config.mappings.navmap'
local api = vim.api
local fn = vim.fn
local core = require('config.mappings._core')
local qf = require('config.core.qf')
local M = {}
local OWNER = 'navmap'
local modules = {}
---@type table<string, NativeMapping[]>
local list_defs = { loc = {}, qf = {} }

local function invoke(module, method, ...)
	local args = { n = select('#', ...), ... }
	return function()
		local target = modules[module]
		if target and type(target[method]) == 'function' then
			return target[method](unpack(args, 1, args.n))
		end
		core.notify(module .. '.' .. method .. ' is unavailable')
	end
end

local function structure()
	local items = {}
	for _, spec in ipairs({
		{ 'class.outer', 'Class', 'textobjects' },
		{ 'function.outer', 'Function', 'textobjects' },
		{ 'conditional.outer', 'Conditional', 'textobjects' },
		{ 'loop.outer', 'Loop', 'textobjects' },
		{ 'fold', 'Fold', 'folds' },
	}) do
		for _, direction in ipairs({ { true, 'Next' }, { false, 'Previous' } }) do
			items[#items + 1] = {
				label = direction[2] .. ' ' .. spec[2],
				run = function()
					local ok, err = require('config.core.tree').jump(spec[1], direction[1], false, spec[3])
					if not ok then
						core.notify(err)
					end
				end,
			}
		end
	end
	core.select(api.nvim_get_current_buf(), items, 'Tree-sitter captures:')
end

---List availability: the q*/l* maps belong on buffers that can produce
---list entries, and on every buffer while the relevant list is populated.

---@param bufnr integer
---@return boolean
local function lsp_attached(bufnr)
	return #vim.lsp.get_clients({ bufnr = bufnr }) > 0
end

---Query a subsystem's own per-filetype registry (linters, formatters)
---exactly the way that subsystem queries it: presence for the filetype.
---@param module string
---@param field string
---@param bufnr integer
---@return boolean
local function registry_configured(module, field, bufnr)
	local ok, registry = pcall(require, module)
	if not ok or type(registry) ~= 'table' or type(registry[field]) ~= 'table' then
		return false
	end
	local configured = registry[field][vim.bo[bufnr].filetype]
	return type(configured) == 'table' and #configured > 0
end

---@param bufnr integer
---@return boolean
local function scip_indexed(bufnr)
	local ok_root, scip_root = pcall(require, 'dev.scip.root')
	local ok_config, scip_config = pcall(require, 'dev.scip.config')
	if not ok_root or not ok_config then
		return false
	end
	local found, root = pcall(scip_root.find, bufnr)
	if not found or root == nil then
		return false
	end
	local resolved, path = pcall(scip_config.index_path, root)
	if not resolved or type(path) ~= 'string' then
		return false
	end
	local stat = (vim.uv or vim.loop).fs_stat(path)
	return stat ~= nil and stat.type == 'file'
end

---DAP configurations register lazily (dap.load_filetype), so this leg
---reads the dap registry as it stands: a filetype counts once a dap
---module has registered configurations for it.
---@param bufnr integer
---@return boolean
local function dap_configured(bufnr)
	local ok, dap = pcall(require, 'config.core.dap')
	if not ok or type(dap) ~= 'table' or type(dap.registry) ~= 'function' then
		return false
	end
	local read, registry = pcall(dap.registry)
	if not read or type(registry) ~= 'table' or type(registry.configurations) ~= 'table' then
		return false
	end
	local configured = registry.configurations[vim.bo[bufnr].filetype]
	return type(configured) == 'table' and #configured > 0
end

---@param bufnr integer
---@return boolean
local function producer(bufnr)
	return lsp_attached(bufnr)
		or registry_configured('config.core.linters', 'linters_by_ft', bufnr)
		or registry_configured('config.core.formatters', 'formatters_by_ft', bufnr)
		or scip_indexed(bufnr)
		or dap_configured(bufnr)
end

---@param bufnr integer
---@param kind 'qf'|'loc'
---@return boolean
local function list_available(bufnr, kind)
	if producer(bufnr) then
		return true
	end
	if kind == 'qf' then
		return fn.getqflist({ size = 0 }).size > 0
	end
	for _, win in ipairs(fn.win_findbuf(bufnr)) do
		if #fn.getloclist(win) > 0 then
			return true
		end
	end
	return false
end

local function attach(bufnr)
	local maps = {}
	if core.source(bufnr) then
		if core.supports(bufnr, 'textDocument/documentSymbol') then
			maps[#maps + 1] = {
				lhs = '<LocalLeader>nd',
				rhs = invoke('fzf', 'document_symbols'),
				desc = 'Document symbols',
			}
		end
		if core.supports(bufnr, 'workspace/symbol') then
			maps[#maps + 1] = {
				lhs = '<LocalLeader>nw',
				rhs = invoke('fzf', 'workspace_symbols'),
				desc = 'Workspace symbols',
			}
		end
		if core.supports(bufnr, 'textDocument/codeAction') then
			maps[#maps + 1] = {
				lhs = '<LocalLeader>nr',
				mode = { 'n', 'x' },
				rhs = function()
					vim.lsp.buf.code_action({
						context = { only = { 'refactor' }, diagnostics = {} },
					})
				end,
				desc = 'Filetype LSP refactor actions',
			}
		end
		local parser = vim.treesitter.get_parser(bufnr, nil, { error = false })
		if parser then
			maps[#maps + 1] = {
				lhs = '<LocalLeader>nt',
				rhs = structure,
				desc = 'Tree-sitter capture navigation',
			}
		end
	elseif vim.bo[bufnr].filetype == 'qf' then
		maps = {
			{
				lhs = 'dd',
				rhs = function()
					local row = api.nvim_win_get_cursor(0)[1]
					local ok, err = qf.remove(nil, row, math.min(row + vim.v.count1 - 1, api.nvim_buf_line_count(0)))
					if not ok then
						core.notify(err)
					end
				end,
				desc = 'Remove quickfix entries into history',
			},
			{
				lhs = 'd',
				mode = 'x',
				rhs = function()
					local first, last = vim.fn.line('v'), vim.fn.line('.')
					local ok, err = qf.remove(nil, math.min(first, last), math.max(first, last))
					if not ok then
						core.notify(err)
					end
					api.nvim_feedkeys(api.nvim_replace_termcodes('<Esc>', true, false, true), 'n', false)
				end,
				desc = 'Remove selected quickfix entries into history',
			},
			{
				lhs = 'p',
				rhs = function()
					qf.preview(nil, vim.fn.line('.'))
				end,
				desc = 'Preview quickfix entry',
			},
			{
				lhs = 'q',
				rhs = function()
					qf.run('close')
				end,
				desc = 'Close this list',
			},
		}
	end
	for _, kind in ipairs({ 'loc', 'qf' }) do
		if list_available(bufnr, kind) then
			for _, definition in ipairs(list_defs[kind]) do
				maps[#maps + 1] = definition
			end
		end
	end
	core.install(OWNER, bufnr, maps)
end

function M.setup(opts)
	opts = opts or {}
	assert(type(opts) == 'table')
	M.teardown()
	for _, name in ipairs({ 'fzf', 'nt', 'ripgrep', 'searxng' }) do
		modules[name] = require('config.nav.' .. name)
	end
	local ok, err = modules.fzf.setup(opts.fzf)
	assert(ok, err)
	modules.nt.setup(opts.nt)
	modules.searxng.setup(opts.searxng)
	qf.setup()
	local maps = {
		{ lhs = '<leader>nb', rhs = invoke('fzf', 'buffers'), desc = 'Find buffer' },
		{ lhs = '<leader>nc', rhs = invoke('fzf', 'commands'), desc = 'Find command' },
		{ lhs = '<leader>ne', rhs = invoke('nt', 'toggle'), desc = 'Toggle native explorer' },
		{ lhs = '<leader>nf', rhs = invoke('fzf', 'files'), desc = 'Find file' },
		{ lhs = '<leader>ng', rhs = invoke('ripgrep', 'search'), desc = 'Ripgrep to quickfix' },
		{ lhs = '<leader>nh', rhs = invoke('fzf', 'help_tags'), desc = 'Find help tag' },
		{ lhs = '<leader>ni', rhs = invoke('fzf', 'git_status'), desc = 'Find Git changed file' },
		{
			lhs = '<leader>nl',
			rhs = invoke('ripgrep', 'search', nil, { kind = 'loc' }),
			desc = 'Ripgrep to location list',
		},
		{ lhs = '<leader>nm', rhs = invoke('fzf', 'marks'), desc = 'Find mark' },
		{ lhs = '<leader>np', rhs = invoke('fzf', 'projects'), desc = 'Find project' },
		{ lhs = '<leader>nr', rhs = invoke('searxng', 'results'), desc = 'Reopen SearXNG results' },
		{ lhs = '<leader>ns', rhs = invoke('searxng', 'search'), desc = 'Search SearXNG' },
		{ lhs = '<leader>nu', rhs = invoke('searxng', 'next_page'), desc = 'Next SearXNG page' },
		{ lhs = '<leader>nw', rhs = invoke('ripgrep', 'word'), desc = 'Ripgrep cursor word' },
		{
			lhs = '<leader>nx',
			rhs = function()
				modules.fzf.cancel()
				modules.ripgrep.cancel()
				modules.searxng.cancel()
				modules.nt.cancel_operations()
			end,
			desc = 'Cancel navigation work',
		},
		{ lhs = '<leader>nz', rhs = invoke('fzf', 'zoxide_projects'), desc = 'Find frecent directory' },
		{ lhs = '<leader>nZ', rhs = invoke('fzf', 'zoxide_explorer'), desc = 'Explorer at frecent directory' },
	}
	for _, kind in ipairs({ 'loc', 'qf' }) do
		local prefix = kind == 'loc' and 'l' or 'q'
		local definitions = {}
		for _, entry in ipairs(qf.entries) do
			definitions[#definitions + 1] = {
				lhs = '<leader>' .. prefix .. entry[1],
				rhs = function()
					qf.run(entry[2], kind)
				end,
				desc = (kind == 'loc' and 'Location list: ' or 'Quickfix: ') .. entry[3],
			}
		end
		list_defs[kind] = definitions
	end
	core.watch(OWNER, attach)
	-- List commands (:make, :grep, :cexpr, ...) can change list
	-- availability for every open buffer at once; refresh them all.
	-- setqflist()/setloclist() fire no autocmd, so direct list writes
	-- are picked up at the next BufEnter or list command instead.
	local refresh_group = api.nvim_create_augroup('NavmapListRefresh', { clear = true })
	api.nvim_create_autocmd('QuickfixCmdPost', {
		group = refresh_group,
		callback = function()
			local buffers = api.nvim_list_bufs()
			for index = 1, math.min(#buffers, 4096) do
				local bufnr = buffers[index]
				if core.usable(bufnr) then
					local ok, err = pcall(attach, bufnr)
					if not ok then
						core.notify(OWNER .. ': ' .. tostring(err), vim.log.levels.ERROR)
					end
				end
			end
		end,
	})
	-- :ScipIndex is created by scip.setup(); run setup lazily on first use
	-- so this mapping is always installed and safe to press.
	maps[#maps + 1] = {
		lhs = '<leader>nz',
		rhs = function()
			require('dev.scip').setup()
			core.command('ScipIndex')()
		end,
		desc = 'Generate SCIP index for project',
	}
	core.install(OWNER, 0, maps)
end

function M.teardown()
	core.teardown(OWNER)
	pcall(api.nvim_del_augroup_by_name, 'NavmapListRefresh')
	for _, name in ipairs({ 'fzf', 'ripgrep', 'searxng' }) do
		if modules[name] then
			modules[name].cancel()
		end
	end
	if modules.nt then
		modules.nt.cancel_operations()
	end
end
M.setup_navmap = M.setup
return M
