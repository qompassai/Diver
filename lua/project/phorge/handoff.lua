-- /qompassai/Diver/lua/project/phorge/handoff.lua
-- Qompass AI Diver Phorge Phlow Handoff
---@module 'project.phorge.handoff'
-- Pick one entry from the wannier catalogue of record and hand the
-- selection to Phlow, the estate's agent runtime, as a bounded
-- phlow_run task. The catalogue is the installed wannier store
-- (catalogue.yml under the wannier data home): every entry, every
-- family — the full roll the `wannier` CLI and `wannier serve`
-- operate on, not the panel's template-cell subset. Selection uses
-- the config's own picker idiom (config.nav.fzf's fzf_pick,
-- vim.ui.select as the fallback — the research.picker pattern).
--
-- The handoff goes through the config's own MCP client
-- (ai.mcp.tools, the assists.lua pattern): phlow is a declared
-- server and phlow_run is its write-class tool, so the tools
-- layer's confirmation gate applies exactly as designed — this
-- module never bypasses it. The task text carries the selection's
-- full identity (cell path, pinned ref, source, freeze) and the
-- operator-chosen target directory; what Phlow does inside its
-- own runtime is Phlow's contract, reported back through the call.
-- There is no tighter seam to pretend at: phlow serves no
-- instantiate-a-template tool, and the ai.phlow socket API has no
-- endpoint in Phlow 1.0.0 (named in phlow.lua).
--
-- Degradation is named, never silent (the assists.lua law): phlow
-- undeclared, the tools module unavailable, phlow_run not served,
-- a refused confirmation, a call error, a client-side timeout —
-- each lands as one notify naming the cause, and nothing is
-- generated locally in its place. The local route stays
-- :PhorgeNew, and the message says so.
-- SPDX-License-Identifier: Apache-2.0
local catalogue = require('project.phorge.catalogue')
local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local api = vim.api
local fn = vim.fn

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local CATALOGUE_LINES_MAX = 8192
local RESULT_TEXT_MAX = 4000
local SERVER_NAME = 'phlow'
local TOOL_NAME = 'phlow_run'

---@class PhorgeHandoffConfig
---@field catalogue_file string Absolute path of the wannier store catalogue.
---@field wannier_dir string Absolute path of the wannier mirror.

---@class PhorgeCatalogueStoreEntry
---@field family string|nil
---@field freeze string|nil
---@field path string
---@field ref string|nil
---@field source string|nil

---Live configuration. Set by setup(); the defaults resolve the
---wannier store under the XDG data home.
---@type PhorgeHandoffConfig|nil
local config = nil
local setup_done = false

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Deliver an action to the main loop when in a fast-event context
---(MCP callbacks ride the client's response chain, where buffer
---and window APIs throw E5560 — the assists.lua pattern).
---@param action fun()
local function deliver(action)
	if vim.in_fast_event() then
		vim.schedule(action)
	else
		action()
	end
end

---The store catalogue's path: $XDG_DATA_HOME/wannier when the
---variable is set, ~/.local/share/wannier otherwise.
---@return string path
local function default_catalogue_file()
	local xdg = vim.env.XDG_DATA_HOME
	local base = (type(xdg) == 'string' and xdg ~= '') and xdg or (fn.expand('~') .. '/.local/share')
	return base .. '/wannier/catalogue/catalogue.yml'
end

