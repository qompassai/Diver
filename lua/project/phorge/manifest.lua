-- /qompassai/Diver/lua/project/phorge/manifest.lua
-- Qompass AI Diver Phorge Manifest
---@module 'project.phorge.manifest'
-- The generated-from manifest (.agents/phorge.toml): a small,
-- deterministic TOML subset — string scalars and string arrays
-- under named sections, keys sorted, sections in a fixed order.
-- The writer emits exactly the subset the parser reads, so a
-- manifest round-trips byte-for-byte through parse + write.
-- The 'writing' section carries a built-in writing kind's
-- record (see project.phorge.writing); cell manifests omit it.
-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local ARRAY_ITEMS_MAX = 128
local LINE_MAX = 512
local SECTION_ORDER = { 'cell', 'choices', 'writing', 'keymaps', 'skills', 'mcps', 'degradations' }

---Trim surrounding whitespace (local: keeps this data module
---loadable under the busted suite's minimal vim stub).
---@param text string
---@return string trimmed
local function trim(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Escape one string for a TOML basic string.
---@param value string
---@return string
local function escape(value)
	local out = value:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\t', '\\t')
	return out
end

---Format one value (string or string array) as TOML.
---@param value string|string[]
---@return string
local function format_value(value)
	if type(value) == 'table' then
		local parts = {}
		for _, item in ipairs(value) do
			parts[#parts + 1] = '"' .. escape(item) .. '"'
		end
		return '[' .. table.concat(parts, ', ') .. ']'
	end
	return '"' .. escape(tostring(value)) .. '"'
end

---Parse one TOML basic string starting at a quote.
---@param text string The remainder after "= ".
---@return string|nil value, integer|string consumed_or_error
local function parse_string(text)
	if text:sub(1, 1) ~= '"' then
		return nil, 'expected a quoted string'
	end
	local out = {}
	local i = 2
	while i <= #text do
		local char = text:sub(i, i)
		if char == '"' then
			return table.concat(out), i + 1
		elseif char == '\\' then
			local nxt = text:sub(i + 1, i + 1)
			if nxt == 'n' then
				out[#out + 1] = '\n'
			elseif nxt == 't' then
				out[#out + 1] = '\t'
			elseif nxt == '"' then
				out[#out + 1] = '"'
			elseif nxt == '\\' then
				out[#out + 1] = '\\'
			else
				return nil, 'unsupported escape: \\' .. nxt
			end
			i = i + 2
		else
			out[#out + 1] = char
			i = i + 1
		end
	end
	return nil, 'unterminated string'
end

---Parse one value (string or single-line string array).
---@param text string
---@return string|string[]|nil value, integer|string|nil error_or_consumed
local function parse_value(text)
	if text:sub(1, 1) == '[' then
		if text:sub(-1) ~= ']' then
			return nil, 'unterminated array'
		end
		local inner = trim(text:sub(2, -2))
		local out = {}
		if inner == '' then
			return out, nil
		end
		local rest = inner
		while rest ~= '' do
			local value, consumed = parse_string(rest)
			if value == nil then
				return nil, consumed
			end
			assert(type(consumed) == 'number', 'a parsed string must report its length')
			out[#out + 1] = value
			assert(#out <= ARRAY_ITEMS_MAX, 'manifest array exceeds bound')
			rest = trim(rest:sub(consumed))
			if rest:sub(1, 1) == ',' then
				rest = trim(rest:sub(2))
			elseif rest ~= '' then
				return nil, 'expected a comma in array'
			end
		end
		return out, nil
	end
	local value, consumed = parse_string(text)
	if value == nil then
		return nil, consumed
	end
	return value, nil
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Parse manifest text into a table { section = { key = value } },
---with the top-level "version" scalar under section "".
---@param text string
---@return table|nil manifest, string|nil error
function M.parse(text)
	assert(type(text) == 'string', 'manifest text must be a string')
	local root = {}
	local section = ''
	root[section] = {}
	local line_count = 0
	for line in (text .. '\n'):gmatch('([^\n]*)\n') do
		line_count = line_count + 1
		assert(line_count <= LINE_MAX, 'manifest exceeds line bound')
		local trimmed = trim(line)
		if trimmed ~= '' and trimmed:sub(1, 1) ~= '#' then
			local name = trimmed:match('^%[([%w_%-]+)%]$')
			if name ~= nil then
				section = name
				root[section] = root[section] or {}
			else
				local key, rest = trimmed:match('^([%w_%-]+)%s*=%s*(.+)$')
				if key == nil then
					return nil, 'unparseable manifest line: ' .. trimmed
				end
				local value, err = parse_value(rest)
				if value == nil then
					return nil, tostring(err)
				end
				root[section][key] = value
			end
		end
	end
	return root, nil
end

---Serialize a manifest table deterministically.
---@param data table { version = string, [section] = { key = value } }
---@return string text
function M.write(data)
	assert(type(data) == 'table', 'manifest data must be a table')
	local lines = { '# Generated by diver Phorge — the record of how this repo was made.' }
	lines[#lines + 1] = 'version = ' .. format_value(data.version or '1')
	for _, section in ipairs(SECTION_ORDER) do
		local body = data[section]
		if type(body) == 'table' then
			lines[#lines + 1] = ''
			lines[#lines + 1] = '[' .. section .. ']'
			local keys = {}
			for key in pairs(body) do
				keys[#keys + 1] = key
			end
			table.sort(keys)
			for _, key in ipairs(keys) do
				lines[#lines + 1] = key .. ' = ' .. format_value(body[key])
			end
		end
	end
	return table.concat(lines, '\n') .. '\n'
end

return M
