-- /qompassai/Diver/lua/dev/command_sets.lua
-- :DiverCommandSets -- the config's user commands, organized into sets.
--
-- Plain words: diver defines several hundred user commands. They are
-- named <Set><Member> in PascalCase (:GitBlame, :SfMcpCall,
-- :PreviewHtml-style), and this module is the set listing the naming
-- scheme promises: `:DiverCommandSets` opens a scratch buffer with
-- every set and its live members; `:DiverCommandSets Git` shows one
-- set. Membership is computed from the commands actually registered in
-- the running session (nvim_get_commands), never from a copied list,
-- so the listing cannot drift from the config it describes.
--
-- The set taxonomy itself is data (SETS below, alphabetical). A
-- command joins the first set whose prefix list matches the longest
-- prefix of its name; unmatched commands land in Other, which is the
-- audit signal for a name that needs a set.
--
-- Source of record: the 2026-12-01 command audit
-- (~/workspace/diver-command-audit-20261201/CENSUS.md).
---@module 'dev.command_sets'

local M = {}

local api = vim.api

---@type { name: string, prefixes: string[], blurb: string }[]
local SETS = {
    { name = 'AI and agents', prefixes = { 'A2a', 'Acp', 'Agx', 'Ai', 'Hf', 'Mcp', 'Rose' }, blurb = 'rose, phlow/MCP, agent cards, Hugging Face' },
    { name = 'Android', prefixes = { 'Android' }, blurb = 'Android project actions (generated per action id)' },
    { name = 'Build and tools', prefixes = { 'Bootdev', 'Bsp', 'Cargo', 'Vulkan' }, blurb = 'cargo, build-server protocol, Vulkan toolchain' },
    { name = 'Comms', prefixes = { 'Aerc', 'Email', 'Mail', 'Neomutt' }, blurb = 'mail clients and composition' },
    { name = 'Data', prefixes = { 'DB', 'Duckdb', 'Mariadb', 'Mysql', 'Psql', 'Redis', 'Sqlite', 'Sql' }, blurb = 'database attach, query and inspection' },
    { name = 'Debug', prefixes = { 'Dbg', 'Debug', 'UnityDap' }, blurb = 'DAP sessions; Dbg* is the security-scanned debug bridge' },
    { name = 'Diver', prefixes = { 'Diver', 'Sync' }, blurb = 'the config itself: book, docs, tests, this listing' },
    { name = 'Formatting', prefixes = { 'Format', 'Qml' }, blurb = 'formatter management and invocation' },
    { name = 'Games and media tools', prefixes = { 'Aseprite', 'Blender', 'Games', 'Love2d', 'Robocode', 'Tic80', 'Unity', 'Unreal', 'Voidsprite', 'Wasm4' }, blurb = 'external game/media tool front ends' },
    { name = 'Git and VCS', prefixes = { 'Git', 'Gcommit', 'Ge', 'Gpull', 'Gpush', 'Jj' }, blurb = 'git and jujutsu; Gcommit/Ge/Gpull/Gpush are the short personal forms' },
    { name = 'LSP and diagnostics', prefixes = { 'Diagnostics', 'Lint', 'Linter', 'Lsp' }, blurb = 'language servers, linters, diagnostic views' },
    { name = 'Navigation and files', prefixes = { 'Dir', 'Explorer', 'LF', 'NativeFzf', 'Nav', 'Projects' }, blurb = 'file navigation, fuzzy finding, project switching' },
    { name = 'Neovim and plugins', prefixes = { 'EditQuery', 'Inspect', 'Lazy', 'Man', 'Nightfox', 'Open', 'TS', 'Tutor', 'UpdateRemotePlugins' }, blurb = 'stock runtime and plugin-provided commands' },
    { name = 'Preview and visual', prefixes = { 'CodeActionPreview', 'Image', 'Latex', 'Markdown', 'Pdf' }, blurb = 'rendering and preview: HTML/markdown, LaTeX, images, PDFs' },
    { name = 'Research and writing', prefixes = { 'Ama', 'Arxiv', 'Bib', 'Citation', 'Crossref', 'DoiBib', 'Journal', 'License', 'Manuscript', 'MedRxiv', 'OpenAlex', 'Orcid', 'PubMed', 'Research', 'Scholar', 'Submission', 'Watchlist', 'Wos', 'Zenodo', 'Zotero' }, blurb = 'papers, manuscripts, ORCID, watchlists, DOIs' },
    { name = 'Salesforce', prefixes = { 'Sf' }, blurb = 'Salesforce org and MCP bridge' },
    { name = 'Security and recon', prefixes = { 'Bounty', 'Docker', 'Ghidra', 'Pass', 'Recon', 'Security' }, blurb = 'bounty recon, pass, security audit surface' },
    { name = 'System and config', prefixes = { 'Align', 'Ansible', 'Apps', 'Cal', 'Code', 'Config', 'Data', 'Deadlines', 'Decor', 'Guard', 'Herd', 'Json', 'Lang', 'Mask', 'Notify', 'Pack', 'Perf', 'Personas', 'PushToPhone', 'Refactor', 'Review', 'Ssh', 'StartupProfile', 'Table', 'Tailscale', 'Tmux', 'Video' }, blurb = 'editor/system administration and misc utilities' },
    { name = 'Web', prefixes = { 'Cha', 'W3m' }, blurb = 'in-editor web browsing (plugin-provided)' },
}

