-- /qompassai/Diver/tests/completion/commit_gate.lua
-- Qompass AI Diver Completion Engine -- commit-characters gate
-- (Option B; COMMIT-CHARS-OPTIONS.md section 4). Headless.
--
-- Run from the repo root:
--   nvim --headless -u NONE -l tests/completion/commit_gate.lua
-- Exit code 0 = all hard checks pass. Sections:
--   A banked corpus: the ts_ls fixture carries commitCharacters on
--     >= 90% of its items (capture measured 52/52), with provenance.
--   B serve equality: over a type-out trace on the ts_ls corpus,
--     every served candidate's commit_chars equals the flattening
--     of the raw item's commitCharacters computed by an independent
--     predicate written in this test (strcharpart-based), at every
--     keystroke -- refilter preservation, proven mechanically.
--   C planted control: the corpus is mutated mid-trace (the
--     anchor's commitCharacters stripped, the provider's
--     allCommitCharacters changed). The stale window must still
--     serve the OLD values; after revalidation the anchor must
--     serve the NEW provider value -- and not before. A run in
--     which the mutation changes nothing reports UNVERIFIED.
--   D fabricated parity: hand-computed expected lines for
--     commit-character acceptances, entered through apply_done on
--     fabricated accept states. The accept state is the word-only
--     state: on this Neovim build core accepts FIRST (CompleteDone
--     fires with the buffer showing exactly the inserted word) and
--     inserts the commit character afterwards as ordinary input
--     (pty probe, COMMIT-CHARS-RECORD.md), so each case applies the
--     follow-through and then inserts the character at the cursor
--     the follow-through leaves. Cases: (a) plain item via '(',
--     (b) textEdit item via '.', (c) snippet item via '(' (the
--     banked rust ref snippet carries no tabstop markers; its
--     expansion is a plain body), (c2) a fabricated tabstop-bearing
--     snippet via '(' -- the character inserts at the first
--     tabstop, before its default text, which stays in the buffer
--     (the pty-driven built-in baseline composes identically on
--     this build; COMMIT-CHARS-RECORD.md), (d) the suppression
--     value: an
--     explicit empty per-item list serves commit_chars == '' even
--     with a provider default present (core treats '' as
--     no-commit; pty-probed).
--   E unit gates for the two spec-only sources (allCommitCharacters
--     and itemDefaults.commitCharacters incl. Replace/Merge): no
--     real server on the box exercises them, so these are verified
--     against hand-authored items only and are reported as
--     unit-verified, never fixture-verified.
--   F fetch-seam capture: a fake client whose response carries
--     itemDefaults + applyKind and whose provider carries
--     allCommitCharacters; fetch_client must resolve the entries'
--     commit_chars from those captures and return them as meta for
--     the cache record.

local root = vim.fn.getcwd()
package.path = package.path .. ';' .. root .. '/lua/?.lua;' .. root .. '/lua/?/init.lua'

local cache = require('utils.completion.cache')
local lsp_source = require('utils.completion.sources.lsp')
local matcher = require('utils.completion.matcher')

vim.opt.virtualedit = 'onemore'
vim.opt.swapfile = false

local CLIENT = 42
local failures = 0

---@param ok boolean
---@param msg string
local function check(ok, msg)
    if ok then
        print('PASS ' .. msg)
    else
        failures = failures + 1
        print('FAIL ' .. msg)
    end
end

---@param msg string
local function note(msg)
    print('NOTE ' .. msg)
end

---@param path string
---@return table
local function read_json(path)
    return vim.fn.json_decode(table.concat(vim.fn.readfile(path), '\n'))
end

