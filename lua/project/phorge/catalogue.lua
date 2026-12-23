-- /qompassai/Diver/lua/project/phorge/catalogue.lua
-- Qompass AI Diver Phorge Catalogue Reader
---@module 'project.phorge.catalogue'
-- Reads the wannier catalogue of record (catalogue.yml) and derives
-- the template-cell list the forge panel offers. The catalogue is
-- read from the wannier mirror's git objects at a pinned ref, never
-- from its working tree, so a checked-out side branch cannot change
-- what the panel offers. Parsing is a bounded line parser for the
-- catalogue's YAML subset (path/ref/family/freeze per entry); it is
-- deterministic and never shells out for the pure functions.
-- SPDX-License-Identifier: Apache-2.0
local axes = require('project.phorge.axes')
local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local fn = vim.fn

---Trim surrounding whitespace (local: keeps the parsers loadable
---under the busted suite's minimal vim stub).
---@param text string
---@return string trimmed
local function trim(text)
	return (text:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local CATALOGUE_LINE_MAX = 8192
local ENTRIES_MAX = 512
local GIT_TIMEOUT_MS = 15000
local DOC_BYTES_MAX = 65536
---The brief's kind taxonomy, in panel order.
local KINDS = { 'desktop', 'mobile', 'desktop+mobile', 'web app', 'MCP server', 'script', 'library' }
---Cell directory name -> panel kind. rmcp cells are MCP servers by
---framework, embassy/rtic embedded-task cells map to no kind (nil)
---and stay out of v1.
local KIND_BY_CELL = {
	['android-app'] = 'mobile',
	['bindings'] = 'library',
	['cli-tool'] = 'script',
	['desktop-app'] = 'desktop',
	['dual-app'] = 'desktop',
	['game-loop'] = 'desktop',
	['game-scene'] = 'desktop',
	['game-shell'] = 'desktop',
	['tui-app'] = 'script',
	['web-app'] = 'web app',
	['web-service'] = 'web app',
}

---@class PhorgeCell
---@field cell string Cell directory name (e.g. "web-service").
---@field framework string Framework name (e.g. "axum").
---@field freeze string|nil Catalogue freeze hash for the cell path.
---@field kind string|nil Panel kind, nil when the cell is out of v1.
---@field language string Language segment (e.g. "rust").
---@field output string|nil Wizard output id (axes), nil when unmapped.
---@field platform string|nil Wizard platform id (axes), nil when unmapped.
---@field path string Catalogue path of the cell.
---@field ref string Catalogue pinned ref (introducing commit).

---@class PhorgeCatalogueEntry
---@field family string|nil
---@field freeze string|nil
---@field path string
---@field ref string|nil
---@field source string|nil

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Kind for one cell, by framework first (rmcp), then cell name.
---@param framework string
---@param cell string
---@return string|nil kind
local function kind_for(framework, cell)
	if framework == 'rmcp' then
		return 'MCP server'
	end
	return KIND_BY_CELL[cell]
end

---Run one git command in the wannier mirror; nil-guarded wait.
---@param wannier_dir string
---@param argv string[]
---@return string|nil stdout, string|nil error
local function git_run(wannier_dir, argv)
	local full = { 'git', '-C', wannier_dir }
	for _, part in ipairs(argv) do
		full[#full + 1] = part
	end
	local proc = vim.system(full, { text = true, timeout = GIT_TIMEOUT_MS })
	local result = proc:wait(GIT_TIMEOUT_MS)
	if result == nil then
		return nil, 'git timed out: ' .. table.concat(argv, ' ')
	end
	if result.code ~= 0 then
		return nil, ('git %s failed (rc %d): %s'):format(argv[1], result.code, result.stderr or '')
	end
	return result.stdout or '', nil
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---The full kind taxonomy, in panel order.
---@return string[] kinds
function M.kinds_taxonomy()
	local out = {}
	for _, kind in ipairs(KINDS) do
		out[#out + 1] = kind
	end
	return out
end

---Cells for one (kind, language, framework) selection.
---@param cells PhorgeCell[]
---@param kind string
---@param language string
---@param framework string
---@return PhorgeCell[] matches
function M.cells_for(cells, kind, language, framework)
	local out = {}
	for _, cell in ipairs(cells) do
		if cell.kind == kind and cell.language == language and cell.framework == framework then
			out[#out + 1] = cell
		end
	end
	return out
end

---Frameworks that hold at least one cell for (kind, language).
---@param cells PhorgeCell[]
---@param kind string
---@param language string
---@return string[] frameworks sorted
function M.frameworks_for(cells, kind, language)
	local seen, out = {}, {}
	for _, cell in ipairs(cells) do
		if cell.kind == kind and cell.language == language and not seen[cell.framework] then
			seen[cell.framework] = true
			out[#out + 1] = cell.framework
		end
	end
	table.sort(out)
	return out
end

---Kinds that hold at least one cell, in taxonomy order.
---@param cells PhorgeCell[]
---@return string[] kinds
function M.kinds_present(cells)
	local seen = {}
	for _, cell in ipairs(cells) do
		if cell.kind ~= nil then
			seen[cell.kind] = true
		end
	end
	local out = {}
	for _, kind in ipairs(KINDS) do
		if seen[kind] then
			out[#out + 1] = kind
		end
	end
	return out
end

---Languages that hold at least one cell for a kind.
---@param cells PhorgeCell[]
---@param kind string
---@return string[] languages sorted
function M.languages_for(cells, kind)
	local seen, out = {}, {}
	for _, cell in ipairs(cells) do
		if cell.kind == kind and not seen[cell.language] then
			seen[cell.language] = true
			out[#out + 1] = cell.language
		end
	end
	table.sort(out)
	return out
end

---Parse the questions block of a cell's wannier.yml (bounded
---subset: question keys at two-space indent, default/choices at
---four). Returns { [name] = { default = string|nil,
---choices = string[]|nil } }.
---@param text string
---@return table<string, table> questions
function M.parse_questions(text)
	assert(type(text) == 'string', 'wannier.yml text must be a string')
	local questions = {}
	local in_questions = false
	local current = nil
	for line in (text .. '\n'):gmatch('([^\n]*)\n') do
		if line:match('^questions:%s*$') ~= nil then
			in_questions = true
		elseif in_questions then
			if line:match('^%S') ~= nil then
				break
			end
			local key = line:match('^  ([%w_%-]+):%s*$')
			if key ~= nil then
				current = {}
				questions[key] = current
			elseif current ~= nil then
				local default = line:match('^    default:%s*"?([^"]*)"?%s*$')
				if default ~= nil then
					current.default = default
				end
				local choices = line:match('^    choices:%s*%[(.*)%]%s*$')
				if choices ~= nil then
					current.choices = {}
					for item in choices:gmatch('[^,]+') do
						current.choices[#current.choices + 1] = trim(item)
					end
				end
			end
		end
	end
	return questions
end

---The reviewable documents in a cell tree listing: the README at
---the cell root plus every Markdown file under docs/, README first,
---the rest sorted. Pure: the listing is ls-tree -r output with
---cell-relative paths, one per line.
---@param tree_text string
---@return string[] files
function M.doc_listing(tree_text)
	local docs = {}
	local readme = nil
	for path in (tree_text .. '\n'):gmatch('(.-)\n') do
		if path == 'README.md' then
			readme = path
		elseif path:match('^docs/.+%.md$') then
			docs[#docs + 1] = path
		end
	end
	table.sort(docs)
	local files = {}
	if readme ~= nil then
		files[#files + 1] = readme
	end
	for _, path in ipairs(docs) do
		files[#files + 1] = path
	end
	return files
end

---Fetch a cell's document listing from the mirror at the cell's ref.
---@param wannier_dir string
---@param cell PhorgeCell
---@param callback fun(files: string[]|nil)
function M.fetch_docs(wannier_dir, cell, callback)
	assert(type(callback) == 'function', 'callback must be a function')
	local argv = { 'git', '-C', wannier_dir, 'ls-tree', '-r', '--name-only', cell.ref .. ':' .. cell.path }
	vim.system(argv, { text = true, timeout = GIT_TIMEOUT_MS }, function(result)
		vim.schedule(function()
			if result == nil or result.code ~= 0 then
				callback(nil)
				return
			end
			callback(M.doc_listing(result.stdout or ''))
		end)
	end)
end

---Fetch one document of a cell (bounded to DOC_BYTES_MAX bytes).
---@param wannier_dir string
---@param cell PhorgeCell
---@param relpath string
---@param callback fun(text: string|nil)
function M.fetch_doc(wannier_dir, cell, relpath, callback)
	assert(type(callback) == 'function', 'callback must be a function')
	local argv = { 'git', '-C', wannier_dir, 'show', cell.ref .. ':' .. cell.path .. '/' .. relpath }
	vim.system(argv, { text = true, timeout = GIT_TIMEOUT_MS }, function(result)
		vim.schedule(function()
			if result == nil or result.code ~= 0 then
				callback(nil)
				return
			end
			callback((result.stdout or ''):sub(1, DOC_BYTES_MAX))
		end)
	end)
end

---Fetch one cell's questions from the mirror at the cell's ref.
---@param wannier_dir string
---@param cell PhorgeCell
---@param callback fun(questions: table|nil, error: string|nil)
function M.fetch_questions(wannier_dir, cell, callback)
	assert(type(callback) == 'function', 'callback must be a function')
	local argv = { 'git', '-C', wannier_dir, 'show', cell.ref .. ':' .. cell.path .. '/wannier.yml' }
	vim.system(argv, { text = true, timeout = GIT_TIMEOUT_MS }, function(result)
		vim.schedule(function()
			if result == nil or result.code ~= 0 then
				callback(nil, 'could not read wannier.yml for ' .. cell.path)
				return
			end
			callback(M.parse_questions(result.stdout or ''), nil)
		end)
	end)
end

---Load the catalogue from the wannier mirror at a ref.
---@param wannier_dir string Absolute path of the wannier mirror.
---@param ref string Git ref to read (e.g. "origin/main").
---@return table|nil result { sha = string, cells = PhorgeCell[] }
---@return string|nil error
function M.load(wannier_dir, ref)
	assert(type(wannier_dir) == 'string' and wannier_dir ~= '', 'wannier_dir must be a path')
	assert(type(ref) == 'string' and ref ~= '', 'ref must be a non-empty string')
	if fn.isdirectory(wannier_dir) == 0 then
		return nil, 'wannier mirror not found: ' .. wannier_dir
	end
	local sha, err = git_run(wannier_dir, { 'rev-parse', ref })
	if sha == nil then
		return nil, err
	end
	sha = trim(sha)
	local text, show_err = git_run(wannier_dir, { 'show', sha .. ':catalogue.yml' })
	if text == nil then
		return nil, show_err
	end
	local entries = M.parse_catalogue(text)
	return { sha = sha, cells = M.template_cells(entries) }, nil
end

---Parse catalogue.yml text into entries (bounded, deterministic).
---@param text string
---@return PhorgeCatalogueEntry[] entries
function M.parse_catalogue(text)
	assert(type(text) == 'string', 'catalogue text must be a string')
	local entries = {}
	local current = nil
	local line_count = 0
	for line in (text .. '\n'):gmatch('([^\n]*)\n') do
		line_count = line_count + 1
		assert(line_count <= CATALOGUE_LINE_MAX, 'catalogue exceeds line bound')
		local path = line:match('^%s*%-%s*path:%s*(%S+)%s*$')
		if path ~= nil then
			current = { path = path }
			entries[#entries + 1] = current
			assert(#entries <= ENTRIES_MAX, 'catalogue exceeds entry bound')
		elseif current ~= nil then
			local ref = line:match('^%s*ref:%s*(%S+)%s*$')
			local family = line:match('^%s*family:%s*(%S+)%s*$')
			local freeze = line:match('^%s*freeze:%s*(%S+)%s*$')
			local source = line:match('^%s*source:%s*(.-)%s*$')
			if ref ~= nil then
				current.ref = ref
			elseif family ~= nil then
				current.family = family
			elseif freeze ~= nil then
				current.freeze = freeze
			elseif source ~= nil and source ~= '' then
				current.source = source
			end
		end
	end
	return entries
end

---Derive the template cells (family "template" under
---cells/<language>/templates/<framework>/<cell>) from entries.
---@param entries PhorgeCatalogueEntry[]
---@return PhorgeCell[] cells sorted by path
function M.template_cells(entries)
	assert(type(entries) == 'table', 'entries must be a table')
	local out = {}
	for _, entry in ipairs(entries) do
		if entry.family == 'template' then
			local language, framework, cell = entry.path:match('^cells/([%w%-]+)/templates/([%w%-]+)/([%w%-]+)$')
			if language ~= nil then
				local platform, output = axes.for_cell({ cell = cell, framework = framework })
				out[#out + 1] = {
					cell = cell,
					framework = framework,
					freeze = entry.freeze,
					kind = kind_for(framework, cell),
					language = language,
					output = output,
					path = entry.path,
					platform = platform,
					ref = entry.ref,
				}
			end
		end
	end
	table.sort(out, function(a, b)
		return a.path < b.path
	end)
	return out
end

return M
