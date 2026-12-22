-- /qompassai/Diver/lua/project/phorge/assists.lua
-- Qompass AI Diver Phorge MCP Assists
---@module 'project.phorge.assists'
-- The panel's choices are assisted live through the config's own
-- MCP client (lua/ai/mcp): the project name is checked with the
-- crates-io server, the skill list comes from bloch, and the MCP
-- server list comes from gunsmith's registry. When a named server
-- is not in the config's declared set — the state of record on
-- 2026-12-13 for crates-io (gunsmith was declared the same day,
-- in the phorge-gaps lane) — the step degrades to local catalogue
-- data and the degradation is RETURNED as data: the panel names
-- it on screen and generation writes it into the manifest. No
-- silent fallback anywhere in this module.
--
-- The official MCP registry (registry.modelcontextprotocol.io)
-- is a third source: search_official_mcps queries it live. Its
-- responses are untrusted data — parsed as JSON, displayed as
-- text, never executed — and every failure degrades the same
-- way: items = {} plus a degraded string naming the cause.
--
-- The tools layer's contract is callback(err, result): every
-- tools.list / tools.call callback below takes the error first.
-- (The first version of this module read the first argument as
-- the result, so its primary routes could never succeed; cured
-- 2026-12-13 in the phorge-gaps lane.)
-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local fn = vim.fn

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local FRONTMATTER_LINES_MAX = 40
local ITEM_MAX = 256
local MCP_WAIT_MS = 10000
local NAME_PATTERN = '^[%w][%w%-_]*$'
local REGISTRY_CONNECT_TIMEOUT_S = 5
local REGISTRY_LIMIT_MAX = 30
local REGISTRY_PAGE_MAX = 512
local REGISTRY_TIMEOUT_S = 20
local REGISTRY_URL = 'https://registry.modelcontextprotocol.io/v0/servers'
local SCAN_ENTRIES_MAX = 1024

---@class PhorgeNameCheck
---@field detail string Human-readable evidence.
---@field status string "ok" | "taken" | "degraded"

---@class PhorgeListing
---@field degraded string|nil Degradation notice, nil on the primary route.
---@field items table[] { name = string, detail = string|nil, path = string|nil, source = string|nil, server = table|nil }

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Deliver an action to a consumer callback. MCP tool callbacks
---arrive on the client's response chain, which the native backend
---drives from a fast-event context (vim.system stdout): buffer and
---window APIs throw E5560 there, so in that context the delivery is
---deferred to the main loop; otherwise it runs at once.
---@param action fun()
local function deliver(action)
	if vim.in_fast_event() then
		vim.schedule(action)
	else
		action()
	end
end

---Names of the config's declared MCP servers (registry of record).
---@return table<string, boolean> declared name set
---@return table[] entries raw registry entries
local function declared_servers()
	local ok, registry = pcall(require, 'ai.mcp.registry')
	if not ok or type(registry) ~= 'table' or type(registry.list) ~= 'function' then
		return {}, {}
	end
	local ok_list, entries = pcall(registry.list)
	if not ok_list or type(entries) ~= 'table' then
		return {}, {}
	end
	local set = {}
	for _, entry in ipairs(entries) do
		if type(entry) == 'table' and type(entry.name) == 'string' then
			set[entry.name] = true
		end
	end
	return set, entries
end

---The official-registry metadata of one search result wrapper,
---or nil when the wrapper carries none.
---@param wrapper table
---@return table|nil meta
local function official_meta(wrapper)
	if type(wrapper) ~= 'table' or type(wrapper._meta) ~= 'table' then
		return nil
	end
	local meta = wrapper._meta['io.modelcontextprotocol.registry/official']
	if type(meta) ~= 'table' then
		return nil
	end
	return meta
end

