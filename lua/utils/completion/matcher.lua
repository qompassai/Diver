-- /qompassai/Diver/lua/utils/completion/matcher.lua
-- Qompass AI Diver Completion Engine Matcher
--
-- Stage-1 matcher: a single-pass subsequence scan with word-boundary and
-- consecutive-run bonuses (the algorithm measured in the completion
-- engine study, PLAN.md section 5). Stage 2 (Smith-Waterman re-rank)
-- and frecency are Phase 2; this module is deliberately only stage 1.
--
-- Entries are plain tables with a `text` field (the string matched
-- against) and, when the source provides it, a `lower` field holding
-- text:lower() computed once at normalisation time: the lowered path
-- then needs a single string.find per query character instead of a
-- case-twin pair (measured ~40% faster at 20k entries), while word
-- boundaries are still read from the original text, so scores are
-- identical on both paths. Entries may also carry presence masks
-- (M.presence): a per-entry bit set over [a-z0-9_] of the lowered
-- text. A query whose tracked characters are not all present cannot
-- be a subsequence, so masked entries are rejected with two bit
-- operations instead of a scan; survivors are scored exactly as
-- before, so the prefilter changes no result. Results are ranked by score descending;
-- ties keep the incoming order (server order), so ranking is
-- deterministic -- the Phase 0 prototype sorted without a tie-break
-- and its short-prefix ranks are not reproducible for exactly that
-- reason.
---@module 'utils.completion.matcher'

local M = {}

--- The matchable name of a label: any `(...)` signature suffix and
--- trailing whitespace stripped. Servers such as lua_ls label items
--- with their full signature (`nvim_get_current_line()`); the text a
--- user completes against is the bare name.
---@param label string
---@return string
function M.bare(label)
    return (label:gsub('%(.*$', ''):gsub('%s+$', ''))
end

---@param s string
---@param i integer byte index into `s`
---@return boolean
local function is_boundary(s, i)
    if i == 1 then
        return true
    end
    local prev = s:byte(i - 1)
    local cur = s:byte(i)
    if prev == 95 or prev == 45 or prev == 46 then -- _ - .
        return true
    end
    if prev >= 97 and prev <= 122 and cur >= 65 and cur <= 90 then -- lower -> upper
        return true
    end
    return false
end

--- The find targets for one query byte: the byte itself and, for
--- letters, its case twin (matching is case-insensitive).
---@param qb integer query byte
---@return string char, string|nil twin
local function query_chars(qb)
    if qb >= 65 and qb <= 90 then
        return string.char(qb), string.char(qb + 32)
    end
    if qb >= 97 and qb <= 122 then
        return string.char(qb), string.char(qb - 32)
    end
    return string.char(qb), nil
end

--- Score with the query pre-extracted into find targets. The scan
--- jumps between successive query characters with string.find (C
--- speed) instead of stepping byte by byte in Lua: at 20k entries
--- the byte loop was the measured hot spot. The jumps land on the
--- same greedy left-to-right positions the byte loop found, so
--- scores are unchanged.
---@param qchars table[] per query byte: { char = string, twin = string|nil }
---@param qlen integer
---@param text string
---@return number|nil score, or nil when the query is not a subsequence
local function score_chars(qchars, qlen, text)
    if qlen == 0 then
        return 0
    end
    local score = 0
    local prev_pos = 0
    local from = 1
    for qi = 1, qlen do
        local target = qchars[qi]
        local pos = text:find(target.char, from, true)
        if target.twin ~= nil then
            local twin_pos = text:find(target.twin, from, true)
            if twin_pos ~= nil and (pos == nil or twin_pos < pos) then
                pos = twin_pos
            end
        end
        if pos == nil then
            return nil
        end
        local w = 1
        if is_boundary(text, pos) then
            w = 2
        end
        if qi > 1 and pos == prev_pos + 1 then
            w = w + 0.5
        end
        score = score + w
        prev_pos = pos
        from = pos + 1
    end
    return score
end

--- Score with the query and text pre-lowered: one plain find per
--- query character, boundaries read from the original `text`. The
--- greedy left-to-right positions are the same ones score_chars
--- finds (lowering changes no byte positions), so the score is
--- identical to the case-twin path.
---@param lchars string[] per query byte: the lowered character
---@param qlen integer
---@param text string original text (boundary detection)
---@param lowered string text:lower()
---@return number|nil score, or nil when the query is not a subsequence
local function score_lowered(lchars, qlen, text, lowered)
    if qlen == 0 then
        return 0
    end
    local score = 0
    local prev_pos = 0
    local from = 1
    for qi = 1, qlen do
        local pos = lowered:find(lchars[qi], from, true)
        if pos == nil then
            return nil
        end
        local w = 1
        if is_boundary(text, pos) then
            w = 2
        end
        if qi > 1 and pos == prev_pos + 1 then
            w = w + 0.5
        end
        score = score + w
        prev_pos = pos
        from = pos + 1
    end
    return score
