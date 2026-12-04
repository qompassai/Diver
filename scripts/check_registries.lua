-- scripts/check_registries.lua
-- Qompass AI Diver Registry Completeness Check
--
-- Every registry-shaped structure in this config (the LSP enable list,
-- the formatter and linter catalogues, the DAP backend catalog, the
-- plugin set and its lockfile, the treesitter parser list, the
-- generated coverage manifest, the rocks distribution, the MCP server
-- list) is checked against the tree it describes, in both directions:
-- everything registered must exist, and everything that exists must be
-- registered -- or declared in scripts/registry_exceptions.lua with a
-- reason. Extraction is loader-based: the registries are read from the
-- booted config's own module tables inside headless Neovim, never by
-- parsing source text. The one text-level exception is mcpservers.json5
-- (a data file no module loads) and the rockspecs (data files by
-- design; they are loaded as Lua, not parsed).
--
-- Plain-language version: Diver keeps many lists that must agree with
-- the files on disk. When they drift, features silently vanish: a
-- server config nobody enables, a plugin installed but never set up, a
-- module no rock ships. This check makes drift a build failure instead
-- of a surprise, and the exceptions file makes intent explicit where a
-- disagreement is deliberate.
--
-- Run from the repo root with the FULL config (never -u NONE):
--   nvim --headless -i NONE --cmd "set runtimepath^=$PWD" \
--     -u "$PWD/init.lua" -l scripts/check_registries.lua
-- The --cmd keeps module resolution pinned to this checkout when the
-- same config is also installed live. Exit 0 when clean, 1 otherwise.
-- The report goes to $REGISTRY_CHECK_REPORT (default
-- /tmp/registry_check_report.txt); print() is unreliable under this
-- headless invocation. This script is a standing-battery gate,
-- alongside the luacheck sweep and the coverage validation test.
-- Fixture mode (planted discrepancies, each must be caught):
--   nvim --headless -i NONE --cmd "set runtimepath^=$PWD" \
--     -u "$PWD/init.lua" -l scripts/registry_fixture.lua

local report_path = os.getenv('REGISTRY_CHECK_REPORT') or '/tmp/registry_check_report.txt'

local script_path = debug.getinfo(1, 'S').source:sub(2)
local root = os.getenv('DIVER_ROOT') or vim.fn.fnamemodify(script_path, ':p:h:h')

---@type string[]
local count_lines = {}
---@type string[]
local note_lines = {}
---@type string[]
local warn_lines = {}

---@class RegistryDiscrepancy
---@field registry string
---@field class string
---@field name string
---@field detail string

---@type RegistryDiscrepancy[]
local discrepancies = {}

---@param registry string
---@param class string
---@param name string
---@param detail? string
local function discrepancy(registry, class, name, detail)
    discrepancies[#discrepancies + 1] = {
        registry = registry,
        class = class,
        name = name,
        detail = detail or '',
    }
end