---Map a decoded official-registry search page to listing items:
---active + latest entries only, sorted by name, capped. The
---server document rides on each item verbatim — data, never
---executed — for generation to turn into configuration.
---@param decoded table
---@return table[] items
local function map_official(decoded)
	local items = {}
	if type(decoded) ~= 'table' or type(decoded.servers) ~= 'table' then
		return items
	end
	local scanned = 0
	for _, wrapper in ipairs(decoded.servers) do
		scanned = scanned + 1
		if scanned > REGISTRY_PAGE_MAX then
			break
		end
		local meta = official_meta(wrapper)
		local server = type(wrapper) == 'table' and wrapper.server or nil
		if
			meta ~= nil
			and meta.status == 'active'
			and meta.isLatest == true
			and type(server) == 'table'
			and type(server.name) == 'string'
			and #items < ITEM_MAX
		then
			items[#items + 1] = {
				name = server.name,
				detail = type(server.description) == 'string' and server.description or nil,
				source = 'official',
				server = server,
			}
		end
	end
	table.sort(items, function(a, b)
		if a.name ~= b.name then
			return a.name < b.name
		end
		return tostring(a.server.version) < tostring(b.server.version)
	end)
	return items
end

---The name and description a SKILL.md declares in its YAML
---frontmatter (either may be nil). The read is bounded to the
---frontmatter block; the values are data — the panel's relevance
---signal reads them, nothing here executes or loads the skill.
---@param path string
---@return string|nil name, string|nil description
local function frontmatter_fields(path)
	if type(fn.readfile) ~= 'function' then
		return nil, nil
	end
	local ok, lines = pcall(fn.readfile, path, '', FRONTMATTER_LINES_MAX)
	if not ok or type(lines) ~= 'table' or type(lines[1]) ~= 'string' then
		return nil, nil
	end
	if lines[1]:match('^%-%-%-') == nil then
		return nil, nil
	end
	local name, description = nil, nil
	for index = 2, #lines do
		local line = lines[index]
		if type(line) ~= 'string' or line:match('^%-%-%-') ~= nil then
			break
		end
		if name == nil then
			name = line:match('^name:%s*(.-)%s*$')
		end
		if description == nil then
			description = line:match('^description:%s*(.-)%s*$')
		end
	end
	local function unquote(value)
		if type(value) ~= 'string' then
			return nil
		end
		local quoted = value:match('^"(.*)"$') or value:match("^'(.*)'$")
		return quoted or value
	end
	return unquote(name), unquote(description)
end

---Scan local skill directories for SKILL.md skills (the fallback
---catalogue). A skill's name is its frontmatter name, else its
---directory name; its frontmatter description rides along as the
---item's detail (the relevance signal).
---@param dirs string[]
---@return table[] items { name, detail, path }
local function scan_skills(dirs)
	local items = {}
	local seen = {}
	for _, dir in ipairs(dirs) do
		if fn.isdirectory(dir) == 1 then
			local handle = vim.uv.fs_scandir(dir)
			local scanned = 0
			while handle ~= nil and scanned < SCAN_ENTRIES_MAX do
				local name = vim.uv.fs_scandir_next(handle)
				if name == nil then
					break
				end
				scanned = scanned + 1
				-- isdirectory follows symlinks: linked skills count.
				if not seen[name] and fn.isdirectory(dir .. '/' .. name) == 1 then
					local skill_file = dir .. '/' .. name .. '/SKILL.md'
					if fn.filereadable(skill_file) == 1 then
						seen[name] = true
						local fm_name, fm_description = frontmatter_fields(skill_file)
						items[#items + 1] = {
							detail = fm_description,
							name = fm_name or name,
							path = dir .. '/' .. name,
						}
					end
				end
			end
		end
	end
	table.sort(items, function(a, b)
		return a.name < b.name
	end)
	return items
end

