-- /qompassai/Diver/lua/project/phorge/render.lua
-- Qompass AI Diver Phorge Mini Renderer
---@module 'project.phorge.render'
-- A bounded renderer for the exact jinja subset the wannier cells
-- use, censused mechanically over all 787 template files of the
-- template cells (2026-12-13, corrected census): {{ var }}
-- substitution, the one filter in use {{ var | replace('a', 'b') }},
-- {% if var == "literal" %} / {% if var %}, {% else %}, {% endif %},
-- and {% raw %}...{% endraw %}. Undeclared SCREAMING_CASE names are
-- the cells' maintainer-fill placeholders and pass through
-- literally; anything else outside the subset is an error, never a
-- silent pass: a cell that grows new jinja must grow this renderer
-- deliberately.
-- SPDX-License-Identifier: Apache-2.0
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local IF_DEPTH_MAX = 8
local INPUT_BYTES_MAX = 1048576
local TOKEN_MAX = 4096

---@class PhorgeToken
---@field kind string "text" | "var" | "if" | "else" | "endif" | "raw"
---@field text string|nil Literal text (text/raw tokens).
---@field var string|nil Variable name (var/if tokens).
---@field literal string|nil Comparison literal (if tokens), nil for a bare-variable condition.
---@field filter_from string|nil Replace-filter source literal (var tokens), nil without a filter.
---@field filter_to string|nil Replace-filter replacement literal (var tokens).

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Trim surrounding whitespace (local: keeps this data module
---loadable under the busted suite's minimal vim stub).
---@param text string
---@return string trimmed
local function trim(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

---Literal (non-pattern) replace of every occurrence — the jinja
---replace filter's semantics.
---@param text string
---@param from string
---@param to string
---@return string replaced
local function plain_replace(text, from, to)
	if from == '' then
		return text
	end
	local out = {}
	local pos = 1
	while true do
		local at = text:find(from, pos, true)
		if at == nil then
			out[#out + 1] = text:sub(pos)
			break
		end
		out[#out + 1] = text:sub(pos, at - 1)
		out[#out + 1] = to
		pos = at + #from
	end
	return table.concat(out)
end

---Evaluate one if condition against the variables.
---@param token PhorgeToken
---@param vars table<string, string>
---@return boolean
local function condition_holds(token, vars)
	local value = vars[token.var]
	if token.literal ~= nil then
		return value == token.literal
	end
	return value ~= nil and value ~= '' and value ~= 'false'
end

---Parse one {% ... %} tag body into a token.
---@param body string Tag body, already trimmed.
---@return PhorgeToken|nil token, string|nil error
local function parse_tag(body)
	if body == 'else' then
		return { kind = 'else' }, nil
	end
	if body == 'endif' then
		return { kind = 'endif' }, nil
	end
	local var, literal = body:match('^if%s+([%w_%.]+)%s*==%s*"([^"]*)"$')
	if var ~= nil then
		return { kind = 'if', var = var, literal = literal }, nil
	end
	local bare = body:match('^if%s+([%w_%.]+)$')
	if bare ~= nil then
		return { kind = 'if', var = bare }, nil
	end
	return nil, 'unsupported jinja tag: {% ' .. body .. ' %}'
end

---Split template text into tokens. Raw blocks become single tokens
---whose text is emitted verbatim (no substitution inside).
---@param text string
---@return PhorgeToken[]|nil tokens, string|nil error
local function tokenize(text)
	local tokens = {}
	local pos = 1
	local len = #text
	while pos <= len do
		local var_at = text:find('{{', pos, true)
		local tag_at = text:find('{%', pos, true)
		local next_at = tag_at
		if var_at ~= nil and (tag_at == nil or var_at < tag_at) then
			next_at = var_at
		end
		if next_at == nil then
			tokens[#tokens + 1] = { kind = 'text', text = text:sub(pos) }
			break
		end
		if next_at > pos then
			tokens[#tokens + 1] = { kind = 'text', text = text:sub(pos, next_at - 1) }
		end
		if next_at == var_at then
			local close = text:find('}}', next_at + 2, true)
			if close == nil then
				return nil, 'unterminated {{ }} at byte ' .. next_at
			end
			local name = trim(text:sub(next_at + 2, close - 1))
			-- The one filter the cells use (censused 2026-12-13):
			-- {{ var | replace('from', 'to') }} with literal args.
			local filtered, filter_from, filter_to = name:match("^([%w_%.]+)%s*|%s*replace%('([^']*)',%s*'([^']*)'%)$")
			if filtered ~= nil then
				tokens[#tokens + 1] = { kind = 'var', var = filtered, filter_from = filter_from, filter_to = filter_to }
			elseif name:match('^[%w_%.]+$') ~= nil then
				tokens[#tokens + 1] = { kind = 'var', var = name }
			else
				return nil, 'unsupported jinja expression: {{ ' .. name .. ' }}'
			end
			pos = close + 2
		else
			local close = text:find('%}', next_at + 2, true)
			if close == nil then
				return nil, 'unterminated {% %} at byte ' .. next_at
			end
			local body = trim(text:sub(next_at + 2, close - 1))
			if body == 'raw' then
				local raw_close = text:find('{% endraw %}', close + 2, true)
				if raw_close == nil then
					return nil, 'unterminated {% raw %} at byte ' .. next_at
				end
				tokens[#tokens + 1] = { kind = 'raw', text = text:sub(close + 2, raw_close - 1) }
				pos = raw_close + #'{% endraw %}'
			else
				local token, err = parse_tag(body)
				if token == nil then
					return nil, err
				end
				tokens[#tokens + 1] = token
				pos = close + 2
			end
		end
		assert(#tokens <= TOKEN_MAX, 'template exceeds token bound')
	end
	return tokens, nil
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Render one template string with the given variables.
---@param text string Template source (a .jinja file's content).
---@param vars table<string, string> Variable values; every
---{{ var }} and every if condition variable must resolve — a
---missing variable is an error, not an empty string.
---@return string|nil rendered, string|nil error
function M.render(text, vars)
	assert(type(text) == 'string', 'template text must be a string')
	assert(type(vars) == 'table', 'vars must be a table')
	if #text > INPUT_BYTES_MAX then
		return nil, 'template exceeds input bound'
	end
	local tokens, err = tokenize(text)
	if tokens == nil then
		return nil, err
	end
	local out = {}
	---Stack frames: { parent_active = boolean, active = boolean,
	---seen_true = boolean } — one per open if.
	local stack = {}
	local function emitting()
		if #stack == 0 then
			return true
		end
		return stack[#stack].active
	end
	for _, token in ipairs(tokens) do
		if token.kind == 'text' or token.kind == 'raw' then
			if emitting() then
				out[#out + 1] = token.text
			end
		elseif token.kind == 'var' then
			if emitting() then
				local value = vars[token.var]
				if value == nil then
					-- SCREAMING_CASE names are the cells' own
					-- maintainer-fill placeholders (OWNER, REPO,
					-- VERSIONS_INCLUDED in one README, whose own
					-- prose tells the maintainer to fill or remove
					-- them): they pass through literally. A missing
					-- snake_case variable is a contract break: error.
					if token.var:match('^[A-Z][A-Z0-9_]*$') ~= nil then
						out[#out + 1] = '{{' .. token.var .. '}}'
					else
						return nil, 'missing template variable: ' .. token.var
					end
				elseif token.filter_from ~= nil then
					out[#out + 1] = plain_replace(value, token.filter_from, token.filter_to)
				else
					out[#out + 1] = value
				end
			end
		elseif token.kind == 'if' then
			if #stack >= IF_DEPTH_MAX then
				return nil, 'jinja if nesting exceeds bound'
			end
			local parent_active = emitting()
			local holds = condition_holds(token, vars)
			stack[#stack + 1] = {
				parent_active = parent_active,
				active = parent_active and holds,
				seen_true = holds,
			}
		elseif token.kind == 'else' then
			if #stack == 0 then
				return nil, '{% else %} without {% if %}'
			end
			local frame = stack[#stack]
			frame.active = frame.parent_active and not frame.seen_true
			frame.seen_true = true
		elseif token.kind == 'endif' then
			if #stack == 0 then
				return nil, '{% endif %} without {% if %}'
			end
			stack[#stack] = nil
		end
	end
	if #stack ~= 0 then
		return nil, 'unterminated {% if %}'
	end
	return table.concat(out), nil
end

---Whether a path is a jinja template (carries the .jinja suffix).
---@param path string
---@return boolean
function M.is_template(path)
	return path:sub(-6) == '.jinja'
end

---Strip the .jinja suffix from a path.
---@param path string
---@return string
function M.strip_suffix(path)
	if M.is_template(path) then
		return path:sub(1, -7)
	end
	return path
end

return M