end

--- Presence masks over the lowered text: bit sets of the tracked
--- symbols [a-z] (lo bits 0-25), [_] (lo bit 26), [0-3] (lo bits
--- 27-30) and [4-9] (hi bits 0-5). Symbols outside the tracked set
--- are simply absent from both masks and are left to the scan.
---@param lowered string text:lower()
---@return integer mask_lo
---@return integer mask_hi
function M.presence(lowered)
    local bit = require('bit')
    local lo, hi = 0, 0
    for i = 1, #lowered do
        local b = lowered:byte(i)
        if b >= 97 and b <= 122 then
            lo = bit.bor(lo, bit.lshift(1, b - 97))
        elseif b == 95 then
            lo = bit.bor(lo, bit.lshift(1, 26))
        elseif b >= 48 and b <= 51 then
            lo = bit.bor(lo, bit.lshift(1, 27 + b - 48))
        elseif b >= 52 and b <= 57 then
            hi = bit.bor(hi, bit.lshift(1, b - 52))
        end
    end
    return lo, hi
end

--- Score `query` as a case-insensitive subsequence of `text`.
---@param query string
---@param text string
---@return number|nil score, or nil when `query` is not a subsequence
function M.score(query, text)
    local qchars = {}
    for i = 1, #query do
        local char, twin = query_chars(query:byte(i))
        qchars[i] = { char = char, twin = twin }
    end
    return score_chars(qchars, #query, text)
end

--- Rank `entries` against `query`. An empty query serves the entries
--- in their incoming (server) order, unscored.
---@param entries table[] each with a `text` field
---@param query string
---@return table[] ranked subset of `entries`
local function rank(entries, query)
    if query == '' then
        local out = {}
        for i, entry in ipairs(entries) do
            out[i] = entry
        end
        return out
    end
    local qchars = {}
    local lchars = {}
    local lquery = query:lower()
    for i = 1, #query do
        local char, twin = query_chars(query:byte(i))
        qchars[i] = { char = char, twin = twin }
        lchars[i] = lquery:sub(i, i)
    end
    local qlo, qhi = M.presence(lquery)
    local bit = require('bit')
    -- Counting sort, not a comparator sort: every per-character
    -- weight is 1, 2 or +0.5, so score * 2 is an exact integer key
    -- with at most 5 * #query distinct values. Entries are appended
    -- to their bucket in incoming order, which makes the sort stable
    -- by construction -- score descending, ties in server order --
    -- and removes the comparator-call cost that dominated when a
    -- short query matched most of a 20k set.
    local buckets = {}
    local max_key = 0
    for _, entry in ipairs(entries) do
        local sc
        if
            entry.mask_lo ~= nil
            and (bit.band(entry.mask_lo, qlo) ~= qlo or bit.band(entry.mask_hi, qhi) ~= qhi)
        then
            sc = nil
        elseif type(entry.lower) == 'string' then
            sc = score_lowered(lchars, #query, entry.text, entry.lower)
        else
            sc = score_chars(qchars, #query, entry.text)
        end
        if sc then
            local key = math.floor(sc * 2 + 0.5)
            local bucket = buckets[key]
            if bucket == nil then
                bucket = {}
                buckets[key] = bucket
            end
            bucket[#bucket + 1] = entry
            if key > max_key then
                max_key = key
            end
        end
    end
    local out = {}
    for key = max_key, 0, -1 do
        local bucket = buckets[key]
        if bucket ~= nil then
            for _, entry in ipairs(bucket) do
                out[#out + 1] = entry
            end
        end
    end
    return out
end

--- Full filter: rank a complete candidate set against `query`.
---@param entries table[]
---@param query string
---@return table[]
function M.filter(entries, query)
    return rank(entries, query)
end

--- Incremental refilter: rank the previous result set against a new
--- query. Exact (not approximate) when the new query extends the old
--- one, because subsequence matching is monotone under query
--- extension; callers pass the full cached set again when the query
--- shrank or diverged (cache.lua decides which set applies).
---@param previous table[] a previous `filter`/`refilter` result
---@param query string
---@return table[]
function M.refilter(previous, query)
    return rank(previous, query)
end

return M
