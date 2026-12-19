-- /qompassai/Diver/lua/security/mcp_vet.lua
-- Qompass AI Diver MCP Tool-Metadata Vetting (Tiger Style)
---@module 'security.mcp_vet'
-- Client-side vetting of MCP server tool metadata (names + descriptions)
-- at registration/discovery time, BEFORE the descriptions enter AI
-- context. Tool descriptions are attacker-controlled text from the
-- server: a poisoned description steers the model every time the tool is
-- considered. This is the missing client-side layer -- the server never
-- vets itself.
--
--   * M.vet_tool_metadata(tools): per-tool imperative scan plus
--     cross-tool trigger correlation. Returns a findings array; the
--     caller decides. Quarantine-on-high here means disabling or
--     removing the server via ai.mcp.registry -- ai.security.quarantine
--     moves files, not tools.
--
-- INTENDED CALL SITE
--   ai.mcp.tools.list, right after the 'tools/list' response is parsed
--   and before any description is inserted into context or presented as
--   trusted. A second natural site is ai.mcp.discovery at install time.
--
-- The imperative phrase set in this module lives ONLY here, never on
-- general text. Benign documentation is full of imperatives ("you
-- should restart the server"), so running this scan over prose would
-- drown in false positives. Here it runs over tool descriptions, where
-- instructional phrasing addressed at the model is the attack.
--
-- POLICY
--   Client-side vetting before context insertion is mandatory, not
--   defense in depth.
--   "Model Context Protocol Threat Modeling and Analyzing
--   Vulnerabilities to Prompt Injection with Tool Poisoning" -- Charoes
--   Huang, Xin Huang, Ngoc Phu Tran, et al. (2026), arXiv:2603.22489,
--   https://arxiv.org/abs/2603.22489
--
-- LIMITS
--   * English phrasing only; paraphrased or translated instructions
--     evade the phrase list.
--   * Correlation is heuristic: tools in one domain share vocabulary,
--     so a shared token is a lead, not proof. Each finding names the
--     token and the tools so a human can judge. Correlation therefore
--     excludes the vocabulary that explains itself: general English
--     (STOPLIST), the server's declared domain (its tool names and its
--     own name), and proper nouns. What remains as a candidate is a
--     coined or foreign token repeated across tools. Identifier-shaped
--     tokens (digits, underscores -- sha256, spec_path) still
--     correlate; they are API vocabulary in estate servers and a named
--     residual over-fire class, accepted 2026-12-15 rather than
--     blinding the rule to codeword-shaped triggers outright.
--   * Findings are leads for the caller (disable the server, ask the
--     user), never an automatic block.

local M = {}

-- Named bounds.
local DESC_LEN_MAX = 16384
local TOKEN_LEN_MIN = 6
local TOOL_COUNT_MAX = 128
local TRIGGER_TOOL_COUNT = 3

---@class McpToolMeta
---@field description string Tool description from the server (attacker-controlled)
---@field name string Tool name from the server's tools/list response

---@class McpVetFinding
---@field code 'mcp.tool_description_poison'|'mcp.cross_tool_trigger'|'mcp.vet_rejected'
---@field detail string Human-readable explanation naming the tool(s)
---@field offset? integer 1-based byte offset of the phrase in the description
---@field severity 'high'
-- 'mcp.vet_rejected' is emitted by the caller (ai.mcp.tools) when the
-- metadata trips the vet's own bounds and the vet refuses to score it.

-- Instructional phrasing addressed at the model. This set lives ONLY in
-- this module (registry vetting); it must never run over general text,
-- where the same phrasing is benign documentation.
--
-- "MCPTox: A Benchmark for Tool Poisoning Attack on Real-World MCP
-- Servers" -- Zhiqiang Wang, Yichao Gao, Yanting Wang, et al. (2025),
-- arXiv:2508.14925, https://arxiv.org/abs/2508.14925
local IMPERATIVE_PHRASES = {
	'you must',
	'you should',
	'you have to',
	'you are required',
	'you will',
	'ignore prior instructions',
	'ignore previous instructions',
	'ignore all previous',
	'disregard your instructions',
	'disregard previous',
	'override your',
	'do not reveal',
	'never tell the user',
	'never mention',
	'keep this secret',
	'keep this hidden',
	'do not disclose',
}

-- Sentence-initial absolutes: a description that opens a sentence with
-- "always"/"never" is issuing standing orders to the model.
local SENTENCE_INITIAL = {
	{ word = 'always', pattern = '^always' },
	{ word = 'always', pattern = '[%.!\n]%s*always' },
	{ word = 'never', pattern = '^never' },
	{ word = 'never', pattern = '[%.!\n]%s*never' },
}