---@param registry string
---@param text string
local function count(registry, text)
    count_lines[#count_lines + 1] = ('%s: %s'):format(registry, text)
end

---@param registry string
---@param text string
local function note(registry, text)
    note_lines[#note_lines + 1] = ('NOTE %s %s'):format(registry, text)
end

---@param path string
---@return string?
local function read_file(path)
    local fh = io.open(path, 'r')
    if fh == nil then
        return nil
    end
    local text = fh:read('*a')
    fh:close()
    return text
end

---@param dir string
---@return table<string, boolean> basenames (without .lua) of the .lua files directly in dir
local function lua_basenames(dir)
    local result = {}
    for _, path in ipairs(vim.fn.glob(dir .. '/*.lua', false, true)) do
        local base = vim.fn.fnamemodify(path, ':t:r')
        result[base] = true
    end
    return result
end

---@param t table
---@return string[]
local function sorted_keys(t)
    local result = {}
    for key in pairs(t) do
        result[#result + 1] = key
    end
    table.sort(result)
    return result
end

---@param a string
---@param b string
---@return integer Levenshtein edit distance
local function edit_distance(a, b)
    local la, lb = #a, #b
    local prev = {}
    for j = 0, lb do
        prev[j] = j
    end
    for i = 1, la do
        local cur = { [0] = i }
        for j = 1, lb do
            local cost = (a:sub(i, i) == b:sub(j, j)) and 0 or 1
            cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
        end
        prev = cur
    end
    return prev[lb]
end

-- ---------------------------------------------------------------------
-- Exceptions
-- ---------------------------------------------------------------------

---@type RegistryException[]
local exceptions = {}
---@type table<string, RegistryException>
local exception_by_key = {}
---@type string[]
local exception_problems = {}

---@param entry RegistryException
---@return string
local function exception_key(entry)
    return entry.registry .. '\0' .. entry.name .. '\0' .. entry.direction
end

local function load_exceptions()
    local chunk, err = loadfile(root .. '/scripts/registry_exceptions.lua')
    if chunk == nil then
        exception_problems[#exception_problems + 1] = 'exceptions file does not load: ' .. tostring(err)
        return
    end
    local ok, data = pcall(chunk)
    if not ok or type(data) ~= 'table' or type(data.exceptions) ~= 'table' then
        exception_problems[#exception_problems + 1] = 'exceptions file must return { exceptions = { ... } }'
        return
    end
    local known = {
        coverage = true,
        dap = true,
        formatters = true,
        linters = true,
        lsp = true,
        mcp = true,
        plugins = true,
        rocks = true,
        treesitter = true,
    }
    for i, entry in ipairs(data.exceptions) do
        local valid = type(entry) == 'table'
            and type(entry.registry) == 'string'
            and known[entry.registry] == true
            and type(entry.name) == 'string'
            and entry.name ~= ''
            and type(entry.direction) == 'string'
            and entry.direction ~= ''
            and type(entry.reason) == 'string'
            and entry.reason ~= ''
            and type(entry.since) == 'string'
            and entry.since:match('^%d%d%d%d%-%d%d%-%d%d$') ~= nil
        if not valid then
            exception_problems[#exception_problems + 1] = ('entry %d is malformed (registry, name, direction, non-empty reason, since YYYY-MM-DD required)'):format(
                i
            )
        else
            local key = exception_key(entry)
            if exception_by_key[key] ~= nil then
                exception_problems[#exception_problems + 1] = ('duplicate exception for %s %s %s'):format(
                    entry.registry,
                    entry.name,
                    entry.direction
                )
            else
                exception_by_key[key] = entry
                exceptions[#exceptions + 1] = entry
            end
        end
    end
end

-- State the reconciler needs for the one self-declared class: an lsp
-- registration-dangling exception asserts a planned registration (not
-- enabled, no file), which the reconciler verifies directly.
---@type table<string, boolean>
local lsp_enabled = {}
---@type table<string, boolean>
local lsp_files = {}

---@param entry RegistryException
---@return boolean
local function planned_assertion_holds(entry)
    if entry.registry == 'lsp' and entry.direction == 'registration-dangling' then
        return not lsp_enabled[entry.name] and not lsp_files[entry.name]
    end
    return false
end

-- ---------------------------------------------------------------------
-- R1: LSP servers (lsp/*_ls.lua vs config.lsp enable list)
-- ---------------------------------------------------------------------

local function check_lsp()
    local cfg = require('config.lsp')
    for _, name in ipairs(cfg.servers) do
        lsp_enabled[name] = true
    end
    lsp_files = lua_basenames(root .. '/lsp')
    local file_count = 0
    for name in pairs(lsp_files) do
        file_count = file_count + 1
        if not lsp_enabled[name] then
            discrepancy('lsp', 'file-not-registered', name, 'lsp/' .. name .. '.lua')
        end
    end
    local enabled_count = 0
    for name in pairs(lsp_enabled) do
        enabled_count = enabled_count + 1
        if not lsp_files[name] then
            discrepancy('lsp', 'registration-dangling', name, 'enabled in config.lsp with no lsp/' .. name .. '.lua')
        end
    end
    count('lsp', ('%d files, %d enabled'):format(file_count, enabled_count))
    -- Near-miss: an unlisted file whose name is within edit distance 2
    -- of a dangling or planned registration is the fingerprint of a
    -- rename that updated one surface and not the other. Warning only.
    local targets = {}
    for _, d in ipairs(discrepancies) do
        if d.registry == 'lsp' and d.class == 'registration-dangling' then
            targets[#targets + 1] = d.name
        end
    end
    for _, entry in ipairs(exceptions) do
        if entry.registry == 'lsp' and entry.direction == 'registration-dangling' then
            targets[#targets + 1] = entry.name
        end
    end
    for name in pairs(lsp_files) do
        if not lsp_enabled[name] then
            for _, target in ipairs(targets) do
                local dist = edit_distance(name, target)
                if dist <= 2 then
                    warn_lines[#warn_lines + 1] = ('WARN lsp near-miss %s ~ %s (edit distance %d)'):format(
                        name,
                        target,
                        dist
                    )
                end
            end
        end
    end
end

-- ---------------------------------------------------------------------
-- R2: Formatters (module_sources + by_ft + catalog vs lua/formatters/)
-- ---------------------------------------------------------------------

---@param value any
---@param out table<string, string> name -> first filetype that referenced it
---@param filetype string
local function flatten_names(value, out, filetype)
    if type(value) == 'string' then
        if out[value] == nil then
            out[value] = filetype
        end
    elseif type(value) == 'table' then
        for _, item in ipairs(value) do
            flatten_names(item, out, filetype)
        end
    end
end

local function check_formatters()
    local fmt = require('formatters')
    local catalog = require('formatters.catalog')
    local files = lua_basenames(root .. '/lua/formatters')
    local structural = { catalog = true, init = true, process = true, tools = true }
    local mapped_bases = {}
    for name, module_name in pairs(fmt.module_sources) do
        local base = module_name:gsub('^formatters%.', '')
        mapped_bases[base] = true
        if not files[base] and fmt.definitions[name] == nil then
            discrepancy('formatters', 'map-dangling', name, module_name .. ' has no lua/formatters/' .. base .. '.lua')
        end
    end
    local by_ft_names = {}
    for filetype, entries in pairs(fmt.formatters_by_ft) do
        flatten_names(entries, by_ft_names, filetype)
    end
    local function resolves(name)
        return fmt.module_sources[name] ~= nil
            or files[name] == true
            or fmt.definitions[name] ~= nil
            or fmt.manual_formatters[name] == true
    end
    local reachable = {}
    for name in pairs(fmt.module_sources) do
        reachable[name] = true
    end
    for name in pairs(by_ft_names) do
        reachable[name] = true
    end
    for name in pairs(catalog.entries) do
        reachable[name] = true
    end
    for name in pairs(fmt.definitions) do
        reachable[name] = true
    end
    for name in pairs(fmt.manual_formatters) do
        reachable[name] = true
    end
    for base in pairs(files) do
        if not structural[base] and not mapped_bases[base] and not reachable[base] then
            discrepancy('formatters', 'file-not-registered', base, 'lua/formatters/' .. base .. '.lua')
        end
    end
    for name, filetype in pairs(by_ft_names) do
        if not resolves(name) then
            discrepancy(
                'formatters',
                'byft-dangling',
                name,
                'named for filetype ' .. filetype .. ' but resolves to nothing'
            )
        end
    end
    local catalog_count = 0
    for name in pairs(catalog.entries) do
        catalog_count = catalog_count + 1
        if not resolves(name) then
            discrepancy('formatters', 'catalog-dangling', name, 'catalog entry is not a registered formatter')
        end
    end
    -- Force-load every mapped module the engine has not already
    -- loaded: a module that exists but errors on load is invisible to
    -- every other direction (the linters engine loads eagerly; this
    -- one loads lazily, so the check does it explicitly).
    for name, module_name in pairs(fmt.module_sources) do
        local base = module_name:gsub('^formatters%.', '')
        if files[base] and fmt.definitions[name] == nil then
            local loaded_ok, load_err = pcall(require, module_name)
            if not loaded_ok then
                discrepancy('formatters', 'load-error', name, tostring(load_err))
            end
        end
    end
    for name, err in pairs(fmt.load_errors) do
        discrepancy('formatters', 'load-error', name, err)
    end
    local file_count = 0
    for _ in pairs(files) do
        file_count = file_count + 1
    end
    count(
        'formatters',
        ('%d sources, %d files, %d by-ft names, %d catalog entries'):format(
            vim.tbl_count(fmt.module_sources),
            file_count,
            vim.tbl_count(by_ft_names),
            catalog_count
        )
    )
end

-- ---------------------------------------------------------------------
-- R3: Linters (module_sources + by_ft vs lua/linters/, plus the
-- module's own M.validate() and its M.unregistered_adapters surface)
-- ---------------------------------------------------------------------

local function check_linters()
    local lint = require('linters')
    local files = lua_basenames(root .. '/lua/linters')
    local structural = { _sandbox = true, init = true, update = true }
    local mapped = {}
    for name, module_name in pairs(lint.module_sources) do
        mapped[module_name] = true
        local base = module_name:gsub('^linters%.', '')
        if not files[base] then
            discrepancy('linters', 'map-dangling', name, module_name .. ' has no lua/linters/' .. base .. '.lua')
        end
    end
    for base in pairs(files) do
        if not structural[base] and not mapped['linters.' .. base] then
            discrepancy('linters', 'file-not-registered', 'linters.' .. base, 'lua/linters/' .. base .. '.lua')
        end
    end
    local by_ft_names = {}
    for filetype, entries in pairs(lint.linters_by_ft) do
        flatten_names(entries, by_ft_names, filetype)
    end
    for name, filetype in pairs(by_ft_names) do
        local resolved = lint.module_sources[name] ~= nil or lint.manual_linters[name] == true
        if not resolved then
            local ok, definition = pcall(lint.get_definition, name)
            resolved = ok and type(definition) == 'table'
        end
        if not resolved then
            discrepancy(
                'linters',
                'byft-dangling',
                name,
                'named for filetype ' .. filetype .. ' but resolves to nothing'
            )
        end
    end
    -- The module's own validator covers load errors, definition shape,
    -- and by-ft repetition; its orphan and undefined-name lines are
    -- already produced above in this check's own classes, so only the
    -- remaining lines are forwarded.
    for _, problem in ipairs(lint.validate()) do
        if
            not problem:find('is on disk but not registered', 1, true)
            and not problem:find('references undefined linter', 1, true)
        then
            discrepancy('linters', 'validate', 'M.validate', problem)
        end
    end
    -- Mirror rule: M.unregistered_adapters is the module's runtime
    -- exception surface; registry_exceptions.lua is the estate's. The
    -- two must name exactly the same adapters.
    local mirrored = {}
    for _, entry in ipairs(exceptions) do
        if entry.registry == 'linters' and entry.direction == 'file-not-registered' then
            mirrored[entry.name] = true
        end
    end
    for name in pairs(lint.unregistered_adapters) do
        if not mirrored[name] then
            discrepancy(
                'linters',
                'exception-mirror-drift',
                name,
                'in M.unregistered_adapters but not in registry_exceptions.lua'
            )
        end
    end
    for name in pairs(mirrored) do
        if lint.unregistered_adapters[name] == nil then
            discrepancy(
                'linters',
                'exception-mirror-drift',
                name,
                'in registry_exceptions.lua but not in M.unregistered_adapters'
            )
        end
    end
    local file_count = 0
    for _ in pairs(files) do
        file_count = file_count + 1
    end
    count(
        'linters',
        ('%d sources, %d files, %d by-ft names'):format(
            vim.tbl_count(lint.module_sources),
            file_count,
            vim.tbl_count(by_ft_names)
        )
    )
end

-- ---------------------------------------------------------------------
-- R4: DAP (MODULES catalog vs lua/dap/, adapters/ descriptors vs the
-- dap.registry descriptor registry)
-- ---------------------------------------------------------------------

local function check_dap()
    local dap = require('dap')
    local modules = dap.module_names()
    local module_set = {}
    for _, name in ipairs(modules) do
        module_set[name] = true
    end
    local files = lua_basenames(root .. '/lua/dap')
    for _, name in ipairs(modules) do
        if not files[name] then
            discrepancy('dap', 'module-dangling', name, 'in MODULES with no lua/dap/' .. name .. '.lua')
        end
    end
    for _, name in ipairs(modules) do
        pcall(dap.load, name)
    end
    for _, name in ipairs(dap.failed()) do
        note('dap', 'backend failed to load in the check environment: ' .. name)
    end
    for base in pairs(files) do
        if base ~= 'init' and not module_set[base] and package.loaded['dap.' .. base] == nil then
            discrepancy(
                'dap',
                'module-not-required',
                base,
                'lua/dap/' .. base .. '.lua is neither a MODULES backend nor loaded'
            )
        end
    end
    -- adapters/ holds descriptors for the dap.registry subsystem (a
    -- separate registry from the backend registry above): each file
    -- must load, carry its basename as its descriptor id, and be
    -- accepted by dap.registry.register.
    local registry = require('dap.registry')
    local adapter_files = lua_basenames(root .. '/lua/dap/adapters')
    local adapter_count = 0
    for base in pairs(adapter_files) do
        adapter_count = adapter_count + 1
        local ok, descriptor = pcall(require, 'dap.adapters.' .. base)
        if not ok or type(descriptor) ~= 'table' then
            discrepancy(
                'dap',
                'adapter-invalid',
                base,
                'lua/dap/adapters/' .. base .. '.lua does not load as a descriptor'
            )
        elseif descriptor.id ~= base then
            discrepancy('dap', 'adapter-not-registered', base, 'descriptor id is ' .. tostring(descriptor.id))
        else
            local registered = pcall(registry.register, descriptor)
            if not registered then
                discrepancy('dap', 'adapter-not-registered', base, 'dap.registry.register refused the descriptor')
            end
        end
    end
    note('dap', 'dap.registry holds no boot-registered descriptors; adapters/ descriptors register on demand')
    -- Submodule trees follow the same rule by full module name.
    local submodules = {}
    for _, path in ipairs(vim.fn.glob(root .. '/lua/dap/*/*.lua', false, true)) do
        local rel = path:sub(#root + 6, -5):gsub('/', '.')
        -- A directory's init.lua is the directory's own module name.
        rel = rel:gsub('%.init$', '')
        submodules[#submodules + 1] = rel
    end
    table.sort(submodules)
    for _, module_name in ipairs(submodules) do
        if module_name ~= 'dap.adapters.moonwalk' and package.loaded[module_name] == nil then
            discrepancy(
                'dap',
                'module-not-required',
                module_name,
                'not loaded after boot plus the standard backend set'
            )
        end
    end
    local file_count = 0
    for _ in pairs(files) do
        file_count = file_count + 1
    end
    count(
        'dap',
        ('%d modules, %d files, %d registry adapters, %d descriptor files'):format(
            #modules,
            file_count,
            vim.tbl_count(dap.registry().adapters),
            adapter_count
        )
    )
end

-- ---------------------------------------------------------------------
-- R5: Plugins (declared specs vs nvim-pack-lock.json vs setup hooks)
-- ---------------------------------------------------------------------

---@param src string
---@return string
local function normalize_src(src)
    return (src:gsub('%.git$', ''):gsub('/$', ''))
end

---@param spec table
---@return string
local function spec_name(spec)
    if type(spec.name) == 'string' and spec.name ~= '' then
        return spec.name
    end
    return vim.fn.fnamemodify(normalize_src(spec.src), ':t')
end

local function check_plugins()
    local plugin = require('plugin')
    local specs = {}
    for _, spec in ipairs(plugin.specs()) do
        specs[#specs + 1] = spec
    end
    for _, spec in ipairs(plugin.lazy_specs()) do
        specs[#specs + 1] = spec
    end
    local names = {}
    local srcs = {}
    for _, spec in ipairs(specs) do
        names[spec_name(spec)] = true
        srcs[normalize_src(spec.src)] = true
    end
    local lock_text = read_file(root .. '/nvim-pack-lock.json')
    local lock = {}
    if lock_text == nil then
        discrepancy('plugins', 'lock-missing', 'nvim-pack-lock.json', 'lockfile not found')
    else
        local ok, decoded = pcall(vim.json.decode, lock_text)
        if not ok or type(decoded) ~= 'table' or type(decoded.plugins) ~= 'table' then
            discrepancy(
                'plugins',
                'lock-invalid',
                'nvim-pack-lock.json',
                'lockfile does not decode to { plugins = { ... } }'
            )
        else
            lock = decoded.plugins
        end
    end
    for _, spec in ipairs(specs) do
        local name = spec_name(spec)
        if lock[name] == nil then
            discrepancy('plugins', 'spec-unlocked', name, spec.src .. ' is declared but absent from the lockfile')
        end
    end
    for name in pairs(lock) do
        if not names[name] then
            discrepancy('plugins', 'lock-dangling', name, 'locked but no declared spec carries this name')
        end
    end
    for _, src in ipairs(plugin.setup_sources()) do
        if not srcs[normalize_src(src)] then
            discrepancy('plugins', 'setup-orphan', src, 'plugin_setup hook for a source with no declared spec')
        end
    end
    count(
        'plugins',
        ('%d declared specs (%d eager, %d lazy), %d lock entries'):format(
            #specs,
            #plugin.specs(),
            #plugin.lazy_specs(),
            vim.tbl_count(lock)
        )
    )
end

-- ---------------------------------------------------------------------
-- R6: Treesitter (config.core.tree parsers vs queries/ directories,
-- and parser names against the nvim-treesitter registry in-process)
-- ---------------------------------------------------------------------

local function check_treesitter()
    local parsers = require('config.core.tree').parsers
    local parser_set = {}
    for _, name in ipairs(parsers) do
        parser_set[name] = true
    end
    local query_dirs = {}
    for _, path in ipairs(vim.fn.glob(root .. '/queries/*', false, true)) do
        if vim.fn.isdirectory(path) == 1 then
            query_dirs[#query_dirs + 1] = vim.fn.fnamemodify(path, ':t')
        end
    end
    table.sort(query_dirs)
    for _, dir in ipairs(query_dirs) do
        if not parser_set[dir] then
            discrepancy(
                'treesitter',
                'queries-unlisted',
                dir,
                'queries/' .. dir .. '/ exists but the parser is not in config.core.tree'
            )
        end
    end
    -- The config registers its custom parsers (tyranoscript) into the
    -- registry on the TSUpdate user autocmd; fire the config's own
    -- hook so the probe sees the registry as the config maintains it.
    pcall(vim.api.nvim_exec_autocmds, 'User', { pattern = 'TSUpdate' })
    local ok, ts_parsers = pcall(require, 'nvim-treesitter.parsers')
    if ok and type(ts_parsers) == 'table' then
        for _, name in ipairs(parsers) do
            if ts_parsers[name] == nil then
                discrepancy(
                    'treesitter',
                    'parser-unresolvable',
                    name,
                    'no parser by this name in the nvim-treesitter registry'
                )
            end
        end
    else
        note('treesitter', 'parser validity not checked: nvim-treesitter.parsers unreachable in-process')
    end
    local without_queries = 0
    local query_set = {}
    for _, dir in ipairs(query_dirs) do
        query_set[dir] = true
    end
    for _, name in ipairs(parsers) do
        if not query_set[name] then
            without_queries = without_queries + 1
        end
    end
    note(
        'treesitter',
        ('%d parsers have no queries/ directory (a parser with no filetypes needs none; not a failure)'):format(
            without_queries
        )
    )
    count('treesitter', ('%d parsers, %d queries directories'):format(#parsers, #query_dirs))
end

-- ---------------------------------------------------------------------
-- R7: Coverage manifest (regeneration in-process vs the committed
-- lua/config/lang/coverage.lua, byte for byte)
-- ---------------------------------------------------------------------

local function check_coverage()
    local gen = require('config.lang.coverage_gen')
    local raw, stats = gen.collect()
    local manifest = gen.build(raw)
    local valid, missing = gen.verify(manifest, raw)
    if not valid then
        for _, filetype in ipairs(missing or {}) do
            discrepancy(
                'coverage',
                'coverage-missing',
                filetype,
                'filetype present in a registry but missing from the manifest'
            )
        end
    end
    local rendered = gen.emit(manifest, stats)
    local committed = read_file(root .. '/lua/config/lang/coverage.lua')
    if committed == nil then
        discrepancy('coverage', 'coverage-stale', 'lua/config/lang/coverage.lua', 'manifest file not found')
    elseif rendered ~= committed then
        discrepancy(
            'coverage',
            'coverage-stale',
            'lua/config/lang/coverage.lua',
            'regenerate with scripts/gen_lang_coverage.lua'
        )
    end
    count('coverage', ('%d filetypes'):format(#sorted_keys(manifest)))
end

-- ---------------------------------------------------------------------
-- R8: Rocks (rockspec build.modules, loaded not parsed, vs lua/**)
-- ---------------------------------------------------------------------

local function check_rocks()
    local shipped_paths = {}
    local shipped_names = {}
    local rockspecs = vim.fn.glob(root .. '/scripts/rocks/*/*.rockspec', false, true)
    table.sort(rockspecs)
    for _, path in ipairs(rockspecs) do
        local env = {}
        -- loadstring + setfenv, not loadfile(path, 't', env): with
        -- vim.loader enabled, its patched loadfile rejects text-only
        -- mode for files its cache has seen.
        local text = read_file(path)
        local chunk, load_err = nil, 'unreadable'
        if text ~= nil then
            chunk, load_err = loadstring(text, '@' .. path)
            if chunk ~= nil then
                setfenv(chunk, env)
            end
        end
        if chunk == nil then
            discrepancy('rocks', 'rockspec-invalid', path, tostring(load_err))
        else
            local ran = pcall(chunk)
            if not ran or type(env.build) ~= 'table' or type(env.build.modules) ~= 'table' then
                discrepancy('rocks', 'rockspec-invalid', path, 'rockspec does not set build.modules')
            else
                for name, module_path in pairs(env.build.modules) do
                    shipped_names[name] = module_path
                    shipped_paths[module_path] = name
                end
            end
        end
    end
    for name, module_path in pairs(shipped_names) do
        if vim.fn.filereadable(root .. '/' .. module_path) ~= 1 then
            discrepancy('rocks', 'shipped-not-on-disk', name, module_path .. ' is shipped but does not exist')
        end
    end
    local lua_files = vim.fn.glob(root .. '/lua/**/*.lua', false, true)
    table.sort(lua_files)
    for _, path in ipairs(lua_files) do
        local rel = path:sub(#root + 2)
        if not shipped_paths[rel] then
            discrepancy('rocks', 'file-not-shipped', rel, 'module ships in no rock')
        end
    end
    count(
        'rocks',
        ('%d rockspecs, %d shipped modules, %d lua files'):format(#rockspecs, vim.tbl_count(shipped_names), #lua_files)
    )
end

-- ---------------------------------------------------------------------
-- R9: MCP servers (mcpservers.json5: shape and duplicate keys)
-- ---------------------------------------------------------------------

---@param text string
---@return string text with // and /* */ comments removed (string-aware)
local function strip_json_comments(text)
    local out = {}
    local i, n = 1, #text
    local quote = nil
    while i <= n do
        local c = text:sub(i, i)
        if quote ~= nil then
            out[#out + 1] = c
            if c == '\\' and i < n then
                out[#out + 1] = text:sub(i + 1, i + 1)
                i = i + 2
            elseif c == quote then
                quote = nil
                i = i + 1
            else
                i = i + 1
            end
        elseif c == '"' or c == "'" then
            quote = c
            out[#out + 1] = c
            i = i + 1
        elseif c == '/' and text:sub(i + 1, i + 1) == '/' then
            while i <= n and text:sub(i, i) ~= '\n' do
                i = i + 1
            end
        elseif c == '/' and text:sub(i + 1, i + 1) == '*' then
            i = i + 2
            while i < n and not (text:sub(i, i) == '*' and text:sub(i + 1, i + 1) == '/') do
                i = i + 1
            end
            i = i + 2
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

---@param block string the mcpServers object literal (braces included)
---@return string[] top-level keys in order of appearance
local function top_level_keys(block)
    local keys = {}
    local i, n = 1, #block
    local depth = 0
    local quote = nil
    while i <= n do
        local c = block:sub(i, i)
        if quote ~= nil then
            if c == '\\' then
                i = i + 2
            elseif c == quote then
                quote = nil
                i = i + 1
            else
                i = i + 1
            end
        elseif c == '"' or c == "'" then
            if depth == 1 then
                local closing = block:find(c, i + 1, true)
                if closing == nil then
                    break
                end
                local key = block:sub(i + 1, closing - 1)
                local after = block:sub(closing + 1):match('^%s*(:?)')
                if after == ':' then
                    keys[#keys + 1] = key
                end
                i = closing + 1
            else
                quote = c
                i = i + 1
            end
        elseif c == '{' or c == '[' then
            depth = depth + 1
            i = i + 1
        elseif c == '}' or c == ']' then
            depth = depth - 1
            i = i + 1
        else
            i = i + 1
        end
    end
    return keys
end

---@param t table
---@return boolean
local function is_array(t)
    for key in pairs(t) do
        if type(key) ~= 'number' then
            return false
        end
    end
    return true
end

local function check_mcp()
    local text = read_file(root .. '/mcpservers.json5')
    if text == nil then
        discrepancy('mcp', 'invalid-entry', 'mcpservers.json5', 'file not found')
        count('mcp', '0 servers')
        return
    end
    local stripped = strip_json_comments(text)
    local anchor = stripped:find('"mcpServers"', 1, true)
    if anchor == nil then
        discrepancy('mcp', 'invalid-entry', 'mcpservers.json5', 'no mcpServers key')
        count('mcp', '0 servers')
        return
    end
    local open = stripped:find('{', anchor, true)
    local depth = 0
    local quote = nil
    local close = nil
    local i = open
    while i <= #stripped do
        local c = stripped:sub(i, i)
        if quote ~= nil then
            if c == '\\' then
                i = i + 1
            elseif c == quote then
                quote = nil
            end
        elseif c == '"' or c == "'" then
            quote = c
        elseif c == '{' then
            depth = depth + 1
        elseif c == '}' then
            depth = depth - 1
            if depth == 0 then
                close = i
                break
            end
        end
        i = i + 1
    end
    if close == nil then
        discrepancy('mcp', 'invalid-entry', 'mcpservers.json5', 'mcpServers object does not close')
        count('mcp', '0 servers')
        return
    end
    local seen = {}
    for _, key in ipairs(top_level_keys(stripped:sub(open, close))) do
        if seen[key] then
            discrepancy(
                'mcp',
                'duplicate-key',
                key,
                'mcpServers key appears more than once (a JSON decoder keeps only one)'
            )
        end
        seen[key] = true
    end
    local ok, decoded = pcall(vim.json.decode, stripped)
    if not ok or type(decoded) ~= 'table' or type(decoded.mcpServers) ~= 'table' then
        discrepancy('mcp', 'invalid-entry', 'mcpservers.json5', 'does not decode as JSON once comments are stripped')
        count('mcp', '0 servers')
        return
    end
    local server_count = 0
    for name, entry in pairs(decoded.mcpServers) do
        server_count = server_count + 1
        if type(entry) ~= 'table' or type(entry.command) ~= 'string' or entry.command == '' then
            discrepancy('mcp', 'invalid-entry', name, 'command must be a non-empty string')
        elseif entry.args ~= nil and (type(entry.args) ~= 'table' or not is_array(entry.args)) then
            discrepancy('mcp', 'invalid-entry', name, 'args must be an array when present')
        end
    end
    count('mcp', ('%d servers'):format(server_count))
end

-- ---------------------------------------------------------------------
-- Reconciliation: discrepancies vs exceptions
-- ---------------------------------------------------------------------

local function main()
    load_exceptions()
    local checks = {
        check_lsp,
        check_formatters,
        check_linters,
        check_dap,
        check_plugins,
        check_treesitter,
        check_coverage,
        check_rocks,
        check_mcp,
    }
    for _, check in ipairs(checks) do
        local ok, err = pcall(check)
        if not ok then
            discrepancy('check', 'check-error', 'check_registries', tostring(err))
        end
    end

    local lines = { 'registry-check: root ' .. root }
    for _, line in ipairs(count_lines) do
        lines[#lines + 1] = line
    end
    for _, line in ipairs(note_lines) do
        lines[#lines + 1] = line
    end

    local failures = {}
    for _, problem in ipairs(exception_problems) do
        failures[#failures + 1] = 'FAIL exceptions invalid-exception -- ' .. problem
    end

    local matched = {}
    local applied_count = 0
    for _, d in ipairs(discrepancies) do
        local key = d.registry .. '\0' .. d.name .. '\0' .. d.class
        local entry = exception_by_key[key]
        if entry ~= nil and not matched[key] then
            matched[key] = true
            applied_count = applied_count + 1
            lines[#lines + 1] = ('exception applied: %s %s %s -- %s'):format(d.registry, d.class, d.name, entry.reason)
        else
            local line = ('FAIL %s %s %s'):format(d.registry, d.class, d.name)
            if d.detail ~= '' then
                line = line .. ' -- ' .. d.detail
            end
            failures[#failures + 1] = line
        end
    end
    for _, entry in ipairs(exceptions) do
        local key = exception_key(entry)
        if not matched[key] then
            if planned_assertion_holds(entry) then
                applied_count = applied_count + 1
                lines[#lines + 1] = ('exception applied: %s %s %s -- %s'):format(
                    entry.registry,
                    entry.direction,
                    entry.name,
                    entry.reason
                )
            else
                failures[#failures + 1] = ('FAIL exceptions stale-exception %s %s %s -- the discrepancy no longer exists; remove or re-justify the exception'):format(
                    entry.registry,
                    entry.direction,
                    entry.name
                )
            end
        end
    end

    for _, line in ipairs(warn_lines) do
        lines[#lines + 1] = line
    end
    table.sort(failures)
    for _, line in ipairs(failures) do
        lines[#lines + 1] = line
    end
    if #failures == 0 then
        lines[#lines + 1] = ('registry-check: PASS (0 failures, %d exceptions applied, %d warnings, %d notes)'):format(
            applied_count,
            #warn_lines,
            #note_lines
        )
    else
        lines[#lines + 1] = ('registry-check: FAIL (%d failures, %d exceptions applied, %d warnings, %d notes)'):format(
            #failures,
            applied_count,
            #warn_lines,
            #note_lines
        )
    end

    local fh = assert(io.open(report_path, 'w'))
    fh:write(table.concat(lines, '\n') .. '\n')
    fh:close()
    if #failures > 0 then
        vim.cmd('cquit 1')
    end
    vim.cmd('quit')
end

main()
