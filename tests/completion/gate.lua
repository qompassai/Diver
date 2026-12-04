-- /qompassai/Diver/tests/completion/gate.lua
-- Qompass AI Diver Completion Engine -- Phase 1 gate (headless).
--
-- Run from the repo root:
--   nvim --headless -u NONE -l tests/completion/gate.lua
-- Exit code 0 = all hard checks pass. Sections:
--   A matcher correctness against the banked Phase 0 traces
--     (tests/completion/fixtures/): incremental refilter must equal
--     full filter at every keystroke; the target must survive every
--     keystroke; rust/wgsl match counts must reproduce Phase 0
--     exactly (lua_ls counts are reported, not gated -- the corpus
--     drifted slightly between captures, total unchanged).
--   B refilter share: the real cache.decide, driven over each trace
--     (trigger, type-out, backspaces, retype) with a counting fake
--     fetcher, must serve >= 90% of keystrokes without a fetch.
--   C per-keystroke cost: p95 <= 1 ms on the trace corpora, and
--     p95 <= 2 ms for a full filter over a synthetic 20k set (the
--     plan's Phase 2 scale bar, adopted here as the Phase 1 budget).
--   D stale-cache control: the fixture set is mutated mid-trace;
--     the stale window must be VISIBLE (old set still served), and
--     the revalidation paths (new trigger context, staleness clock)
--     must catch it.
--   E kill flag: flag unset => setup()/attach() refuse and leave
--     the buffer byte-identical in wiring; flag set => the positive
--     control attaches.

local root = vim.fn.getcwd()
package.path = package.path .. ';' .. root .. '/lua/?.lua;' .. root .. '/lua/?/init.lua'

local cache = require('utils.completion.cache')
local completion = require('utils.completion')
local limits = require('utils.completion.limits')
local lsp_source = require('utils.completion.sources.lsp')
local matcher = require('utils.completion.matcher')

local CLIENT = 42
local SERVERS = { 'lua_ls', 'rust', 'wgsl' }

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

---@param server string
---@return table[] entries, table fixture
local function entries_for(server)
    local fixture = read_json(root .. '/tests/completion/fixtures/' .. server .. '.json')
    return lsp_source.normalize(CLIENT, fixture.items), fixture
end

---@param ranked table[]
---@param word string
---@return integer|nil 1-based rank of `word` in `ranked`
local function rank_of(ranked, word)
    for i, e in ipairs(ranked) do
        if e.word == word then
            return i
        end
    end
    return nil
end

---@param a table[]
---@param b table[]
---@return boolean true when both lists carry the same words in order
local function same_words(a, b)
    if #a ~= #b then
        return false
    end
    for i = 1, #a do
        if a[i].word ~= b[i].word then
            return false
        end
    end
    return true
end

---@param values number[]
---@return number the 95th percentile
local function p95(values)
    local sorted = {}
    for i, v in ipairs(values) do
        sorted[i] = v
    end
    table.sort(sorted)
    return sorted[math.max(1, math.ceil(0.95 * #sorted))]
end

local traces = read_json(root .. '/tests/completion/fixtures/traces.json')
local key_costs = {}

-- Section A: matcher correctness against the Phase 0 traces.
for _, server in ipairs(SERVERS) do
    local entries, fixture = entries_for(server)
    local trace = traces[server]
    check(#entries == trace.corpus_count, server .. ': fixture corpus == Phase 0 corpus (' .. #entries .. ')')
    check(fixture.is_incomplete == trace.corpus_is_incomplete, server .. ': fixture isIncomplete matches trace')
    local query = trace.anchor:sub(1, #trace.per_key)
    local prev = nil
    local rank_deltas = 0
    for _, step in ipairs(trace.per_key) do
        local q = query:sub(1, step.k)
        local t0 = vim.uv.hrtime()
        local full = matcher.filter(entries, q)
        key_costs[#key_costs + 1] = (vim.uv.hrtime() - t0) / 1e6
        local incr = prev == nil and full or matcher.refilter(prev, q)
        check(same_words(incr, full), server .. ' k=' .. step.k .. ': incremental refilter == full filter')
        local rank = rank_of(full, trace.anchor)
        check(rank ~= nil, server .. ' k=' .. step.k .. ': target survives')
        if server == 'lua_ls' then
            if #full ~= step.matches then
                note(server .. ' k=' .. step.k .. ': count ' .. #full .. ' vs Phase 0 ' .. step.matches .. ' (corpus drift)')
            end
        else
            check(#full == step.matches, server .. ' k=' .. step.k .. ': count reproduces Phase 0 (' .. #full .. ')')
        end
        if rank ~= nil and rank ~= step.target_rank then
            rank_deltas = rank_deltas + 1
        end
        prev = full
    end
    note(server .. ': target-rank deltas vs Phase 0 at ' .. rank_deltas .. '/' .. #trace.per_key
        .. ' keystrokes (deterministic tie-break: score desc, server index asc; Phase 0 prototype sorted unstably)')
end

-- Section B: refilter share through the real cache.decide.
for idx, server in ipairs(SERVERS) do
    local entries = entries_for(server)
    local trace = traces[server]
    local query = trace.anchor:sub(1, #trace.per_key)
    local bufnr = 9100 + idx
    cache.clear(bufnr)
    local clock = 100000
    local fetches, serves = 0, 0
    local function ctx(q, trigger)
        return {
            bufnr = bufnr,
            col = 10 + #q,
            line_nr = 7,
            line_prefix = 'x = obj.',
            query = q,
            tick = 3,
            trigger_char = trigger,
            word_start = 10,
        }
    end
    local function step(c)
        serves = serves + 1
        local entry = cache.get(bufnr, CLIENT)
        local action = cache.decide(entry, c, clock)
        if action == 'fetch' then
            fetches = fetches + 1
            cache.put(bufnr, {
                client_id = CLIENT,
                entries = entries,
                fetched_ms = clock,
                incomplete = true,
                line_nr = c.line_nr,
                line_prefix = c.line_prefix,
                query = c.query,
                tick = c.tick,
                word_start = c.word_start,
            })
        else
            cache.served(entry, c.query)
        end
        clock = clock + 100
    end
    step(ctx('', '.'))
    for k = 1, #query do
        step(ctx(query:sub(1, k), nil))
    end
    for k = #query - 1, 1, -1 do
        step(ctx(query:sub(1, k), nil))
    end
    for k = 2, #query do
        step(ctx(query:sub(1, k), nil))
    end
    local share = (serves - fetches) / serves
    check(share >= 0.9, string.format('%s: refilter share %.1f%% (%d/%d keystrokes, %d fetches)',
        server, share * 100, serves - fetches, serves, fetches))
    cache.clear(bufnr)
end

-- Section C: per-keystroke cost.
local trace_p95 = p95(key_costs)
check(trace_p95 <= 1.0, string.format('cost: trace-corpus filter p95 %.3f ms <= 1 ms', trace_p95))
local synthetic = {}
for i = 1, 20000 do
    local w = 'sym_' .. i .. '_handler'
    local mlo, mhi = matcher.presence(w)
    synthetic[i] = { client_id = CLIENT, item = {}, kind = 0, lower = w:lower(), mask_hi = mhi, mask_lo = mlo, text = w, word = w }
end
local synth_costs = {}
for run = 1, 30 do
    local q = 'sym_' .. (run * 37 % 9000 + 1000)
    local t0 = vim.uv.hrtime()
    matcher.filter(synthetic, q)
    synth_costs[#synth_costs + 1] = (vim.uv.hrtime() - t0) / 1e6
end
local synth_p95 = p95(synth_costs)
check(synth_p95 <= 2.0, string.format('cost: 20k full filter p95 %.3f ms <= 2 ms', synth_p95))
local chain0 = vim.uv.hrtime()
local chain = matcher.filter(synthetic, 'sym_1')
chain = matcher.refilter(chain, 'sym_12')
chain = matcher.refilter(chain, 'sym_123')
local chain_ms = (vim.uv.hrtime() - chain0) / 1e6
note(string.format('cost: 20k filter+2 refilters chain %.3f ms total, %d survivors', chain_ms, #chain))

-- Section D: stale-cache control (rust trace).
do
    local entries = entries_for('rust')
    local trace = traces['rust']
    local query = trace.anchor:sub(1, #trace.per_key)
    local bufnr = 9200
    cache.clear(bufnr)
    local clock = 200000
    local function ctx(q, trigger, line_nr, prefix)
        return {
            bufnr = bufnr,
            col = 10 + #q,
            line_nr = line_nr or 7,
            line_prefix = prefix or 'x = obj.',
            query = q,
            tick = 3,
            trigger_char = trigger,
            word_start = 10,
        }
    end
    cache.put(bufnr, {
        client_id = CLIENT,
        entries = entries,
        fetched_ms = clock,
        incomplete = true,
        line_nr = 7,
        line_prefix = 'x = obj.',
        query = '',
        tick = 3,
        word_start = 10,
    })
    local entry = cache.get(bufnr, CLIENT)
    for k = 1, 5 do
        local c = ctx(query:sub(1, k), nil)
        local action = cache.decide(entry, c, clock)
        check(action == 'refilter', 'stale control setup: k=' .. k .. ' refilters')
        cache.served(entry, c.query)
        clock = clock + 100
    end
    -- Mutate the server-side set: the anchor vanishes, a probe appears.
    local mutated = {}
    for _, e in ipairs(entries) do
        if e.word ~= trace.anchor then
            mutated[#mutated + 1] = e
        end
    end
    mutated[#mutated + 1] = { client_id = CLIENT, item = { label = 'zz_gate_probe' }, kind = 0, text = 'zz_gate_probe', word = 'zz_gate_probe' }
    -- The stale window: extension keystrokes still serve the OLD set.
    local stale_ctx = ctx(query:sub(1, 6), nil)
    local stale_action = cache.decide(entry, stale_ctx, clock)
    check(stale_action == 'refilter', 'stale window: decide still refilters (the hazard is real, not hypothetical)')
    local stale_served = matcher.filter(entry.entries, stale_ctx.query)
    check(rank_of(stale_served, trace.anchor) ~= nil, 'stale window: vanished anchor still served from cache')
    check(rank_of(matcher.filter(entry.entries, 'zz'), 'zz_gate_probe') == nil, 'stale window: new probe not yet served')
    -- Revalidation 1: a trigger character in a new context fetches.
    local trig_ctx = ctx('', '.', 99, 'y = other.')
    local trig_action, trig_reason = cache.decide(entry, trig_ctx, clock)
    check(trig_action == 'fetch', 'revalidation: trigger in new context fetches (reason: ' .. tostring(trig_reason) .. ')')
    cache.put(bufnr, {
        client_id = CLIENT,
        entries = mutated,
        fetched_ms = clock,
        incomplete = true,
        line_nr = trig_ctx.line_nr,
        line_prefix = trig_ctx.line_prefix,
        query = '',
        tick = 3,
        word_start = 10,
    })
    check(rank_of(matcher.filter(mutated, query), trace.anchor) == nil, 'caught: anchor gone after revalidation fetch')
    check(rank_of(matcher.filter(mutated, 'zz'), 'zz_gate_probe') ~= nil, 'caught: probe served after revalidation fetch')
    -- Revalidation 2: the staleness clock forces a fetch on an
    -- otherwise identical context.
    local fresh = cache.get(bufnr, CLIENT)
    local same_ctx = ctx('', nil, 99, 'y = other.')
    local clock_action, clock_reason = cache.decide(fresh, same_ctx, clock + limits.STALE_MS + 1)
    check(clock_action == 'fetch' and clock_reason == 'stale', 'revalidation: staleness clock fetches (reason: ' .. tostring(clock_reason) .. ')')
    cache.clear(bufnr)
end

-- Section E: kill flag.
do
    vim.g.diver_completion_engine = nil
    check(completion.setup() == false, 'kill flag: setup() refuses with flag unset')
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].completefunc = 'v:lua.vim.lsp.omnifunc'
    local fake_client = {
        id = 777,
        supports_method = function(_, _, _)
            return true
        end,
    }
    check(completion.attach(fake_client, buf) == false, 'kill flag: attach() refuses with flag unset')
    check(vim.bo[buf].completefunc == 'v:lua.vim.lsp.omnifunc', 'kill flag: completefunc untouched')
    local ok_autocmds, autocmds = pcall(vim.api.nvim_get_autocmds, { group = 'DiverCompletion' .. buf })
    check(not ok_autocmds or #autocmds == 0, 'kill flag: no engine autocmds created')
    -- selene: allow(global_usage)
    check(_G.DiverCompletion == nil, 'kill flag: no global exposed')
    -- Positive control: with the flag set, the same calls attach.
    vim.g.diver_completion_engine = true
    check(completion.setup() == true, 'control: setup() arms with flag set')
    check(completion.attach(fake_client, buf) == true, 'control: attach() succeeds with flag set')
    check(vim.bo[buf].completefunc == 'v:lua.DiverCompletion.completefunc', 'control: completefunc wired')
    completion.detach(buf)
    check(vim.bo[buf].completefunc == '', 'control: detach unwires completefunc')
    vim.g.diver_completion_engine = nil
    vim.api.nvim_buf_delete(buf, { force = true })
end

print(string.format('GATE RESULT: %s (%d hard failures)', failures == 0 and 'PASS' or 'FAIL', failures))
os.exit(failures == 0 and 0 or 1)