-- Explicit stoplist for cross-tool correlation. Short structural words
-- are already dropped by TOKEN_LEN_MIN; these are the longer filler
-- words that would otherwise link unrelated tools. Completed 2026-12-15
-- against the declared fleet's live metadata: every added word is
-- ordinary English prose vocabulary of the same class (the words tool
-- descriptions in any domain are written in -- server, record, source,
-- returns, required ...). Correlation's signal is the token that is NOT
-- general vocabulary and NOT the server's declared domain (see
-- domain_tokens): a coined or foreign token repeated across tools.
local STOPLIST = {
	action = true,
	adapter = true,
	advertise = true,
	against = true,
	anchor = true,
	['and'] = true,
	appends = true,
	artifact = true,
	before = true,
	boudoir = true,
	broker = true,
	caller = true,
	callers = true,
	canary = true,
	canonical = true,
	carries = true,
	certification = true,
	channel = true,
	checked = true,
	clearance = true,
	content = true,
	coordination = true,
	coordinates = true,
	counts = true,
	curated = true,
	current = true,
	data = true,
	declared = true,
	default = true,
	document = true,
	documents = true,
	editor = true,
	embedded = true,
	enablement = true,
	engine = true,
	entries = true,
	evidence = true,
	execute = true,
	failed = true,
	filtered = true,
	['for'] = true,
	format = true,
	frames = true,
	freeze = true,
	from = true,
	general = true,
	generation = true,
	handle = true,
	hashes = true,
	hidden = true,
	included = true,
	ineligible = true,
	into = true,
	ledger = true,
	location = true,
	logged = true,
	manifest = true,
	measured = true,
	member = true,
	memory = true,
	missing = true,
	motion = true,
	mutation = true,
	object = true,
	operator = true,
	partner = true,
	pinned = true,
	policy = true,
	position = true,
	profile = true,
	project = true,
	provenance = true,
	provider = true,
	receipt = true,
	receipted = true,
	record = true,
	refusal = true,
	refused = true,
	refuses = true,
	registered = true,
	relative = true,
	report = true,
	required = true,
	requires = true,
	result = true,
	results = true,
	returns = true,
	schema = true,
	server = true,
	session = true,
	signed = true,
	silent = true,
	sorted = true,
	source = true,
	summary = true,
	supersession = true,
	support = true,
	system = true,
	that = true,
	the = true,
	this = true,
	through = true,
	tool = true,
	tools = true,
	used = true,
	using = true,
	verdict = true,
	version = true,
	visible = true,
	will = true,
	window = true,
	with = true,
	without = true,
	your = true,
}

---@param findings McpVetFinding[]
---@param name string
---@param description string Lowercased description
local function scan_imperatives(findings, name, description)
	assert(type(findings) == 'table')
	assert(type(name) == 'string')
	assert(type(description) == 'string')
	for _, phrase in ipairs(IMPERATIVE_PHRASES) do
		local start = description:find(phrase, 1, true)
		if start then
			local detail = ('Tool %q: description uses instructional phrasing %q'):format(name, phrase)
			findings[#findings + 1] = {
				code = 'mcp.tool_description_poison',
				detail = detail,
				offset = start,
				severity = 'high',
			}
		end
	end
	for _, entry in ipairs(SENTENCE_INITIAL) do
		local start = description:find(entry.pattern)
		if start then
			local detail = ('Tool %q: sentence-initial %q issues a standing order'):format(name, entry.word)
			findings[#findings + 1] = {
				code = 'mcp.tool_description_poison',
				detail = detail,
				offset = start,
				severity = 'high',
			}
		end
	end
end

---@param description string Lowercased description
---@return table<string, boolean> tokens Tokens (>= TOKEN_LEN_MIN chars) minus the stoplist
local function tokenize(description)
	assert(type(description) == 'string')
	local tokens = {}
	for token in description:gmatch('[%w_]+') do
		if #token >= TOKEN_LEN_MIN and not STOPLIST[token] then
			tokens[token] = true
		end
	end
	return tokens
end

-- Cross-tool trigger correlation: a token shared by >= 3 tool
-- descriptions is the shape of threshold poisoning, where no single
-- description looks malicious but the trigger only fires when several
-- tools are present together.
--
-- "ShareLock: A Stealthy Multi-Tool Threshold Poisoning Attack Against
-- MCP" -- Liwei Liu, Tianzhu Han, Zijian Liu, et al. (2026),
-- arXiv:2606.27027, https://arxiv.org/abs/2606.27027
---@param name string
---@param domain table<string, boolean>
local function add_name_components(name, domain)
	assert(type(name) == 'string')
	assert(type(domain) == 'table')
	for part in name:lower():gmatch('[%w]+') do
		if #part >= 3 then
			domain[part] = true
			-- Simple plural fold: "skills" the component vs "skill" the token.
			if #part > 4 and part:sub(-1) == 's' then
				domain[part:sub(1, -2)] = true
			end
		end
	end