---Pick one item. Items are { label, value } pairs; the sink
---receives the chosen value, or nil when the user cancels. Uses
---the native FZF picker when available, vim.ui.select otherwise
---(the research.picker pattern, verbatim in shape).
---@param items table[] { label = string, value = any }
---@param prompt string
---@param sink fun(value: any)
local function pick(items, prompt, sink)
	local ok, fzf = pcall(require, 'config.nav.fzf')
	if ok and type(fzf) == 'table' and type(fzf.fzf_pick) == 'function' then
		fzf.fzf_pick(items, sink, { prompt = prompt })
		return
	end
	local labels = {}
	local by_label = {}
	for _, item in ipairs(items) do
		labels[#labels + 1] = item.label
		by_label[item.label] = item.value
	end
	vim.ui.select(labels, { prompt = prompt }, function(choice)
		if choice == nil then
			sink(nil)
			return
		end
		sink(by_label[choice])
	end)
end

---Trim surrounding whitespace (local: keeps the pure helpers
---loadable under the busted suite's minimal vim stub).
---@param text string
---@return string trimmed
local function trim(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---The entries a query keeps: case-insensitive plain-text
---substring match over path, family, and source. A nil or empty
---query keeps every entry, in catalogue order. The match is a
---plain find, never a Lua pattern — a query is data.
---@param entries PhorgeCatalogueStoreEntry[]
---@param query string|nil
---@return PhorgeCatalogueStoreEntry[] kept
function M.filter_entries(entries, query)
	assert(type(entries) == 'table', 'entries must be a table')
	if query == nil then
		return entries
	end
	assert(type(query) == 'string', 'query must be a string')
	local needle = trim(query):lower()
	if needle == '' then
		return entries
	end
	local out = {}
	for _, entry in ipairs(entries) do
		if type(entry) == 'table' and type(entry.path) == 'string' then
			local haystacks = { entry.path, entry.family or '', entry.source or '' }
			for _, haystack in ipairs(haystacks) do
				if haystack:lower():find(needle, 1, true) ~= nil then
					out[#out + 1] = entry
					break
				end
			end
		end
	end
	return out
end

---Hand one selected entry to Phlow as a phlow_run task. The sink
---settles exactly once with (status, detail): 'ok' with the run's
---report text, 'degraded' when the seam cannot be reached (the
---cause is the detail), 'failed' when Phlow answered with an
---error. Nothing here generates anything locally.
---@param entry PhorgeCatalogueStoreEntry
---@param target string Destination directory for the new project.
---@param sink fun(status: string, detail: string)
function M.handoff(entry, target, sink)
	assert(type(entry) == 'table' and type(entry.path) == 'string', 'entry must carry a path')
	assert(type(target) == 'string' and target ~= '', 'target must be a non-empty path')
	assert(type(sink) == 'function', 'sink must be a function')
	assert(config ~= nil, 'handoff setup must run before handoff')
	local settled = false
	local function settle(status, detail)
		if settled then
			return
		end
		settled = true
		deliver(function()
			sink(status, detail)
		end)
	end
	local function degrade(reason)
		settle('degraded', reason)
	end
	local ok_registry, registry = pcall(require, 'ai.mcp.registry')
	if not ok_registry or type(registry) ~= 'table' or type(registry.get) ~= 'function' then
		degrade('MCP registry unavailable; the selection was not handed off')
		return
	end
	local entry_ok, declared = pcall(registry.get, SERVER_NAME)
	if not entry_ok or type(declared) ~= 'table' then
		degrade('phlow is not in the declared MCP set; the selection was not handed off')
		return
	end
	local ok_tools, tools = pcall(require, 'ai.mcp.tools')
	if not ok_tools or type(tools) ~= 'table' or type(tools.call) ~= 'function' or type(tools.list) ~= 'function' then
		degrade('MCP tools module unavailable; the selection was not handed off')
		return
	end
	tools.list(SERVER_NAME, function(list_err, list)
		if list_err ~= nil then
			degrade('phlow tool list failed: ' .. tostring(list_err))
			return
		end
		local served = false
		if type(list) == 'table' then
			for _, tool in ipairs(list) do
				if type(tool) == 'table' and tool.name == TOOL_NAME then
					served = true
					break
				end
			end
		end
		if not served then
			degrade('phlow does not serve phlow_run; the selection was not handed off')
			return
		end
		local task = M.task_text(entry, target, config.wannier_dir)
		tools.call(SERVER_NAME, TOOL_NAME, { task = task }, function(call_err, result)
			if call_err ~= nil then
				settle('failed', 'phlow_run call failed: ' .. tostring(call_err))
				return
			end
			local text = trim(M.result_text(result))
			if text == '' then
				settle('ok', 'phlow accepted the run and reported no text')
				return
			end
			settle('ok', text)
		end)
	end)
end

---Load the store catalogue's entries.
---@return PhorgeCatalogueStoreEntry[]|nil entries
---@return string|nil error
function M.load_entries()
	assert(config ~= nil, 'handoff setup must run before load_entries')
	local path = config.catalogue_file
	if fn.filereadable(path) ~= 1 then
		return nil, 'wannier catalogue not readable: ' .. path
	end
	local ok, lines = pcall(fn.readfile, path, '', CATALOGUE_LINES_MAX)
	if not ok or type(lines) ~= 'table' then
		return nil, 'wannier catalogue could not be read: ' .. path
	end
	return catalogue.parse_catalogue(table.concat(lines, '\n')), nil
end

---The pick-and-handoff flow. An optional query pre-filters the
---catalogue (plain-text, see filter_entries). Cancelling any step
---is silent; every failure is one named notify.
---@param query? string
function M.open(query)
	assert(config ~= nil, 'handoff setup must run before open')
	local entries, err = M.load_entries()
	if entries == nil then
		vim.notify('Phorge: ' .. tostring(err), vim.log.levels.ERROR)
		return
	end
	local kept = M.filter_entries(entries, query)
	if #kept == 0 then
		vim.notify('Phorge: no wannier entries match ' .. vim.inspect(query), vim.log.levels.WARN)
		return
	end
	pick(M.picker_items(kept), 'Wannier template (hands off to Phlow)', function(entry)
		if entry == nil then
			return
		end
		local cwd = vim.uv.cwd() or fn.getcwd()
		vim.ui.input({ prompt = 'Target directory: ', default = M.target_default(entry, cwd) }, function(target)
			if target == nil or trim(target) == '' then
				return
			end
			M.handoff(entry, trim(target), function(status, detail)
				if status == 'ok' then
					local first_line = detail:match('^[^\n]*') or detail
					vim.notify('Phorge: Phlow run for ' .. entry.path .. ': ' .. first_line, vim.log.levels.INFO)
				elseif status == 'degraded' then
					vim.notify(
						'Phorge: ' .. detail .. ' (the local route is :PhorgeNew)',
						vim.log.levels.WARN
					)
				else
					vim.notify('Phorge: ' .. detail, vim.log.levels.ERROR)
				end
			end)
		end)
	end)
end

---Picker items for entries: one { label, value } per entry with a
---string path, sorted by path. The label carries the path, the
---family, and the source repository when recorded — the text the
---picker filters on.
---@param entries PhorgeCatalogueStoreEntry[]
---@return table[] items { label = string, value = PhorgeCatalogueStoreEntry }
function M.picker_items(entries)
	assert(type(entries) == 'table', 'entries must be a table')
	local sorted = {}
	for _, entry in ipairs(entries) do
		if type(entry) == 'table' and type(entry.path) == 'string' then
			sorted[#sorted + 1] = entry
		end
	end
	table.sort(sorted, function(a, b)
		return a.path < b.path
	end)
	local items = {}
	for _, entry in ipairs(sorted) do
		local label = entry.path
		if type(entry.family) == 'string' and entry.family ~= '' then
			label = label .. '  [' .. entry.family .. ']'
		end
		if type(entry.source) == 'string' and entry.source ~= '' then
			-- Only the pinned org/repo@sha shape shortens to a repo
			-- name; prose provenance stays out of the label (the
			-- task text carries the source verbatim either way).
			local repo = entry.source:match('^([%w%-%.]+/[%w%-%.]+)@')
			if repo ~= nil then
				label = label .. '  ' .. repo
			end
		end
		items[#items + 1] = { label = label, value = entry }
	end
	return items
end

---The text payload of an MCP tools/call result: the content
---array's text items concatenated, or a plain .text field when a
---server returns one (the assists.lua helper, kept local so this
---module carries no cross-module private dependency). Bounded to
---RESULT_TEXT_MAX bytes.
---@param result table?
---@return string text
function M.result_text(result)
	if type(result) ~= 'table' then
		return ''
	end
	if type(result.text) == 'string' then
		return result.text:sub(1, RESULT_TEXT_MAX)
	end
	local parts = {}
	if type(result.content) == 'table' then
		for _, item in ipairs(result.content) do
			if type(item) == 'table' and item.type == 'text' and type(item.text) == 'string' then
				parts[#parts + 1] = item.text
			end
		end
	end
	return table.concat(parts, '\n'):sub(1, RESULT_TEXT_MAX)
end

---The bounded phlow_run task text for one selection.
---Deterministic: the same entry, target, and mirror always build
---the same string. Unrecorded identity fields are named as such —
---never invented.
---@param entry PhorgeCatalogueStoreEntry
---@param target string Destination directory for the new project.
---@param wannier_dir string Absolute path of the wannier mirror.
---@return string task
function M.task_text(entry, target, wannier_dir)
	assert(type(entry) == 'table' and type(entry.path) == 'string', 'entry must carry a path')
	assert(type(target) == 'string' and target ~= '', 'target must be a non-empty path')
	assert(type(wannier_dir) == 'string' and wannier_dir ~= '', 'wannier_dir must be a path')
	local function field(value)
		if type(value) == 'string' and value ~= '' then
			return value
		end
		return 'not recorded'
	end
	local lines = {
		'Instantiate one wannier template as a new project.',
		'',
		'Template (from the wannier catalogue of record):',
		'- cell path: ' .. entry.path,
		'- pinned ref: ' .. field(entry.ref),
		'- source: ' .. field(entry.source),
		'- freeze (tree sha256): ' .. field(entry.freeze),
		'- family: ' .. field(entry.family),
		'',
		('The template tree lives in the wannier mirror at %s, at the cell path above,'):format(wannier_dir),
		'exactly as recorded at the pinned ref. Materialize that tree into the target',
		('directory %s, preserving the file layout below the cell root. Do not modify'):format(target),
		'the mirror. When the copy is complete, verify by listing the target tree and',
		'report the file count and the top-level entries. If the cell cannot be read',
		'at the pinned ref, stop and report that instead of substituting another',
		'version.',
	}
	return table.concat(lines, '\n')
end

---The default target for an entry: the working directory plus
---the entry path's last segment.
---@param entry PhorgeCatalogueStoreEntry
---@param cwd string
---@return string target
function M.target_default(entry, cwd)
	assert(type(entry) == 'table' and type(entry.path) == 'string', 'entry must carry a path')
	assert(type(cwd) == 'string' and cwd ~= '', 'cwd must be a non-empty path')
	local name = entry.path:match('([^/]+)$') or entry.path
	return cwd .. '/' .. name
end

---Wire the handoff: resolve configuration and register
---:PhorgePhlowNew. Idempotent; performs no I/O beyond reading
---the environment for the store path default.
---@param opts? { catalogue_file?: string, wannier_dir?: string }
function M.setup(opts)
	opts = opts or {}
	assert(type(opts) == 'table', 'opts must be a table')
	local home = fn.expand('~')
	config = {
		catalogue_file = opts.catalogue_file or default_catalogue_file(),
		wannier_dir = opts.wannier_dir or (home .. '/.GH/Qompass/wannier'),
	}
	if setup_done then
		return
	end
	setup_done = true
	api.nvim_create_user_command('PhorgePhlowNew', function(cmd_opts)
		local query = trim(cmd_opts.args or '')
		M.open(query ~= '' and query or nil)
	end, {
		nargs = '?',
		desc = 'Phorge: pick a wannier template and hand it to Phlow',
	})
end

return M
