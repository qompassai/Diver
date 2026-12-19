-- /qompassai/Diver/lua/project/phorge/generate.lua
-- Qompass AI Diver Phorge Generation
---@module 'project.phorge.generate'
-- Generates a project from one wannier cell: the cell's template
-- tree is read from the mirror's git objects at the catalogue
-- pinned ref, jinja files are rendered with the panel's answers,
-- and the repo is finished to the Agent Tooling standard —
-- .agents/phorge.toml manifest, chosen skills linked into
-- .agents/skills with .claude/skills symlinks, an opencode.json
-- carrying the chosen MCP servers, the cell's spine verified
-- against its wannier.yml, then git init and one local commit.
-- Chosen official-registry servers (see assists.lua) are
-- emitted from their server.json documents: a remote entry
-- when the document offers one, else a local entry from its
-- first package; a document with no runnable form is recorded
-- in the manifest as unconfigured, never given an invented
-- command. Nothing is pushed; no remote is created.
-- SPDX-License-Identifier: Apache-2.0
local manifest = require('project.phorge.manifest')
local render = require('project.phorge.render')
local writing = require('project.phorge.writing')
local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local fn = vim.fn

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local FILES_MAX = 512
local GIT_TIMEOUT_MS = 30000
local SPINE_ITEMS_MAX = 128

-- ── 3. Local helpers (alphabetical) ───────────────────────────────
---Run one git command synchronously; nil-guarded wait.
---@param argv string[]
---@return table|nil result, string|nil error
local function git_sync(argv)
	local proc = vim.system(argv, { text = false, timeout = GIT_TIMEOUT_MS })
	local result = proc:wait(GIT_TIMEOUT_MS)
	if result == nil then
		return nil, 'command timed out: ' .. table.concat(argv, ' ')
	end
	if result.code ~= 0 then
		return nil, ('command failed (rc %d): %s'):format(result.code, result.stderr or '')
	end
	return result, nil
end

---Read one file from the mirror at a ref (bytes preserved).
---@param wannier_dir string
---@param ref string
---@param path string
---@return string|nil bytes, string|nil error
local function git_show(wannier_dir, ref, path)
	local result, err = git_sync({ 'git', '-C', wannier_dir, 'show', ref .. ':' .. path })
	if result == nil then
		return nil, err
	end
	return result.stdout or '', nil
end

---The argv for one registry package, or nil when the package
---has no runnable form the scaffold can name (mcpb / nuget /
---an unknown registryType without a runtimeHint): generation
---records those as unconfigured rather than inventing a command.
---@param pkg table
---@return string[]|nil argv
local function package_argv(pkg)
	if type(pkg) ~= 'table' or type(pkg.identifier) ~= 'string' or pkg.identifier == '' then
		return nil
	end
	local identifier = pkg.identifier
	local version = nil
	if type(pkg.version) == 'string' and pkg.version ~= '' then
		version = pkg.version
	end
	local function qualified(separator)
		if version == nil or identifier:match(':[^/]*$') ~= nil then
			return identifier
		end
		return identifier .. separator .. version
	end
	local hint = type(pkg.runtimeHint) == 'string' and pkg.runtimeHint or nil
	if hint == 'npx' then
		return { 'npx', '-y', qualified('@') }
	end
	if hint == 'uvx' then
		return { 'uvx', qualified('@') }
	end
	if hint == 'docker' then
		return { 'docker', 'run', '-i', '--rm', qualified(':') }
	end
	if hint ~= nil then
		return { hint, identifier }
	end
	if pkg.registryType == 'npm' then
		return { 'npx', '-y', qualified('@') }
	end
	if pkg.registryType == 'pypi' then
		return { 'uvx', qualified('@') }
	end
	if pkg.registryType == 'oci' then
		return { 'docker', 'run', '-i', '--rm', qualified(':') }
	end
	return nil
end

---Declared environment variables / headers as a name → empty
---string placeholder map (nil when nothing is declared). The
---values are placeholders by design: generation never invents
---secrets.
---@param declared table|nil
---@return table|nil placeholders
local function placeholder_map(declared)
	if type(declared) ~= 'table' then
		return nil
	end
	local out = {}
	local found = false
	for _, entry in ipairs(declared) do
		if type(entry) == 'table' and type(entry.name) == 'string' and entry.name ~= '' then
			out[entry.name] = ''
			found = true
		end
	end
	if not found then
		return nil
	end
	return out
end