local setup_done = false

---All prefixes across all sets, longest first so NativeFzf beats Nav.
---@return string[]
local function prefixes_by_length()
    local out = {}
    for i = 1, #SETS do
        for j = 1, #SETS[i].prefixes do
            out[#out + 1] = SETS[i].prefixes[j]
        end
    end
    table.sort(out, function(a, b)
        return #a > #b
    end)
    return out
end

---Group the session's registered user commands by set.
---@return table<string, string[]> by_set set name -> sorted command names
---@return string[] other commands matching no set
local function group_commands()
    local prefixes = prefixes_by_length()
    local owner = {}
    for i = 1, #SETS do
        for j = 1, #SETS[i].prefixes do
            owner[SETS[i].prefixes[j]] = SETS[i].name
        end
    end
    local by_set = {}
    local other = {}
    local names = vim.fn.getcompletion('', 'command')
    local cmds = api.nvim_get_commands({ builtin = false })
    for i = 1, #names do
        local name = names[i]
        if cmds[name] ~= nil then
            local placed = nil
            for j = 1, #prefixes do
                if name:sub(1, #prefixes[j]) == prefixes[j] then
                    placed = owner[prefixes[j]]
                    break
                end
            end
            if placed ~= nil then
                by_set[placed] = by_set[placed] or {}
                by_set[placed][#by_set[placed] + 1] = name
            else
                other[#other + 1] = name
            end
        end
    end
    return by_set, other
end

---Render the listing lines for one set (or all sets when nil).
---@param only string? set name to show alone
---@return string[] lines
---@return string? err
local function render(only)
    local by_set, other = group_commands()
    local lines = {}
    local function emit(set_name, blurb, members)
        lines[#lines + 1] = string.format('## %s (%d) -- %s', set_name, #members, blurb)
        for i = 1, #members do
            lines[#lines + 1] = '  :' .. members[i]
        end
        lines[#lines + 1] = ''
    end
    if only ~= nil then
        for i = 1, #SETS do
            if SETS[i].name:lower() == only:lower() then
                emit(SETS[i].name, SETS[i].blurb, by_set[SETS[i].name] or {})
                return lines, nil
            end
        end
        local valid = {}
        for i = 1, #SETS do
            valid[#valid + 1] = SETS[i].name
        end
        return lines, 'unknown set "' .. only .. '"; sets: ' .. table.concat(valid, ', ')
    end
    lines[#lines + 1] = '# Diver command sets (live session)'
    lines[#lines + 1] = ''
    for i = 1, #SETS do
        emit(SETS[i].name, SETS[i].blurb, by_set[SETS[i].name] or {})
    end
    if #other > 0 then
        emit('Other', 'no set prefix matched; candidates for a set or a rename', other)
    end
    return lines, nil
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    api.nvim_create_user_command('DiverCommandSets', function(opts)
        local only = opts.args ~= '' and opts.args or nil
        local lines, err = render(only)
        if err ~= nil then
            vim.notify('DiverCommandSets: ' .. err, vim.log.levels.ERROR)
            return
        end
        local buf = api.nvim_create_buf(false, true)
        api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].buftype = 'nofile'
        vim.bo[buf].filetype = 'markdown'
        vim.bo[buf].modifiable = false
        api.nvim_set_current_buf(buf)
    end, {
        nargs = '?',
        complete = function(arg_lead)
            local out = {}
            for i = 1, #SETS do
                if SETS[i].name:lower():find(arg_lead:lower(), 1, true) == 1 then
                    out[#out + 1] = SETS[i].name
                end
            end
            return out
        end,
        desc = 'List user commands organized into their sets',
    })
end

return M
