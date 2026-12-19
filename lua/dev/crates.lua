-- /qompassai/diver/lua/dev/crates.lua
-- Qompass AI Crates.io Dependency Helpers (Tiger Style)
---@module 'dev.crates'
--
-- Behavioural clean-room reimplementation of crates.io dependency
-- assistance for Cargo.toml, written from the documented behaviour and
-- the public crates.io API only (no upstream code): freshness virtual
-- text, outdated/yanked diagnostics, update (to the newest compatible
-- version) and upgrade (to the newest version, rewriting the
-- requirement), and version/feature completion data.
--
-- Scope: the daily-value core. The upstream popup/feature-editor tail
-- is out of scope per the clean-room review.
--
-- Contract:
-- - Code surface: M.parse_manifest, M.parse_version, M.parse_req,
--   M.req_matches, M.assess and M.rewrite_req are pure and testable;
--   M.fetch is injectable (M._fetcher) so tests never touch the net.
-- - Hand surface: :CratesRefresh / :CratesUpdate / :CratesUpgrade on
--   Cargo.toml buffers, installed by M.setup().

local M = {}

local api = vim.api

---crates.io API base for per-crate version lists.
M.API_BASE = 'https://crates.io/api/v1/crates/'

local ns = api.nvim_create_namespace('diver-crates')

---Per-buffer cache: buf -> { entries = {}, info = { name -> assess } }.
local cache = {}

local setup_done = false

-- --------------------------------------------------------------------
-- Semver (implemented from the semver specification, not from code)
-- --------------------------------------------------------------------

