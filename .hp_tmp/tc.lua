-- Faithful Lua port of ~/token_compare.py (same tokenizer and canon rule).
-- Reads pairs "a<TAB>b" from .hp_tmp/tc_pairs.txt, writes results to .hp_tmp/tc_out.txt.
local root = '/home/phaedrus/.config/nvim/'

local function starts(src, i, s)
    return src:sub(i, i + #s - 1) == s
end

local function is_ws(c)
    return c == ' ' or c == '\t' or c == '\r' or c == '\n'
end

local function tokens(src)
    local out = {}
    local i, n = 1, #src
    while i <= n do
        local c = src:sub(i, i)
        if is_ws(c) then
            i = i + 1
        elseif starts(src, i, '--') then
            if starts(src, i, '--[[') then
                local e = src:find(']]', i + 4, true)
                i = e and e + 2 or n + 1
            else
                local e = src:find('\n', i, true)
                i = e and e + 1 or n + 1
            end
        elseif c == "'" or c == '"' then
            local j = i + 1
            local buf = { c }
            while j <= n do
                local cj = src:sub(j, j)
                buf[#buf + 1] = cj
                if cj == '\\' then
                    j = j + 1
                    if j <= n then
                        buf[#buf + 1] = src:sub(j, j)
                    end
                elseif cj == c then
                    j = j + 1
                    break
                end
                j = j + 1
            end
            out[#out + 1] = table.concat(buf)
            i = j
        elseif starts(src, i, '[[') then
            local e = src:find(']]', i + 2, true)
            local j = e and e + 2 or n + 1
            out[#out + 1] = src:sub(i, j - 1)
            i = j
        else
            local j = i
            while j <= n do
                local cj = src:sub(j, j)
                if is_ws(cj) or cj == "'" or cj == '"' or starts(src, j, '--') then
                    break
                end
                j = j + 1
            end
            out[#out + 1] = src:sub(i, j - 1)
            i = j
        end
    end
    return out
end

local function canon(t)
    if #t >= 2 and t:sub(1, 1) == '"' and t:sub(-1) == '"' then
        local inner = t:sub(2, -2)
        if not inner:find("'", 1, true) and not inner:find('\\', 1, true) then
            return "'" .. inner .. "'"
        end
    end
    return t
end

local function read(p)
    local fh = assert(io.open(p, 'rb'))
    local s = fh:read('*a')
    fh:close()
    return s
end

-- Extra (not in the python tool): is a divergence purely a '..'/".." delimiter swap?
local function quote_swap(x, y)
    if #x < 2 or #x ~= #y or x:sub(2, -2) ~= y:sub(2, -2) then
        return false
    end
    local qx, qy = x:sub(1, 1), y:sub(1, 1)
    return (qx == '"' and qy == "'" or qx == "'" and qy == '"') and x:sub(-1) == qx and y:sub(-1) == qy
end

-- Extra: stripped LuaJIT bytecode identity (shebang line removed first).
local function bytecode(src)
    src = src:gsub('^#![^\n]*', '')
    local fn, err = loadstring(src)
    if not fn then
        return 'LOADERR ' .. tostring(err)
    end
    return string.dump(fn, true)
end

local results = {}
for line in io.lines(root .. '.hp_tmp/tc_pairs.txt') do
    local a_path, b_path = line:match('^(.-)\t(.+)$')
    if a_path then
        local a_src, b_src = read(a_path), read(b_path)
        -- string.dump is not deterministic across loads (hash-ordered table templates),
        -- so dump each side 16 times and accept when the dump sets intersect.
        local set_a, verdict = {}, 'DIFFER'
        for _ = 1, 16 do
            set_a[bytecode(a_src)] = true
        end
        for _ = 1, 16 do
            local d = bytecode(b_src)
            if set_a[d] and not d:find('^LOADERR') then
                verdict = 'IDENTICAL'
                break
            end
        end
        results[#results + 1] = b_path .. ': bytecode ' .. verdict
        local a, b = tokens(a_src), tokens(b_src)
        -- Extra: whitespace-free joined stream, string delimiters normalized.
        local function joined(list)
            local parts = {}
            for k = 1, #list do
                local t = list[k]
                local q = t:sub(1, 1)
                if (q == '"' or q == "'") and #t >= 2 and t:sub(-1) == q then
                    t = '\0S' .. t:sub(2, -2) .. '\0E'
                end
                parts[k] = t
            end
            return table.concat(parts)
        end
        results[#results + 1] = '  joined stream: ' .. (joined(a) == joined(b) and 'IDENTICAL' or 'DIFFER')
        if #a == #b then
            local swaps, other = 0, 0
            for k = 1, #a do
                if canon(a[k]) ~= canon(b[k]) then
                    if quote_swap(a[k], b[k]) then
                        swaps = swaps + 1
                    else
                        other = other + 1
                        results[#results + 1] = string.format('  non-quote divergence %d: %q vs %q', k - 1, a[k], b[k])
                    end
                end
            end
            results[#results + 1] = string.format('  divergences: %d escaped-quote swaps, %d other', swaps, other)
        end
        for k = 1, #a do
            a[k] = canon(a[k])
        end
        for k = 1, #b do
            b[k] = canon(b[k])
        end
        local same = #a == #b
        local first = nil
        for k = 1, math.min(#a, #b) do
            if a[k] ~= b[k] then
                same = false
                first = string.format('first divergence at token %d: %q vs %q', k - 1, a[k], b[k])
                break
            end
        end
        if same then
            results[#results + 1] = b_path .. ': TOKEN-IDENTICAL (formatting-only difference)'
        else
            results[#results + 1] = string.format(
                '%s: TOKEN STREAMS DIFFER: %d vs %d tokens; %s',
                b_path,
                #a,
                #b,
                first or 'length only'
            )
        end
    end
end
vim.fn.writefile(results, root .. '.hp_tmp/tc_out.txt')
vim.cmd('qa!')