--- Independent flattening predicate (the gate's own, NOT the
--- engine's): first character (codepoint) of each entry, via
--- strcharpart -- a different mechanism from the code under test.
---@param chars table|nil
---@return string|nil
local function flatten_independent(chars)
    if chars == nil then
        return nil
    end
    local parts = {}
    for i, ch in ipairs(chars) do
        parts[i] = vim.fn.strcharpart(ch, 0, 1)
    end
    return table.concat(parts)
end

---@param entries table[]
---@param label string
---@return table|nil
local function entry_by_label(entries, label)
    for _, e in ipairs(entries) do
        if e.item.label == label then
            return e
        end
    end
    return nil
end

---@param a table
---@param b table
---@return boolean set equality over string arrays
local function same_set(a, b)
    local seen = {}
    for _, v in ipairs(a) do
        seen[v] = true
    end
    for _, v in ipairs(b) do
        if not seen[v] then
            return false
        end
        seen[v] = nil
    end
    return next(seen) == nil
end

local fixture = read_json(root .. '/tests/completion/fixtures/ts_ls.json')
local lua_fixture = read_json(root .. '/tests/completion/fixtures/lua_ls.json')
local rust_fixture = read_json(root .. '/tests/completion/fixtures/rust.json')

-- Section A: banked corpus.
do
    local items = fixture.items
    local carrying = 0
    local sets_ok = true
    for _, item in ipairs(items) do
        if item.commitCharacters ~= nil then
            carrying = carrying + 1
            if not same_set(item.commitCharacters, { '.', ',', ';', '(' }) then
                sets_ok = false
            end
        end
    end
    local share = carrying / #items
    check(share >= 0.9, string.format('A: corpus coverage %.1f%% (%d/%d items carry commitCharacters, bar 90%%)',
        share * 100, carrying, #items))
    check(sets_ok, 'A: every carrying item serves the measured set { ".", ",", ";", "(" }')
    check(fixture.server == 'ts_ls' and fixture.anchor == 'charAt' and fixture.site ~= nil
        and fixture.site.line_text ~= nil, 'A: fixture provenance (server, anchor, site) present')
    check(fixture.captured ~= nil and fixture.captured.binary == 'typescript-language-server'
        and fixture.captured.version ~= nil, 'A: capture provenance (binary, version) banked')
    check(entry_by_label(lsp_source.normalize(CLIENT, items), 'charAt') ~= nil, 'A: anchor item present in corpus')
end

-- Section B: serve equality over a type-out trace.
do
    local entries = lsp_source.normalize(CLIENT, fixture.items, { support = true })
    local anchor_word = '.charAt'
    local queries = { '' }
    for k = 1, 6 do
        queries[#queries + 1] = ('charAt'):sub(1, k)
    end
    for k = 5, 1, -1 do
        queries[#queries + 1] = ('charAt'):sub(1, k)
    end
    local prev = nil
    local prev_q = nil
    local checked = 0
    local equal = true
    local anchor_always = true
    for _, q in ipairs(queries) do
        local served
        if prev == nil or #q <= #prev_q then
            served = matcher.filter(entries, q)
        else
            served = matcher.refilter(prev, q)
        end
        local anchor_seen = false
        for _, e in ipairs(served) do
            checked = checked + 1
            if lsp_source.to_complete(e).commit_chars ~= flatten_independent(e.item.commitCharacters) then
                equal = false
            end
            if e.word == anchor_word then
                anchor_seen = true
            end
        end
        if not anchor_seen then
            anchor_always = false
        end
        prev = served
        prev_q = q
    end
    check(checked > 0, 'B: served candidates were examined (' .. checked .. ' candidate-keystrokes)')
    check(equal, 'B: served commit_chars == independent flattening of the raw item at every keystroke')
    check(anchor_always, 'B: anchor survives every keystroke of the trace')
end

-- Section C: planted control (stale-cache shape, this field).
do
    local bufnr = 9300
    cache.clear(bufnr)
    local clock = 300000
    local function ctx(q, trigger)
        return {
            bufnr = bufnr,
            col = 10 + #q,
            line_nr = 7,
            line_prefix = 'const n = s.',
            query = q,
            tick = 3,
            trigger_char = trigger,
            word_start = 10,
        }
    end
    local function anchor_commit(entry, q)
        local served = matcher.filter(entry.entries, q)
        local anchor = entry_by_label(served, 'charAt')
        if anchor == nil then
            return nil
        end
        return lsp_source.to_complete(anchor).commit_chars
    end
    local entries_v1 = lsp_source.normalize(CLIENT, fixture.items, { support = true })
    cache.put(bufnr, {
        client_id = CLIENT,
        entries = entries_v1,
        fetched_ms = clock,
        incomplete = false,
        line_nr = 7,
        line_prefix = 'const n = s.',
        query = '',
        tick = 3,
        word_start = 10,
    })
    local entry = cache.get(bufnr, CLIENT)
    check(entry ~= nil and entry.all_commit == nil, 'C: v1 cache record carries the fetch-time capture (all_commit nil)')
    check(anchor_commit(entry, 'char') == '.,;(', 'C: v1 anchor serves its per-item commit_chars')
    for k = 1, 3 do
        local c = ctx(('charAt'):sub(1, k), nil)
        local action = cache.decide(entry, c, clock)
        check(action == 'refilter', 'C: setup k=' .. k .. ' refilters')
        cache.served(entry, c.query)
        clock = clock + 100
    end
    -- Mutate the server-side set: the anchor's per-item field is
    -- stripped and the provider now declares allCommitCharacters.
    local items_v2 = vim.fn.deepcopy(fixture.items)
    for _, item in ipairs(items_v2) do
        if item.label == 'charAt' then
            item.commitCharacters = nil
        end
    end
    local entries_v2 = lsp_source.normalize(CLIENT, items_v2, { all = { '!' }, support = true })
    -- The stale window: extension keystrokes still serve v1 values.
    local stale_ctx = ctx('char', nil)
    check(cache.decide(entry, stale_ctx, clock) == 'refilter', 'C: stale window still refilters (hazard is real)')
    check(anchor_commit(entry, 'char') == '.,;(', 'C: stale window serves the OLD commit_chars (mutation invisible)')
    -- Revalidation: a trigger character in a new context fetches.
    local trig = ctx('', '.')
    local action, reason = cache.decide(entry, trig, clock)
    check(action == 'fetch', 'C: revalidation fetches (reason: ' .. tostring(reason) .. ')')
    cache.put(bufnr, {
        all_commit = { '!' },
        client_id = CLIENT,
        entries = entries_v2,
        fetched_ms = clock,
        incomplete = false,
        line_nr = 7,
        line_prefix = 'const n = s.',
        query = '',
        tick = 3,
        word_start = 10,
    })
    local entry2 = cache.get(bufnr, CLIENT)
    check(entry2 ~= nil and entry2.all_commit ~= nil and entry2.all_commit[1] == '!',
        'C: v2 cache record carries the NEW fetch-time capture')
    check(anchor_commit(entry2, 'char') == '!', 'C: after revalidation the anchor serves the NEW provider value')
    local other = entry_by_label(matcher.filter(entry2.entries, 'char'), 'charCodeAt')
    check(other ~= nil and lsp_source.to_complete(other).commit_chars == '.,;(',
        'C: untouched items keep their per-item value over the new provider default')
    cache.clear(bufnr)
end

-- Section D: fabricated parity. A lua_ls client stands in for the
-- follow-through's encoding/resolve needs, as in live_test layer 1.
local bridge = { apply = nil, result = nil }
-- selene: allow(global_usage)
_G.DiverCommitGate = {
    run = function()
        if bridge.apply ~= nil then
            bridge.result = bridge.apply()
        end
    end,
}

---@param config table
---@param bufnr integer
---@return integer|nil
local function start_client(config, bufnr)
    local client_id = vim.lsp.start(config, { bufnr = bufnr })
    if client_id == nil then
        return nil
    end
    local ready = vim.wait(15000, function()
        local client = vim.lsp.get_client_by_id(client_id)
        return client ~= nil and client.initialized == true
    end, 100)
    if not ready then
        return nil
    end
    return client_id
end

---@param buf integer
---@param row integer 1-based
---@param text string single character to insert at the cursor
local function insert_at_cursor(buf, row, text)
    local col = vim.api.nvim_win_get_cursor(0)[2]
    vim.api.nvim_buf_set_text(buf, row - 1, col, row - 1, col, { text })
end

do
    local scratch = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(scratch)
    local lua_cfg = dofile(root .. '/lsp/lua_ls.lua')
    local client_id = start_client({
        cmd = lua_cfg.cmd,
        name = 'lua_ls',
        root_dir = root,
        settings = lua_cfg.settings,
    }, scratch)
    check(client_id ~= nil, 'D: lua_ls client started (follow-through stand-in)')

    if client_id ~= nil then
        -- (a) plain item accepted via '('.
        do
            local item = nil
            for _, e in ipairs(lsp_source.normalize(client_id, lua_fixture.items)) do
                if e.word == lua_fixture.anchor then
                    item = vim.fn.deepcopy(e.item)
                end
            end
            item.commitCharacters = { '(' }
            local entry = lsp_source.normalize(client_id, { item }, { support = true })[1]
            check(lsp_source.to_complete(entry).commit_chars == '(', 'D(a): served commit_chars == "("')
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            local accept_line = 'local x = vim.api.' .. lua_fixture.anchor
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, { accept_line })
            vim.api.nvim_win_set_cursor(0, { 1, #accept_line })
            local applied = lsp_source.apply_done(buf, entry, {
                fetch_query = '',
                row = 1,
                word = lua_fixture.anchor,
                word_start = 18,
            })
            check(applied == true, 'D(a): apply_done accepted the plain item')
            local line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
            check(line == accept_line, 'D(a): follow-through line == accept line')
            insert_at_cursor(buf, 1, '(')
            line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
            check(line == accept_line .. '(', 'D(a): commit character lands after the word, exactly once')
            vim.wait(700, function()
                return false
            end, 100)
            line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
            check(line == accept_line .. '(', 'D(a): line stable after resolve round-trip')
            vim.api.nvim_buf_delete(buf, { force = true })
        end

        -- (b) textEdit item accepted via '.' (trigger-character overlap).
        do
            local item = nil
            for _, e in ipairs(lsp_source.normalize(client_id, rust_fixture.items)) do
                if e.word == rust_fixture.anchor then
                    item = vim.fn.deepcopy(e.item)
                end
            end
            item.commitCharacters = { '.' }
            local entry = lsp_source.normalize(client_id, { item }, { support = true })[1]
            check(lsp_source.to_complete(entry).commit_chars == '.', 'D(b): served commit_chars == "."')
            local site_line = rust_fixture.site.line_text
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            local lines = {}
            for i = 1, 164 do
                lines[i] = ''
            end
            lines[164] = site_line
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.api.nvim_win_set_cursor(0, { 164, 43 + #rust_fixture.anchor })
            local applied = lsp_source.apply_done(buf, entry, {
                fetch_query = '',
                row = 164,
                word = rust_fixture.anchor,
                word_start = 43,
            })
            check(applied == true, 'D(b): apply_done accepted the textEdit item')
            local line = vim.api.nvim_buf_get_lines(buf, 163, 164, false)[1]
            check(line == site_line, 'D(b): follow-through restored the site line exactly')
            local cursor = vim.api.nvim_win_get_cursor(0)
            check(cursor[2] == 43 + #rust_fixture.anchor, 'D(b): follow-through leaves the cursor at the word end')
            insert_at_cursor(buf, 164, '.')
            line = vim.api.nvim_buf_get_lines(buf, 163, 164, false)[1]
            local expected = site_line:sub(1, 52) .. '.' .. site_line:sub(53)
            check(line == expected, 'D(b): commit character lands after the restored word, exactly once')
            if line ~= expected then
                print('  D(b) line:     ' .. tostring(line))
                print('  D(b) expected: ' .. expected)
            end
            vim.api.nvim_buf_delete(buf, { force = true })
        end

        -- (c) snippet item accepted via '(' (banked rust ref item;
        -- its body carries no tabstop markers). Runs inside one
        -- feedkeys burst, as live_test layer 1 C: 'a' enters insert
        -- at the accept column, <Cmd> runs the follow-through, then
        -- '(' is typed as ordinary insert input -- core's own order.
        do
            local item = nil
            for _, e in ipairs(lsp_source.normalize(client_id, rust_fixture.items)) do
                if e.word == 'ref' then
                    item = vim.fn.deepcopy(e.item)
                end
            end
            item.commitCharacters = { '(' }
            local entry = lsp_source.normalize(client_id, { item }, { support = true })[1]
            check(lsp_source.to_complete(entry).commit_chars == '(', 'D(c): served commit_chars == "("')
            local site_line = rust_fixture.site.line_text
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            local lines = {}
            for i = 1, 164 do
                lines[i] = ''
            end
            lines[164] = site_line:sub(1, 43) .. 'ref' .. site_line:sub(43 + #rust_fixture.anchor + 1)
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
            vim.api.nvim_win_set_cursor(0, { 164, 45 })
            bridge.result = nil
            bridge.apply = function()
                return lsp_source.apply_done(buf, entry, {
                    fetch_query = '',
                    row = 164,
                    word = 'ref',
                    word_start = 43,
                })
            end
            local keys = vim.api.nvim_replace_termcodes('a<Cmd>lua DiverCommitGate.run()<CR>(<Esc>', true, false, true)
            vim.api.nvim_feedkeys(keys, 'nx', false)
            bridge.apply = nil
            check(bridge.result == true, 'D(c): apply_done accepted the snippet item')
            local line = vim.api.nvim_buf_get_lines(buf, 163, 164, false)[1]
            local expected = '    let value = &object.get(field).cloned()' .. '(' .. site_line:sub(53)
            check(line == expected, 'D(c): snippet expanded, receiver deleted, commit character after the body, exactly once')
            if line ~= expected then
                print('  D(c) line:     ' .. tostring(line))
                print('  D(c) expected: ' .. expected)
            end
            vim.api.nvim_buf_delete(buf, { force = true })
        end

        -- (c2) fabricated tabstop-bearing snippet accepted via '('.
        -- The follow-through expands the snippet inside the burst;
        -- the typed character then inserts at the first tabstop,
        -- before its default text: the default is NOT selected for
        -- replacement on this build's expansion path, measured on
        -- the pty-driven built-in baseline, which composes the
        -- identical line (COMMIT-CHARS-RECORD.md).
        do
            local item = {
                commitCharacters = { '(' },
                insertText = 'foo(${1:bar})',
                insertTextFormat = 2,
                label = 'probe',
            }
            local entry = lsp_source.normalize(client_id, { item }, { support = true })[1]
            local buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_set_current_buf(buf)
            vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'x = probe' })
            vim.api.nvim_win_set_cursor(0, { 1, 8 })
            bridge.result = nil
            bridge.apply = function()
                return lsp_source.apply_done(buf, entry, {
                    fetch_query = '',
                    row = 1,
                    word = 'probe',
                    word_start = 4,
                })
            end
            local keys = vim.api.nvim_replace_termcodes('a<Cmd>lua DiverCommitGate.run()<CR>(<Esc>', true, false, true)
            vim.api.nvim_feedkeys(keys, 'nx', false)
            bridge.apply = nil
            check(bridge.result == true, 'D(c2): apply_done accepted the tabstop snippet item')
            local line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]
            check(line == 'x = foo((bar)', 'D(c2): character inserts at the first tabstop before its default, exactly once (baseline-identical composition)')
            if line ~= 'x = foo((bar)' then
                print('  D(c2) line:     ' .. tostring(line))
                print('  D(c2) expected: x = foo((bar)')
            end
            vim.api.nvim_buf_delete(buf, { force = true })
        end

        -- (d) suppression value, serve side.
        do
            local empty = lsp_source.normalize(CLIENT, {
                { commitCharacters = {}, label = 'xray' },
            }, { all = { 'x' }, support = true })[1]
            local served = lsp_source.to_complete(empty)
            check(served.commit_chars == '', 'D(d): explicit empty per-item list serves commit_chars == "" over a provider default')
            local absent = lsp_source.normalize(CLIENT, {
                { label = 'xray' },
            }, { all = { 'x' }, support = true })[1]
            check(lsp_source.to_complete(absent).commit_chars == 'x', 'D(d): absent per-item field falls back to the provider default')
        end
    end
end

-- Section E: unit gates for the spec-only sources. Hand-authored
-- items only; these results are UNIT-verified by construction.
do
    local function served(item, ctx)
        local entry = lsp_source.normalize(CLIENT, { item }, ctx)[1]
        return lsp_source.to_complete(entry).commit_chars
    end
    check(served({ label = 'a1' }, { all = { 'x', 'y' }, support = true }) == 'xy',
        'E: allCommitCharacters applies when an item carries no field')
    check(served({ commitCharacters = { 'a' }, label = 'a2' }, { all = { 'x' }, support = true }) == 'a',
        'E: per-item field overrides allCommitCharacters')
    check(served({ commitCharacters = {}, label = 'a3' }, { all = { 'x' }, support = true }) == '',
        'E: explicit empty per-item list suppresses allCommitCharacters')
    check(served({ label = 'a4' }, { defaults = { 'd' }, support = true }) == 'd',
        'E: itemDefaults (Replace) applies when an item carries no field')
    check(served({ commitCharacters = { 'a' }, label = 'a5' }, { defaults = { 'd' }, support = true }) == 'a',
        'E: itemDefaults (Replace) yields to the per-item field')
    check(served({ commitCharacters = {}, label = 'a6' }, { all = { 'x' }, defaults = { 'd' }, support = true }) == '',
        'E: explicit empty per-item list suppresses itemDefaults and allCommitCharacters')
    check(served({ commitCharacters = { 'a' }, label = 'a7' },
        { apply_kind = { commitCharacters = 2 }, defaults = { 'd' }, support = true }) == 'ad',
        'E: itemDefaults (Merge) appends defaults after the per-item entries')
    check(served({ label = 'a8' }, { apply_kind = { commitCharacters = 2 }, defaults = { 'd' }, support = true }) == 'd',
        'E: itemDefaults (Merge) supplies the set when the item carries none')
    check(served({ commitCharacters = {}, label = 'a9' },
        { apply_kind = { commitCharacters = 2 }, defaults = { 'd' }, support = true }) == 'd',
        'E: itemDefaults (Merge) extends even an explicit empty per-item list (runtime semantics)')
    check(served({ label = 'b1' }, { all = { 'x' }, defaults = { 'd' }, support = true }) == 'd',
        'E: itemDefaults-derived value beats allCommitCharacters')
    check(served({ commitCharacters = { 'a' }, label = 'b2' }, { all = { 'x' }, support = false }) == 'x',
        'E: without commitCharactersSupport the per-item field is ignored (runtime parity)')
    check(served({ commitCharacters = { 'a' }, label = 'b3' }, { support = false }) == nil,
        'E: without support and without a provider default, nothing is served')
    check(served({ commitCharacters = { 'ab', 'c' }, label = 'b4' }, { support = true }) == 'ac',
        'E: flattening keeps the first codepoint of each entry')
    check(served({ commitCharacters = { 'éx' }, label = 'b5' }, { support = true }) == 'é',
        'E: flattening keeps a whole multibyte codepoint')
    check(served({ commitCharacters = { 'a' }, label = 'b6' }, nil) == nil,
        'E: nil fetch context serves no commit characters (pre-change behaviour)')
    note('E: sections E results are unit-verified only -- no real server on this box exercises these sources')
end

-- Section F: fetch-seam capture through a fake client.
do
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(buf)
    ---@param result table
    ---@param provider_all table|nil
    ---@param support boolean
    ---@return table fake client
    local function fake_client(result, provider_all, support)
        return {
            capabilities = {
                textDocument = {
                    completion = { completionItem = { commitCharactersSupport = support } },
                },
            },
            id = 4242,
            offset_encoding = 'utf-16',
            request = function(_, _, _, handler)
                handler(nil, result)
                return true
            end,
            server_capabilities = { completionProvider = { allCommitCharacters = provider_all } },
        }
    end
    ---@param client table
    ---@return table|nil entries, table|nil meta
    local function fetch(client)
        local got_entries, got_meta = nil, nil
        lsp_source.fetch_client(client, buf, { trigger_char = nil }, function(entries, err, _, meta)
            if err == nil then
                got_entries, got_meta = entries, meta
            end
        end)
        return got_entries, got_meta
    end
    local function by_label(entries, label)
        return entry_by_label(entries or {}, label)
    end
    local result_replace = {
        applyKind = { commitCharacters = 1 },
        isIncomplete = false,
        itemDefaults = { commitCharacters = { 'd' } },
        items = {
            { label = 'alpha' },
            { commitCharacters = { 'b' }, label = 'beta' },
        },
    }
    local entries, meta = fetch(fake_client(result_replace, { 'z' }, true))
    check(entries ~= nil and lsp_source.to_complete(by_label(entries, 'alpha')).commit_chars == 'd',
        'F: fetch seam -- itemDefaults (Replace) resolved onto the entry')
    check(entries ~= nil and lsp_source.to_complete(by_label(entries, 'beta')).commit_chars == 'b',
        'F: fetch seam -- per-item field wins over defaults and provider')
    check(meta ~= nil and meta.all_commit ~= nil and meta.all_commit[1] == 'z'
        and meta.item_defaults_commit ~= nil and meta.item_defaults_commit[1] == 'd',
        'F: fetch seam -- meta carries both captures for the cache record')
    local result_merge = {
        applyKind = { commitCharacters = 2 },
        isIncomplete = false,
        itemDefaults = { commitCharacters = { 'd' } },
        items = {
            { label = 'alpha' },
            { commitCharacters = { 'b' }, label = 'beta' },
        },
    }
    entries = fetch(fake_client(result_merge, { 'z' }, true))
    check(entries ~= nil and lsp_source.to_complete(by_label(entries, 'beta')).commit_chars == 'bd',
        'F: fetch seam -- itemDefaults (Merge) resolved onto the entry')
    entries = fetch(fake_client(result_replace, { 'z' }, false))
    check(entries ~= nil and lsp_source.to_complete(by_label(entries, 'alpha')).commit_chars == 'z'
        and lsp_source.to_complete(by_label(entries, 'beta')).commit_chars == 'z',
        'F: fetch seam -- without support both items fall back to the provider set')
    local entries_arr = fetch(fake_client({
        { commitCharacters = { 'g' }, label = 'gamma' },
    }, { 'z' }, true))
    check(entries_arr ~= nil and lsp_source.to_complete(by_label(entries_arr, 'gamma')).commit_chars == 'g',
        'F: fetch seam -- plain-array responses still resolve per-item values')
    vim.api.nvim_buf_delete(buf, { force = true })
end

print(string.format('COMMIT GATE RESULT: %s (%d hard failures)', failures == 0 and 'PASS' or 'FAIL', failures))
os.exit(failures == 0 and 0 or 1)