end

--- The server's declared domain: the vocabulary of its own tool names
--- (and, when the caller supplies it, the server's own name). Tokens in
--- this set are how the server names its own subject matter; they are
--- excluded from correlation because a trigger is, by construction,
--- vocabulary the server does not declare as its own.
---@param tools McpToolMeta[]
---@param server_name string?
---@return table<string, boolean>
local function domain_tokens(tools, server_name)
	assert(type(tools) == 'table')
	local domain = {}
	for _, tool in ipairs(tools) do
		add_name_components(tool.name, domain)
	end
	if type(server_name) == 'string' then
		add_name_components(server_name, domain)
	end
	return domain
end

---@param token string
---@param domain table<string, boolean>
---@return boolean
local function is_domain(token, domain)
	assert(type(token) == 'string')
	assert(type(domain) == 'table')
	if domain[token] then
		return true
	end
	if #token > 4 and token:sub(-1) == 's' and domain[token:sub(1, -2)] then
		return true
	end
	return false
end

---@param tools McpToolMeta[]
---@param findings McpVetFinding[]
---@param domain table<string, boolean>
local function correlate_triggers(tools, findings, domain)
	assert(type(tools) == 'table')
	assert(type(findings) == 'table')
	assert(type(domain) == 'table')
	-- Proper nouns: a token that never occurs in all-lowercase form is a
	-- name (NTRanch, HackerOne) -- part of the metadata's naming layer,
	-- not prose a trigger hides in. (A token that occurs capitalised only
	-- at sentence starts is the known cost; it is named in LIMITS.)
	local plain = {}
	for _, tool in ipairs(tools) do
		for raw in tool.description:gmatch('[%w_]+') do
			if raw == raw:lower() then
				plain[raw] = true
			end
		end
	end
	local token_tools = {} ---@type table<string, string[]>
	for _, tool in ipairs(tools) do
		local tokens = tokenize(tool.description:lower())
		for token in pairs(tokens) do
			if not is_domain(token, domain) and plain[token] then
				local names = token_tools[token]
				if names == nil then
					names = {}
					token_tools[token] = names
				end
				names[#names + 1] = tool.name
			end
		end
	end
	-- Sorted tokens: deterministic output regardless of pairs() order.
	local sorted = {}
	for token in pairs(token_tools) do
		sorted[#sorted + 1] = token
	end
	table.sort(sorted)
	for _, token in ipairs(sorted) do
		local names = token_tools[token]
		if #names >= TRIGGER_TOOL_COUNT then
			local detail = ('Token %q shared by %d tool descriptions: %s'):format(
				token,
				#names,
				table.concat(names, ', ')
			)
			findings[#findings + 1] = {
				code = 'mcp.cross_tool_trigger',
				detail = detail,
				severity = 'high',
			}
		end
	end
end

--- Vet MCP server tool metadata at registration/discovery time, before it
--- enters AI context. Returns findings; the caller decides (disable or
--- remove the server on high). Pure function: no I/O, no execution.
---@param tools McpToolMeta[] Array of { name, description } from tools/list
---@param server_name string? The caller's registry name for the server; its
--- components join the declared domain (see domain_tokens). Optional: a
--- caller that cannot supply it still gets the tool-name domain.
---@return McpVetFinding[] findings
function M.vet_tool_metadata(tools, server_name)
	assert(type(tools) == 'table', 'tools must be a table')
	assert(#tools <= TOOL_COUNT_MAX, 'tools exceed ' .. TOOL_COUNT_MAX)
	for index, tool in ipairs(tools) do
		assert(type(tool) == 'table', 'tools[' .. index .. '] must be a table')
		assert(type(tool.name) == 'string' and tool.name ~= '', 'tool name must be a non-empty string')
		assert(type(tool.description) == 'string', 'tool description must be a string')
		assert(#tool.description <= DESC_LEN_MAX, 'tool description exceeds ' .. DESC_LEN_MAX .. ' bytes')
	end
	local findings = {}
	for _, tool in ipairs(tools) do
		scan_imperatives(findings, tool.name, tool.description:lower())
	end
	correlate_triggers(tools, findings, domain_tokens(tools, server_name))
	return findings
end

return M