---The opencode MCP entry for one official-registry server
---document, or nil + the reason when the document offers no
---configurable form. Remotes win over packages (the first
---remote); a package becomes a local entry via package_argv,
---or a remote entry when its transport is HTTP-shaped and it
---carries a url.
---@param doc table|nil
---@return table|nil entry, string|nil reason
local function official_entry(doc)
	if type(doc) ~= 'table' then
		return nil, 'official entry carries no server document'
	end
	if type(doc.remotes) == 'table' and type(doc.remotes[1]) == 'table' and type(doc.remotes[1].url) == 'string' then
		local remote = doc.remotes[1]
		local entry = { enabled = true, type = 'remote', url = remote.url }
		local headers = placeholder_map(remote.headers)
		if headers ~= nil then
			entry.headers = headers
		end
		return entry, nil
	end
	if type(doc.packages) == 'table' and type(doc.packages[1]) == 'table' then
		local pkg = doc.packages[1]
		local transport = type(pkg.transport) == 'table' and pkg.transport.type or nil
		if transport ~= nil and transport ~= 'stdio' then
			if type(pkg.url) == 'string' then
				local entry = { enabled = true, type = 'remote', url = pkg.url }
				local headers = placeholder_map(pkg.headers)
				if headers ~= nil then
					entry.headers = headers
				end
				return entry, nil
			end
			return nil, 'package transport ' .. tostring(transport) .. ' declares no url'
		end
		local argv = package_argv(pkg)
		if argv == nil then
			return nil, 'no runnable package form for registryType ' .. tostring(pkg.registryType)
		end
		local entry = { command = argv, enabled = true, type = 'local' }
		local environment = placeholder_map(pkg.environmentVariables)
		if environment ~= nil then
			entry.environment = environment
		end
		return entry, nil
	end
	return nil, 'server document declares neither remotes nor packages'
end

