#!/usr/bin/env lua
-- Introspect the running Lua into docs-meta/<version>.json.
-- Usage: lua lua_introspect.lua --out docs-meta/lua
-- Reads the *installed* interpreter: version-accurate by construction.
-- Lua has no signatures; we record nparams + first doc line from manual
-- overlays (merged separately).

local out_dir = nil
for i = 1, #arg do
    if arg[i] == '--out' then
        out_dir = arg[i + 1]
    end
end
assert(out_dir, '--out required')

local version = _VERSION:match('Lua (.+)')

local function describe(obj)
    local d = { kind = type(obj), doc = '' }
    if type(obj) == 'function' then
        local info = debug.getinfo(obj, 'u')
        if info then
            d.nparams = info.nparams
            d.isvararg = info.isvararg
        end
    end
    return d
end

local meta = {
    schema = 1,
    lang = 'lua',
    version = version,
    generated_at = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    generated_by = 'lua_introspect',
    keywords = {
        'and',
        'break',
        'do',
        'else',
        'elseif',
        'end',
        'false',
        'for',
        'function',
        'goto',
        'if',
        'in',
        'local',
        'nil',
        'not',
        'or',
        'repeat',
        'return',
        'then',
        'true',
        'until',
        'while',
    },
    builtins = {},
    stdlib = {},
    syntax = {},
    notes = {},
}

-- Globals (excluding _G itself and _VERSION noise).
for name, obj in pairs(_G) do
    if name ~= '_G' and name ~= '_VERSION' then
        meta.builtins[name] = describe(obj)
    end
end

-- Standard libraries as modules.
for _, lib in ipairs({ 'string', 'table', 'math', 'io', 'os', 'debug', 'package', 'coroutine', 'utf8' }) do
    local t = _G[lib]
    if type(t) == 'table' then
        local entry = { doc = '', members = {} }
        for name, obj in pairs(t) do
            entry.members[name] = describe(obj)
        end
        meta.stdlib[lib] = entry
    end
end

-- mkdir in the host shell's own dialect: this script runs by path
-- under a bare Lua interpreter, so no vim.* or utils.platform here;
-- package.config's first character is the path separator.
if package.config:sub(1, 1) == '\\' then
	os.execute(string.format('mkdir "%s"', out_dir))
else
	os.execute(string.format("mkdir -p '%s'", out_dir))
end
local path = string.format('%s/%s.json', out_dir, version)

-- Minimal JSON encoder (no external deps).
local function encode(v, indent)
    indent = indent or 0
    local pad = string.rep(' ', indent)
    local pad1 = string.rep(' ', indent + 1)
    if type(v) == 'string' then
        return string.format('%q', v)
    elseif type(v) == 'number' or type(v) == 'boolean' then
        return tostring(v)
    elseif type(v) == 'table' then
        -- Array vs object heuristic.
        local is_arr = #v > 0
        local parts = {}
        if is_arr then
            for _, x in ipairs(v) do
                parts[#parts + 1] = pad1 .. encode(x, indent + 1)
            end
            return '[\n' .. table.concat(parts, ',\n') .. '\n' .. pad .. ']'
        else
            for k, x in pairs(v) do
                parts[#parts + 1] = pad1 .. string.format('%q', k) .. ': ' .. encode(x, indent + 1)
            end
            return '{\n' .. table.concat(parts, ',\n') .. '\n' .. pad .. '}'
        end
    else
        return 'null'
    end
end

local f = assert(io.open(path, 'w'))
f:write(encode(meta, 0))
f:write('\n')
f:close()

local n_builtins, n_libs = 0, 0
for _ in pairs(meta.builtins) do
    n_builtins = n_builtins + 1
end
for _ in pairs(meta.stdlib) do
    n_libs = n_libs + 1
end
print(string.format('WROTE %s (%d builtins, %d libs)', path, n_builtins, n_libs))