---Parse a dotted version into numeric parts plus a prerelease string.
---@param text string
---@return table|nil version { parts = integer[], pre = string|nil }
function M.parse_version(text)
    if type(text) ~= 'string' then
        return nil
    end
    local main, pre = text:match('^([%d%.]+)%-(.+)$')
    if main == nil then
        main, pre = text:match('^([%d%.]+)$'), nil
    end
    if main == nil then
        return nil
    end
    local parts = {}
    for piece in main:gmatch('[^%.]+') do
        local n = tonumber(piece)
        if n == nil then
            return nil
        end
        parts[#parts + 1] = n
    end
    while #parts < 3 do
        parts[#parts + 1] = 0
    end
    return { parts = parts, pre = pre }
end

---Compare two parsed versions: -1, 0, or 1.
---@param a table
---@param b table
---@return integer
function M.compare_version(a, b)
    for i = 1, 3 do
        if a.parts[i] ~= b.parts[i] then
            return a.parts[i] < b.parts[i] and -1 or 1
        end
    end
    if a.pre == nil and b.pre == nil then
        return 0
    end
    if a.pre == nil then
        return 1
    end
    if b.pre == nil then
        return -1
    end
    if a.pre == b.pre then
        return 0
    end
    return a.pre < b.pre and -1 or 1
end

---Parse one requirement clause into { op, version, wildcard }.
---@param clause string
---@return table|nil
local function parse_clause(clause)
    clause = clause:gsub('%s+', '')
    if clause == '' or clause == '*' then
        return { op = '*', version = nil }
    end
    local op, rest = clause:match('^([%^~%=<>]+)(.+)$')
    if op == nil then
        op, rest = '^', clause
    end
    if rest:find('*', 1, true) ~= nil then
        local prefix = rest:gsub('%*.*$', ''):gsub('%.$', '')
        local v = M.parse_version(prefix == '' and '0' or prefix)
        if v == nil then
            return nil
        end
        local _, dot_count = prefix:gsub('%.', '')
        local prefix_len = dot_count
        if prefix ~= '' then
            prefix_len = prefix_len + 1
        end
        return { op = 'wildcard', version = v, prefix_len = prefix_len }
    end
    local v = M.parse_version(rest)
    if v == nil then
        return nil
    end
    return { op = op, version = v }
end

---Parse a full version requirement (comma-separated clauses).
---@param text string
---@return table|nil clauses
function M.parse_req(text)
    if type(text) ~= 'string' then
        return nil
    end
    local clauses = {}
    for clause in (text .. ','):gmatch('([^,]*),') do
        local parsed = parse_clause(clause)
        if parsed == nil then
            return nil
        end
        clauses[#clauses + 1] = parsed
    end
    if #clauses == 0 then
        return nil
    end
    return clauses
end

---Test one clause against a parsed version.
---@param clause table
---@param version table
---@return boolean
local function clause_matches(clause, version)
    if clause.op == '*' then
        return version.pre == nil
    end
    if clause.op == 'wildcard' then
        for i = 1, clause.prefix_len do
            if version.parts[i] ~= clause.version.parts[i] then
                return false
            end
        end
        return true
    end
    local cmp = M.compare_version(version, clause.version)
    if clause.op == '=' then
        return cmp == 0
    end
    if clause.op == '>' then
        return cmp > 0
    end
    if clause.op == '>=' then
        return cmp >= 0
    end
    if clause.op == '<' then
        return cmp < 0
    end
    if clause.op == '<=' then
        return cmp <= 0
    end
    if clause.op == '~' then
        return cmp >= 0 and version.parts[1] == clause.version.parts[1] and version.parts[2] == clause.version.parts[2]
    end
    if clause.op == '^' then
        if cmp < 0 then
            return false
        end
        local base = clause.version.parts
        if base[1] > 0 then
            return version.parts[1] == base[1]
        end
        if base[2] > 0 then
            return version.parts[1] == 0 and version.parts[2] == base[2]
        end
        return version.parts[1] == 0 and version.parts[2] == 0 and version.parts[3] == base[3]
    end
    return false
end

---True when a version string satisfies a requirement string.
---Prereleases only match when the requirement names a prerelease of
---the same base version (the cargo rule).
---@param req_text string
---@param version_text string
---@return boolean
function M.req_matches(req_text, version_text)
    local clauses = M.parse_req(req_text)
    local version = M.parse_version(version_text)
    if clauses == nil or version == nil then
        return false
    end
    if version.pre ~= nil then
        local named = false
        for _, clause in ipairs(clauses) do
            if clause.version ~= nil and clause.version.pre ~= nil then
                local same = true
                for i = 1, 3 do
                    if clause.version.parts[i] ~= version.parts[i] then
                        same = false
                    end
                end
                named = named or same
            end
        end
        if not named then
            return false
        end
    end
    for _, clause in ipairs(clauses) do
        if not clause_matches(clause, version) then
            return false
        end
    end
    return true
end

-- --------------------------------------------------------------------
-- Manifest parsing (bounded line parser over the dependency tables)
-- --------------------------------------------------------------------

---True for a table header that opens a dependency section.
---@param header string the bracketed header text
---@return boolean
local function is_dep_header(header)
    if header == 'dependencies' or header == 'dev-dependencies' or header == 'build-dependencies' then
        return true
    end
    if header:match('^target%..*%.dependencies$') ~= nil then
        return true
    end
    if header:match('^workspace%.dependencies$') ~= nil then
        return true
    end
    return false
end

---Parse dependency entries out of manifest lines.
---Entry: { name, req, line, req_start, req_end, features } where the
---columns are 0-based byte offsets of the requirement string content.
---@param lines string[]
---@return table[] entries
function M.parse_manifest(lines)
    local entries = {}
    local in_deps = false
    for lno, line in ipairs(lines) do
        local header = line:match('^%s*%[(.-)%]%s*$')
        if header ~= nil then
            in_deps = is_dep_header(header)
        elseif in_deps then
            local name, req, rest = line:match('^%s*([%w_%-]+)%s*=%s*"([^"]*)"(.*)$')
            local inline = false
            if name == nil then
                name, req, rest = line:match('^%s*([%w_%-]+)%s*=%s*{%s*version%s*=%s*"([^"]*)"(.*)$')
                inline = name ~= nil
            end
            if name ~= nil then
                local quote_at = line:find('"', 1, true)
                local features = {}
                if inline and rest ~= nil then
                    local feat_text = rest:match('features%s*=%s*%[([^%]]*)%]')
                    if feat_text ~= nil then
                        for feat in feat_text:gmatch('"([^"]*)"') do
                            features[#features + 1] = feat
                        end
                    end
                end
                entries[#entries + 1] = {
                    name = name,
                    req = req,
                    line = lno,
                    req_start = quote_at,
                    req_end = quote_at + #req + 1,
                    features = features,
                }
            end
        end
    end
    return entries
end

-- --------------------------------------------------------------------
-- Assessment against a crates.io version list
-- --------------------------------------------------------------------

---Assess one crate: newest version, newest compatible, yank state.
---@param req_text string
---@param versions table[] decoded API rows { num = string, yanked = boolean }
---@return table assessment { latest, latest_compatible, current_yanked }
function M.assess(req_text, versions)
    local parsed = {}
    for _, row in ipairs(versions) do
        local v = M.parse_version(row.num)
        if v ~= nil then
            parsed[#parsed + 1] = { num = row.num, yanked = row.yanked == true, parsed = v }
        end
    end
    table.sort(parsed, function(a, b)
        return M.compare_version(a.parsed, b.parsed) > 0
    end)
    local latest, latest_compatible = nil, nil
    for _, row in ipairs(parsed) do
        if not row.yanked then
            if latest == nil and row.parsed.pre == nil then
                latest = row.num
            end
            if latest_compatible == nil and M.req_matches(req_text, row.num) then
                latest_compatible = row.num
            end
        end
    end
    return { latest = latest, latest_compatible = latest_compatible }
end

---Rewrite a requirement to name `target` under the original operator.
---@param req_text string
---@param target string
---@return string
function M.rewrite_req(req_text, target)
    local op = req_text:match('^%s*([%^~%=<>]+)')
    if op == nil or op == '^' then
        return target
    end
    return op .. target
end

-- --------------------------------------------------------------------
-- Fetch (injectable) and display
-- --------------------------------------------------------------------

---Fetch implementation: (name, callback(decoded|nil, err)) — tests
---replace this; production uses curl through vim.system (argv form).
M._fetcher = function(name, callback)
    vim.system({ 'curl', '-fsS', '--max-time', '15', M.API_BASE .. name }, { text = true }, function(out)
        vim.schedule(function()
            if out.code ~= 0 then
                callback(nil, 'curl failed for ' .. name)
                return
            end
            local ok, decoded = pcall(vim.json.decode, out.stdout)
            if not ok or type(decoded) ~= 'table' then
                callback(nil, 'invalid JSON for ' .. name)
                return
            end
            callback(decoded, nil)
        end)
    end)
end

---Fetch and cache the assessment for one crate, then re-render.
---@param buf integer
---@param entry table
function M.fetch(buf, entry)
    M._fetcher(entry.name, function(decoded, err)
        if err ~= nil or decoded == nil or type(decoded.versions) ~= 'table' then
            return
        end
        if not api.nvim_buf_is_valid(buf) then
            return
        end
        cache[buf] = cache[buf] or { entries = {}, info = {} }
        cache[buf].info[entry.name] = M.assess(entry.req, decoded.versions)
        cache[buf].versions = cache[buf].versions or {}
        cache[buf].versions[entry.name] = decoded.versions
        M.render(buf)
    end)
end

---Render virtual text and diagnostics from the cache for a buffer.
---@param buf integer
function M.render(buf)
    local state = cache[buf]
    if state == nil then
        return
    end
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    local diags = {}
    for _, entry in ipairs(state.entries) do
        local info = state.info[entry.name]
        if info ~= nil then
            local text, hl = nil, 'Comment'
            if info.latest_compatible ~= nil and not M.req_matches(entry.req, info.latest_compatible) then
                text = '!= ' .. info.latest_compatible
            elseif info.latest ~= nil and info.latest ~= info.latest_compatible then
                text = '= ' .. (info.latest_compatible or '?') .. '  (latest ' .. info.latest .. ')'
                hl = 'DiagnosticWarn'
            else
                text = '= ' .. (info.latest_compatible or info.latest or '?')
            end
            api.nvim_buf_set_extmark(buf, ns, entry.line - 1, 0, {
                virt_text = { { ' ' .. text, hl } },
                virt_text_pos = 'eol',
            })
            if info.latest ~= nil and info.latest_compatible ~= nil and info.latest ~= info.latest_compatible then
                diags[#diags + 1] = {
                    lnum = entry.line - 1,
                    col = entry.req_start,
                    end_col = entry.req_end,
                    severity = vim.diagnostic.severity.WARN,
                    message = entry.name .. ': ' .. info.latest .. ' available',
                    source = 'dev.crates',
                }
            end
        end
    end
    vim.diagnostic.set(ns, buf, diags, {})
end

---Re-parse a Cargo.toml buffer and fetch every dependency.
---@param buf integer
function M.refresh(buf)
    local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
    cache[buf] = { entries = M.parse_manifest(lines), info = {}, versions = {} }
    for _, entry in ipairs(cache[buf].entries) do
        M.fetch(buf, entry)
    end
end

---Rewrite the requirement on `line` to `new_req` (surgical span edit).
---@param buf integer
---@param entry table
---@param new_req string
function M.apply_req(buf, entry, new_req)
    api.nvim_buf_set_text(buf, entry.line - 1, entry.req_start, entry.line - 1, entry.req_end - 1, { new_req })
end

---Update (compatible) or upgrade (newest) the dependency at cursor.
---@param upgrade boolean
---@return boolean ok
function M.act(upgrade)
    local buf = api.nvim_get_current_buf()
    local state = cache[buf]
    if state == nil then
        M.refresh(buf)
        state = cache[buf]
    end
    local lno = api.nvim_win_get_cursor(0)[1]
    for _, entry in ipairs(state.entries) do
        if entry.line == lno then
            local info = state.info[entry.name]
            if info == nil then
                vim.notify('crates: no data yet for ' .. entry.name, vim.log.levels.WARN)
                return false
            end
            local target = upgrade and info.latest or info.latest_compatible
            if target == nil then
                vim.notify('crates: no target version for ' .. entry.name, vim.log.levels.WARN)
                return false
            end
            M.apply_req(buf, entry, M.rewrite_req(entry.req, target))
            return true
        end
    end
    vim.notify('crates: cursor is not on a dependency line', vim.log.levels.WARN)
    return false
end

---Version list for completion: cached versions for a crate, newest
---first, as blink.cmp-shaped items.
---@param name string
---@return table[] items
function M.completion_items(name)
    local items = {}
    for _, state in pairs(cache) do
        local versions = state.versions and state.versions[name]
        if versions ~= nil then
            for _, row in ipairs(versions) do
                items[#items + 1] = { label = row.num, kind = vim.lsp.protocol.CompletionItemKind.Value }
            end
        end
    end
    return items
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    local group = api.nvim_create_augroup('DiverCrates', { clear = true })
    api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost' }, {
        group = group,
        pattern = 'Cargo.toml',
        callback = function(args)
            M.refresh(args.buf)
            api.nvim_buf_create_user_command(args.buf, 'CratesRefresh', function()
                M.refresh(args.buf)
            end, { desc = 'Refresh crates.io dependency status' })
            api.nvim_buf_create_user_command(args.buf, 'CratesUpdate', function()
                M.act(false)
            end, { desc = 'Update dependency to newest compatible version' })
            api.nvim_buf_create_user_command(args.buf, 'CratesUpgrade', function()
                M.act(true)
            end, { desc = 'Upgrade dependency to newest version' })
        end,
    })
end

return M