---Parse the _spine.required list from a cell's wannier.yml.
---@param text string
---@return string[] required
local function parse_spine(text)
	local required = {}
	local in_spine = false
	local in_required = false
	for line in (text .. '\n'):gmatch('([^\n]*)\n') do
		if line:match('^_spine:%s*$') ~= nil then
			in_spine = true
		elseif in_spine and line:match('^  required:%s*$') ~= nil then
			in_required = true
		elseif in_required then
			local item = line:match('^    %- (.+)%s*$')
			if item ~= nil then
				required[#required + 1] = item
				assert(#required <= SPINE_ITEMS_MAX, 'spine exceeds bound')
			elseif line:match('^%S') ~= nil or line:match('^  %S') ~= nil then
				break
			end
		elseif in_spine and line:match('^%S') ~= nil then
			in_spine = false
		end
	end
	return required
end

---Write bytes to a path, creating parent directories.
---@param path string
---@param bytes string
---@return boolean ok, string|nil error
local function write_file(path, bytes)
	fn.mkdir(fn.fnamemodify(path, ':h'), 'p')
	local handle, err = io.open(path, 'wb')
	if handle == nil then
		return false, 'cannot write ' .. path .. ': ' .. tostring(err)
	end
	handle:write(bytes)
	handle:close()
	return true, nil
end

---Restore the executable bit git records for a blob (mode
---100755). The template walk writes every file 0644; without
---this, a cell's scripts (build-android.sh and kin — 123
---executable blobs across the catalogue) land dead in every
---generated project.
---@param path string
---@return boolean ok, string|nil error
local function make_executable(path)
	local ok, err = vim.uv.fs_chmod(path, tonumber('755', 8))
	if not ok then
		return false, 'cannot chmod +x ' .. path .. ': ' .. tostring(err)
	end
	return true, nil
end

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Generate the project. opts:
---{ wannier_dir, cell, sha, name, description, account, lane,
---target_dir, skills = { { name, path } }, mcps = { { name,
---detail, args, source, server } }, degradations = { key =
---string }, keymaps =
---table }. callback(result, error); result = { target, files,
---spine_missing }.
---@param opts table
---@param callback fun(result: table|nil, error: string|nil)
function M.generate(opts, callback)
	assert(type(opts) == 'table' and type(opts.cell) == 'table', 'opts.cell is required')
	assert(type(callback) == 'function', 'callback must be a function')
	local cell = opts.cell
	local target = opts.target_dir
	if fn.isdirectory(target) == 1 or fn.filereadable(target) == 1 then
		callback(nil, 'target already exists: ' .. target)
		return
	end
	local listing, list_err = git_sync({
		'git',
		'-C',
		opts.wannier_dir,
		'ls-tree',
		'-r',
		cell.ref,
		'--',
		cell.path .. '/template',
	})
	if listing == nil then
		callback(nil, list_err)
		return
	end
	local prefix = cell.path .. '/template/'
	local vars = {
		account = opts.account,
		license_kind = 'Apache-2.0',
		project_description = opts.description or '',
		project_name = opts.name,
		project_tagline = '',
	}
	local written = 0
	for line in (listing.stdout .. '\n'):gmatch('([^\n]+)\n') do
		assert(written <= FILES_MAX, 'cell exceeds file bound')
		-- Full ls-tree line: "<mode> <type> <sha>\t<path>".
		local mode, relpath = line:match('^(%d+) %a+ %x+\t(.+)$')
		if relpath == nil then
			callback(nil, 'unparseable ls-tree line: ' .. line)
			return
		end
		local inner = relpath:sub(#prefix + 1)
		local bytes, show_err = git_show(opts.wannier_dir, cell.ref, relpath)
		if bytes == nil then
			callback(nil, show_err)
			return
		end
		local out_rel = render.strip_suffix(inner)
		if render.is_template(inner) then
			local rendered, render_err = render.render(bytes, vars)
			if rendered == nil then
				callback(nil, 'render ' .. inner .. ': ' .. tostring(render_err))
				return
			end
			bytes = rendered
		end
		local ok, write_err = write_file(target .. '/' .. out_rel, bytes)
		if not ok then
			callback(nil, write_err)
			return
		end
		if mode == '100755' then
			local chmod_ok, chmod_err = make_executable(target .. '/' .. out_rel)
			if not chmod_ok then
				callback(nil, chmod_err)
				return
			end
		end
		written = written + 1
	end
	local spine_missing = M.finish(opts, target)
	callback({ target = target, files = written, spine_missing = spine_missing }, nil)
end

---Finish a rendered tree: spine check, skill links, .claude
---links, agent config, manifest, git init + commit. Returns the
---list of spine-required paths missing from the tree (the guide
---wins: a non-empty list is a cell defect, reported, not hidden).
---@param opts table Same shape as generate's opts.
---@param target string
---@return string[] spine_missing
function M.finish(opts, target)
	local cell = opts.cell
	local yml, _ = git_show(opts.wannier_dir, cell.ref, cell.path .. '/wannier.yml')
	local missing = {}
	if yml ~= nil then
		for _, required in ipairs(parse_spine(yml)) do
			if fn.filereadable(target .. '/' .. required) == 0 and fn.isdirectory(target .. '/' .. required) == 0 then
				missing[#missing + 1] = required
			end
		end
	end
	local linked_skills = {}
	for _, skill in ipairs(opts.skills or {}) do
		if skill.path ~= nil and fn.isdirectory(skill.path) == 1 then
			fn.mkdir(target .. '/.agents/skills', 'p')
			vim.uv.fs_symlink(skill.path, target .. '/.agents/skills/' .. skill.name)
			fn.mkdir(target .. '/.claude/skills', 'p')
			vim.uv.fs_symlink('../../.agents/skills/' .. skill.name, target .. '/.claude/skills/' .. skill.name)
			linked_skills[#linked_skills + 1] = skill.name
		end
	end
	local mcp_entries = {}
	local mcp_fleet = {}
	local mcp_names = {}
	local mcp_official = {}
	local mcp_unconfigured = {}
	for _, server in ipairs(opts.mcps or {}) do
		mcp_names[#mcp_names + 1] = server.name
		if server.source == 'official' then
			local doc = type(server.server) == 'table' and server.server or nil
			local label = server.name
			if doc ~= nil and type(doc.version) == 'string' and doc.version ~= '' then
				label = label .. '@' .. doc.version
			end
			mcp_official[#mcp_official + 1] = label
			local entry, reason = official_entry(doc)
			if entry == nil then
				mcp_unconfigured[#mcp_unconfigured + 1] = server.name .. ' — ' .. tostring(reason)
			elseif mcp_entries[server.name] == nil then
				mcp_entries[server.name] = entry
			end
		else
			mcp_fleet[#mcp_fleet + 1] = server.name
			local argv = {}
			if server.detail ~= nil and server.detail ~= '' then
				argv[#argv + 1] = server.detail
			end
			for _, arg in ipairs(server.args or {}) do
				argv[#argv + 1] = arg
			end
			if mcp_entries[server.name] == nil then
				mcp_entries[server.name] = { command = argv, enabled = true, type = 'local' }
			end
		end
	end
	if #mcp_names > 0 and next(mcp_entries) ~= nil then
		local config = { mcp = mcp_entries }
		write_file(target .. '/opencode.json', vim.json.encode(config) .. '\n')
	end
	local skill_names = {}
	for _, skill in ipairs(opts.skills or {}) do
		skill_names[#skill_names + 1] = skill.name
	end
	local degradations = {}
	for key, value in pairs(opts.degradations or {}) do
		if value ~= nil then
			degradations[key] = value
		end
	end
	local data = {
		version = '1',
		cell = {
			framework = cell.framework,
			kind = cell.kind or '',
			language = cell.language,
			name = cell.cell,
			path = cell.path,
			ref = cell.ref or '',
			freeze = cell.freeze or '',
			wannier_sha = opts.sha or '',
		},
		choices = {
			account = opts.account,
			description = opts.description or '',
			lane = opts.lane,
			project_name = opts.name,
		},
		keymaps = opts.keymaps or {},
		skills = { chosen = skill_names, linked = linked_skills },
		mcps = {
			chosen = mcp_names,
			fleet = mcp_fleet,
			official = mcp_official,
			unconfigured = mcp_unconfigured,
		},
		degradations = degradations,
	}
	write_file(target .. '/.agents/phorge.toml', manifest.write(data))
	git_sync({ 'git', '-C', target, 'init', '--quiet' })
	git_sync({ 'git', '-C', target, 'add', '-A' })
	git_sync({
		'git',
		'-C',
		target,
		'commit',
		'--quiet',
		'-m',
		'phorge: initial project from ' .. cell.path .. '@' .. (cell.ref or ''):sub(1, 8),
	})
	return missing
end

---Generate a built-in writing-kind project: the rendered
---document (plus the references.bib stub a manuscript's
---frontmatter names, for the formats that carry one), the
---manifest with its [writing] section, git init + one local
---commit. No cell, no spine, no skill links, no opencode.json —
---the writing flow chooses none of those. opts:
---{ name, description, account, lane, target_dir, sha, keymaps,
---degradations, writing = <the panel's writing selection> }.
---callback(result, error); result = { target, files,
---spine_missing = {} } (the generate result shape).
---@param opts table
---@param callback fun(result: table|nil, error: string|nil)
function M.generate_writing(opts, callback)
	assert(type(opts) == 'table' and type(opts.writing) == 'table', 'opts.writing is required')
	assert(type(callback) == 'function', 'callback must be a function')
	local spec = opts.writing
	local target = opts.target_dir
	if fn.isdirectory(target) == 1 or fn.filereadable(target) == 1 then
		callback(nil, 'target already exists: ' .. target)
		return
	end
	local lines, render_err = writing.render({
		article_type = spec.article_type,
		format = spec.format,
		funder = spec.funder,
		grant_sections = spec.grant_sections,
		journal_key = spec.journal_key,
		kind = spec.kind,
		options = spec.options,
	})
	if lines == nil then
		callback(nil, render_err)
		return
	end
	local stem = spec.kind == 'research manuscript' and 'manuscript' or 'grant'
	local written = 0
	local ok, write_err =
		write_file(target .. '/' .. stem .. '.' .. spec.format_extension, table.concat(lines, '\n') .. '\n')
	if not ok then
		callback(nil, write_err)
		return
	end
	written = written + 1
	if stem == 'manuscript' and (spec.format == 'markdown' or spec.format == 'mdx') then
		local bib_ok, bib_err = write_file(target .. '/references.bib', '')
		if not bib_ok then
			callback(nil, bib_err)
			return
		end
		written = written + 1
	end
	local writing_section = { format = spec.format, kind = spec.kind }
	if spec.journal_key ~= nil then
		writing_section.journal = spec.journal_key
		writing_section.journal_name = spec.journal_name or spec.journal_key
		writing_section.article_type = spec.article_type or ''
	end
	if spec.funder ~= nil then
		writing_section.funder = spec.funder
		writing_section.sections = spec.grant_sections or {}
	end
	for key, value in pairs(spec.options or {}) do
		writing_section[key] = value and 'true' or 'false'
	end
	local degradations = {}
	for key, value in pairs(opts.degradations or {}) do
		if value ~= nil then
			degradations[key] = value
		end
	end
	local data = {
		version = '1',
		choices = {
			account = opts.account,
			description = opts.description or '',
			lane = opts.lane,
			project_name = opts.name,
		},
		degradations = degradations,
		keymaps = opts.keymaps or {},
		mcps = { chosen = {} },
		skills = { chosen = {}, linked = {} },
		writing = writing_section,
	}
	write_file(target .. '/.agents/phorge.toml', manifest.write(data))
	git_sync({ 'git', '-C', target, 'init', '--quiet' })
	git_sync({ 'git', '-C', target, 'add', '-A' })
	local subject = ('phorge: initial project from %s (%s, %s)'):format(
		spec.kind,
		spec.journal_key or spec.funder or '',
		spec.format
	)
	git_sync({ 'git', '-C', target, 'commit', '--quiet', '-m', subject })
	callback({ target = target, files = written, spine_missing = {} }, nil)
end

return M