---The text payload of an MCP tools/call result: the content
---array's text items concatenated, or a plain .text field when a
---server returns one.
---@param result table?
---@return string
local function result_text(result)
	if type(result) ~= 'table' then
		return ''
	end
	if type(result.text) == 'string' then
		return result.text
	end
	local parts = {}
	if type(result.content) == 'table' then
		for _, item in ipairs(result.content) do
			if type(item) == 'table' and item.type == 'text' and type(item.text) == 'string' then
				parts[#parts + 1] = item.text
			end
		end
	end
	return table.concat(parts, '\n')
end

---Percent-encode one query value (the RFC 3986 unreserved set
---is kept verbatim).
---@param text string
---@return string encoded
local function url_encode(text)
	return (text:gsub('[^%w%-._~]', function(char)
		return ('%%%02X'):format(char:byte())
	end))
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Check a project name. Primary route: the crates-io MCP server
---(absent from the declared set at the time of writing, so the
---degraded route is the expected one): a local collision check —
---an existing directory of the same name under either lane root
---is a hard "taken"; the crates.io availability itself is then
---reported as unchecked, never as passed.
---@param name string
---@param lane_roots string[] Directories a new repo would live under.
---@param callback fun(result: PhorgeNameCheck)
function M.check_name(name, lane_roots, callback)
	assert(type(callback) == 'function', 'callback must be a function')
	if type(name) ~= 'string' or name:match(NAME_PATTERN) == nil then
		callback({ status = 'taken', detail = 'name must be word characters, dashes, underscores' })
		return
	end
	local declared = declared_servers()
	if declared['crates-io'] ~= true then
		for _, root in ipairs(lane_roots) do
			if fn.isdirectory(root .. '/' .. name) == 1 then
				callback({ status = 'taken', detail = 'already exists: ' .. root .. '/' .. name })
				return
			end
		end
		callback({
			status = 'degraded',
			detail = 'crates-io MCP not in the declared set; local collision check passed, '
				.. 'crates.io availability unchecked',
		})
		return
	end
	-- The crates-io server is declared: ask it (tool chosen by name).
	local ok_tools, tools = pcall(require, 'ai.mcp.tools')
	if not ok_tools then
		callback({ status = 'degraded', detail = 'MCP tools module unavailable' })
		return
	end
	local settled = false
	local function settle(action)
		if settled then
			return
		end
		settled = true
		deliver(action)
	end
	local function degrade(reason)
		settle(function()
			callback({ status = 'degraded', detail = reason })
		end)
	end
	vim.defer_fn(function()
		degrade('crates-io did not answer within ' .. MCP_WAIT_MS .. ' ms')
	end, MCP_WAIT_MS)
	tools.list('crates-io', function(err, list)
		if err ~= nil then
			degrade('crates-io list failed: ' .. tostring(err))
			return
		end
		local tool_name = nil
		if type(list) == 'table' then
			for _, tool in ipairs(list) do
				local candidate = type(tool) == 'table' and tool.name or nil
				if candidate ~= nil and candidate:find('crate', 1, true) ~= nil then
					tool_name = candidate
					break
				end
			end
		end
		if tool_name == nil then
			degrade('crates-io server listed no crate tool')
			return
		end
		tools.call('crates-io', tool_name, { name = name }, function(call_err, result)
			if call_err ~= nil then
				degrade('crates-io call failed: ' .. tostring(call_err))
				return
			end
			local text = result_text(result)
			settle(function()
				if text:find('404', 1, true) ~= nil or text:find('not found', 1, true) ~= nil then
					callback({ status = 'ok', detail = 'crates.io: no crate named ' .. name })
				else
					callback({ status = 'taken', detail = 'crates.io: a crate named ' .. name .. ' exists' })
				end
			end)
		end)
	end)
end

---The MCP servers a new project may wire in. Primary route:
---gunsmith's registry — its fleet_census tool calls the roll of
---fleet members (declared 2026-12-13 in the phorge-gaps lane);
---degraded route: the config's own declared set, named as such.
---@param callback fun(result: PhorgeListing)
function M.list_mcps(callback)
	assert(type(callback) == 'function', 'callback must be a function')
	local declared, entries = declared_servers()
	local local_items = {}
	for _, entry in ipairs(entries) do
		if type(entry) == 'table' and type(entry.name) == 'string' then
			local_items[#local_items + 1] = { name = entry.name, detail = entry.command, source = 'fleet' }
		end
	end
	table.sort(local_items, function(a, b)
		return a.name < b.name
	end)
	while #local_items > ITEM_MAX do
		local_items[#local_items] = nil
	end
	if declared['gunsmith'] ~= true then
		callback({
			items = local_items,
			degraded = 'gunsmith registry not in the declared set; listing the local declared set',
		})
		return
	end
	local ok_tools, tools = pcall(require, 'ai.mcp.tools')
	if not ok_tools then
		callback({
			items = local_items,
			degraded = 'MCP tools module unavailable; listing the local declared set',
		})
		return
	end
	local settled = false
	local function settle(action)
		if settled then
			return
		end
		settled = true
		deliver(action)
	end
	local function degrade(reason)
		settle(function()
			callback({ items = local_items, degraded = reason })
		end)
	end
	vim.defer_fn(function()
		degrade('gunsmith did not answer within ' .. MCP_WAIT_MS .. ' ms; listing the local declared set')
	end, MCP_WAIT_MS)
	tools.list('gunsmith', function(err, list)
		if err ~= nil then
			degrade('gunsmith list failed: ' .. tostring(err) .. '; listing the local declared set')
			return
		end
		local tool_name = nil
		if type(list) == 'table' then
			for _, tool in ipairs(list) do
				if type(tool) == 'table' and tool.name == 'fleet_census' then
					tool_name = tool.name
					break
				end
			end
		end
		if tool_name == nil then
			degrade('gunsmith listed no fleet_census tool; listing the local declared set')
			return
		end
		tools.call('gunsmith', tool_name, {}, function(call_err, result)
			if call_err ~= nil then
				degrade('gunsmith census failed: ' .. tostring(call_err) .. '; listing the local declared set')
				return
			end
			local ok_json, census = pcall(vim.json.decode, result_text(result))
			local items = {}
			if ok_json and type(census) == 'table' and type(census.detail) == 'table' then
				for _, member in ipairs(census.detail) do
					if type(member) == 'table' and type(member.name) == 'string' and #items < ITEM_MAX then
						items[#items + 1] = {
							name = member.name,
							detail = type(member.install_state) == 'string' and member.install_state or nil,
							source = 'fleet',
						}
					end
				end
			end
			if #items == 0 then
				degrade('gunsmith census returned nothing parseable; listing the local declared set')
				return
			end
			table.sort(items, function(a, b)
				return a.name < b.name
			end)
			settle(function()
				callback({ items = items, degraded = nil })
			end)
		end)
	end)
end

---The skills a new project may link in. Primary route: bloch
---(declared); the call lists bloch's tools and uses the first
---skill-named one. Degraded route: a scan of the local skill
---directories of record, named as such.
---@param skill_dirs string[]
---@param callback fun(result: PhorgeListing)
function M.list_skills(skill_dirs, callback)
	assert(type(callback) == 'function', 'callback must be a function')
	local declared = declared_servers()
	local function degrade(reason)
		deliver(function()
			callback({ items = scan_skills(skill_dirs), degraded = reason })
		end)
	end
	if declared['bloch'] ~= true then
		degrade('bloch not in the declared set; listing local skill directories')
		return
	end
	local ok_tools, tools = pcall(require, 'ai.mcp.tools')
	if not ok_tools then
		degrade('MCP tools module unavailable; listing local skill directories')
		return
	end
	-- Watchdog: a cold-starting server can leave tools.list
	-- unanswered indefinitely (observed 2026-12-13); the step
	-- degrades on a named bound instead of hanging the panel.
	local settled = false
	local function settle(action)
		if settled then
			return
		end
		settled = true
		deliver(action)
	end
	vim.defer_fn(function()
		settle(function()
			degrade('bloch did not answer within ' .. MCP_WAIT_MS .. ' ms; listing local directories')
		end)
	end, MCP_WAIT_MS)
	tools.list('bloch', function(err, list)
		if err ~= nil then
			settle(function()
				degrade('bloch list failed: ' .. tostring(err) .. '; listing local skill directories')
			end)
			return
		end
		local tool_name = nil
		if type(list) == 'table' then
			for _, tool in ipairs(list) do
				local candidate = type(tool) == 'table' and tool.name or nil
				if candidate ~= nil and candidate:find('skill', 1, true) ~= nil then
					tool_name = candidate
					break
				end
			end
		end
		if tool_name == nil then
			settle(function()
				degrade('bloch listed no skill tool; listing local skill directories')
			end)
			return
		end
		tools.call('bloch', tool_name, {}, function(call_err, result)
			if call_err ~= nil then
				settle(function()
					degrade('bloch skill call failed: ' .. tostring(call_err) .. '; listing local directories')
				end)
				return
			end
			local items = {}
			local text = result_text(result)
			for name in text:gmatch('[%w][%w%-_]+') do
				if #items < ITEM_MAX then
					items[#items + 1] = { name = name }
				end
			end
			if #items == 0 then
				settle(function()
					degrade('bloch skill tool returned nothing parseable; listing local directories')
				end)
				return
			end
			settle(function()
				callback({ items = items, degraded = nil })
			end)
		end)
	end)
end


---Search the official MCP registry live. The response is
---untrusted data: parsed as JSON and mapped to listing items;
---nothing in it is executed or evaluated. Every failure —
---network, non-200, malformed JSON, an empty page — returns
---items = {} plus a degraded string naming the cause. An empty
---query never fires a request.
---@param query string
---@param callback fun(result: PhorgeListing)
function M.search_official_mcps(query, callback)
	assert(type(callback) == 'function', 'callback must be a function')
	if type(query) ~= 'string' or query:match('^%s*$') ~= nil then
		callback({ items = {}, degraded = 'official registry search needs a query' })
		return
	end
	local trimmed = query:match('^%s*(.-)%s*$')
	local url = REGISTRY_URL .. '?search=' .. url_encode(trimmed) .. '&limit=' .. REGISTRY_LIMIT_MAX
	local settled = false
	local function settle(action)
		if settled then
			return
		end
		settled = true
		deliver(action)
	end
	local function degrade(reason)
		settle(function()
			callback({ items = {}, degraded = reason })
		end)
	end
	local argv = {
		'curl',
		'-sS',
		'--connect-timeout',
		tostring(REGISTRY_CONNECT_TIMEOUT_S),
		'--max-time',
		tostring(REGISTRY_TIMEOUT_S),
		'--write-out',
		'\n%{http_code}',
		url,
	}
	local ok_system, system_err = pcall(vim.system, argv, { text = true }, function(result)
		if type(result) ~= 'table' then
			degrade('official registry request returned no result')
			return
		end
		if result.code ~= 0 then
			local stderr = type(result.stderr) == 'string' and result.stderr:gsub('%s+$', '') or ''
			degrade('official registry request failed (curl rc ' .. tostring(result.code) .. '): ' .. stderr)
			return
		end
		local stdout = type(result.stdout) == 'string' and result.stdout or ''
		local body, status = stdout:match('^(.*)\n(%d%d%d)$')
		if body == nil then
			degrade('official registry response carried no HTTP status')
			return
		end
		if status ~= '200' then
			degrade('official registry answered HTTP ' .. status)
			return
		end
		local ok_json, decoded = pcall(vim.json.decode, body)
		if not ok_json or type(decoded) ~= 'table' or type(decoded.servers) ~= 'table' then
			degrade('official registry returned malformed JSON')
			return
		end
		local items = map_official(decoded)
		if #items == 0 then
			degrade('official registry returned no active latest servers for "' .. trimmed .. '"')
			return
		end
		settle(function()
			callback({ items = items, degraded = nil })
		end)
	end)
	if not ok_system then
		degrade('official registry search unavailable: ' .. tostring(system_err))
	end
end

return M
