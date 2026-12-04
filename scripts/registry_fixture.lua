-- scripts/registry_fixture.lua
-- Qompass AI Diver Registry Check Fixture
--
-- The positive control for scripts/check_registries.lua (verifier
-- clause: a clean result without its control in the same session is
-- UNVERIFIED, not PASS). The fixture copies this tree to a scratch
-- directory, plants one discrepancy per discrepancy class, runs the
-- real check against the copy, and asserts every plant was caught.
-- A class whose plant passes silently makes the fixture FAIL, which
-- blocks the tranche that introduced the class.
--
-- Plain-language version: the registry check is only worth running if
-- it provably catches drift. This script breaks a copy of the config
-- in every way the check claims to detect, and makes sure the check
-- notices each one -- plus one run on an unmodified copy, which must
-- come back clean.
--
-- Run from the repo root with the FULL config (never -u NONE):
--   nvim --headless -i NONE --cmd "set runtimepath^=$PWD" \
--     -u "$PWD/init.lua" -l scripts/registry_fixture.lua
-- Exit 0 when every plant is caught, 1 otherwise. The report goes to
-- $REGISTRY_FIXTURE_REPORT (default /tmp/registry_fixture_report.txt).
-- The scratch copies live under $REGISTRY_FIXTURE_DIR (default
-- /tmp/diver-registry-fixture) and are left in place on failure.

local report_path = os.getenv('REGISTRY_FIXTURE_REPORT') or '/tmp/registry_fixture_report.txt'
local scratch = os.getenv('REGISTRY_FIXTURE_DIR') or '/tmp/diver-registry-fixture'

local script_path = debug.getinfo(1, 'S').source:sub(2)
local root = vim.fn.fnamemodify(script_path, ':p:h:h')
local nvim = vim.v.progpath

---@type string[]
local lines = {}
---@type string[]
local misses = {}

---@param text string
local function record(text)
    lines[#lines + 1] = text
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

---@param path string
---@param text string
local function write_file(path, text)
    local fh = assert(io.open(path, 'w'))
    fh:write(text)
    fh:close()
end

---@param dir string
local function copy_tree(dir)
    vim.fn.delete(dir, 'rf')
    vim.fn.mkdir(dir, 'p')
    local ok = os.execute(("cp -a '%s/.' '%s/'"):format(root, dir))
    assert(ok ~= nil, 'copy failed for ' .. dir)
    vim.fn.delete(dir .. '/.git', 'rf')
end

---@param dir string
---@return string report text of the check run against dir
local function run_check(dir)
    local report = dir .. '/registry_check_report.txt'
    vim.fn.delete(report)
    local cmd = ('REGISTRY_CHECK_REPORT=%s "%s" --headless -i NONE --cmd "set runtimepath^=%s" -u "%s/init.lua" -l "%s/scripts/check_registries.lua" 2>/dev/null'):format(
        report,
        nvim,
        dir,
        dir,
        dir
    )
    os.execute(cmd)
    return read_file(report) or ''
end

---@param report string
---@param pattern string plain substring the report must contain
---@param plant string
local function expect(report, pattern, plant)
    if report:find(pattern, 1, true) ~= nil then
        record('plant caught: ' .. plant)
    else
        misses[#misses + 1] = plant .. ' (expected line containing: ' .. pattern .. ')'
        record('plant MISSED: ' .. plant)
    end
end

---@param path string
---@param anchor string
---@param replacement string
local function edit_file(path, anchor, replacement)
    local text = read_file(path)
    assert(text ~= nil, 'cannot read ' .. path)
    local at = text:find(anchor, 1, true)
    assert(at ~= nil, 'anchor not found in ' .. path .. ': ' .. anchor)
    write_file(path, text:sub(1, at - 1) .. replacement .. text:sub(at + #anchor))
end

-- ---------------------------------------------------------------------
-- Plants: one per discrepancy class the check can emit.
-- ---------------------------------------------------------------------

---@param dir string
local function plant_all(dir)
    -- lsp: an unlisted server file, and a rename (dangling + near-miss).
    write_file(dir .. '/lsp/zzplant_ls.lua', 'return {}\n')
    os.rename(dir .. '/lsp/ada_ls.lua', dir .. '/lsp/ada1_ls.lua')
    -- exceptions: a stale entry (lua_ls is enabled) and an invalid one
    -- (empty reason), plus a linters mirror-drift entry.
    edit_file(
        dir .. '/scripts/registry_exceptions.lua',
        '\n}\n\nreturn M',
        "\n    { registry = 'lsp', name = 'lua_ls', direction = 'file-not-registered', reason = 'planted stale exception', since = '2026-12-04' },"
            .. "\n    { registry = 'lsp', name = 'zzplant_ls', direction = 'file-not-registered', reason = '', since = '2026-12-04' },"
            .. "\n    { registry = 'linters', name = 'linters.zzghost', direction = 'file-not-registered', reason = 'planted mirror drift', since = '2026-12-04' },"
            .. '\n}\n\nreturn M'
    )
    -- formatters: unlisted file, dangling by-ft name, dangling map
    -- entry, dangling catalog entry, a module that errors on load.
    write_file(dir .. '/lua/formatters/zzplant.lua', 'return {}\n')
    write_file(dir .. '/lua/formatters/zzbroken.lua', 'this is not lua (\n')
    edit_file(
        dir .. '/lua/formatters/init.lua',
        "    ['zig'] = { 'zig_fmt' },",
        "    ['zig'] = { 'zig_fmt', 'zzplant_fmt' },"
    )
    edit_file(
        dir .. '/lua/formatters/init.lua',
        "    ['zprint'] = 'formatters.zprint',",
        "    ['zprint'] = 'formatters.zprint',\n    ['zzplant2'] = 'formatters.zzplant2',\n    ['zzbroken'] = 'formatters.zzbroken',"
    )
    edit_file(dir .. '/lua/formatters/catalog.lua', '\nreturn M', "\nM.register('zzplant3', {})\n\nreturn M")
    -- linters: unlisted file, dangling by-ft name, dangling map entry,
    -- a definition the module's own validate() must reject.
    write_file(dir .. '/lua/linters/zzplant.lua', 'return {}\n')
    write_file(dir .. '/lua/linters/zzbad.lua', "return { cmd = 'zzbad' }\n")
    edit_file(dir .. '/lua/linters/init.lua', "        'llvm_mc',", "        'llvm_mc',\n        'zzplant',")
    edit_file(
        dir .. '/lua/linters/init.lua',
        "    actionlint = 'linters.actionlint',",
        "    actionlint = 'linters.actionlint',\n    zzbad = 'linters.zzbad',\n    zzplantmap = 'linters.zzplantmap',"
    )
    -- dap: an unrequired module file, a deleted backend (dangling
    -- MODULES entry), a descriptor whose id disagrees with its file.
    write_file(dir .. '/lua/dap/zzplant.lua', 'return {}\n')
    os.rename(dir .. '/lua/dap/zig.lua', dir .. '/lua/dap/zig.lua.planted')
    write_file(dir .. '/lua/dap/adapters/zzplant.lua', "return { id = 'wrongname' }\n")
    -- plugins: one lock entry removed, one bogus lock entry added, a
    -- setup hook for an undeclared source.
    local lock = vim.json.decode(read_file(dir .. '/nvim-pack-lock.json'))
    local first_lock_name = next(lock.plugins)
    lock.plugins[first_lock_name] = nil
    lock.plugins['zzplant'] = { src = 'https://example.invalid/zzplant', version = '0' }
    write_file(dir .. '/nvim-pack-lock.json', vim.json.encode(lock))
    edit_file(
        dir .. '/lua/plugin/init.lua',
        'local plugin_setup = {}',
        "local plugin_setup = {}\nplugin_setup['https://github.com/zzplant/zzplant.nvim'] = function() end"
    )
    -- treesitter: an unlisted queries directory, an unresolvable
    -- parser name in the list.
    vim.fn.mkdir(dir .. '/queries/zzplantq', 'p')
    write_file(dir .. '/queries/zzplantq/highlights.scm', '; planted\n')
    edit_file(dir .. '/lua/config/core/tree.lua', "    'zig',", "    'zig',\n    'zzplant',")
    -- coverage: any byte change makes the committed manifest stale.
    local coverage = read_file(dir .. '/lua/config/lang/coverage.lua')
    write_file(dir .. '/lua/config/lang/coverage.lua', coverage .. '\n-- planted\n')
    -- rocks: an unshipped module, a shipped path that does not exist.
    write_file(dir .. '/lua/zzplantmod.lua', 'return {}\n')
    edit_file(
        dir .. '/scripts/rocks/utils/diver-utils-0.1.0-1.rockspec',
        "        ['utils.tmux'] = 'lua/utils/tmux.lua',",
        "        ['utils.tmux'] = 'lua/utils/tmux.lua',\n        ['zzplant'] = 'lua/zzplant_missing.lua',"
    )
    -- mcp: a duplicate key and an entry with no command.
    edit_file(
        dir .. '/mcpservers.json5',
        '"mcpServers": {',
        '"mcpServers": {\n    "zzplant": { "args": [] },\n    "bloch": { "command": "true", "args": [] },'
    )
    return first_lock_name
end

---@param report string
---@param removed_lock_name string
local function expect_all(report, removed_lock_name)
    expect(report, 'FAIL lsp file-not-registered zzplant_ls', 'lsp file-not-registered')
    expect(report, 'FAIL lsp file-not-registered ada1_ls', 'lsp rename (file side)')
    expect(report, 'FAIL lsp registration-dangling ada_ls', 'lsp registration-dangling')
    expect(report, 'near-miss ada1_ls ~ ada_ls', 'lsp near-miss warning')
    expect(report, 'stale-exception lsp file-not-registered lua_ls', 'stale exception')
    expect(report, 'invalid-exception', 'invalid exception (empty reason)')
    expect(report, 'FAIL formatters file-not-registered zzplant', 'formatters file-not-registered')
    expect(report, 'FAIL formatters byft-dangling zzplant_fmt', 'formatters byft-dangling')
    expect(report, 'FAIL formatters map-dangling zzplant2', 'formatters map-dangling')
    expect(report, 'FAIL formatters catalog-dangling zzplant3', 'formatters catalog-dangling')
    expect(report, 'FAIL formatters load-error zzbroken', 'formatters load-error')
    expect(report, 'FAIL linters file-not-registered linters.zzplant', 'linters file-not-registered')
    expect(report, 'FAIL linters byft-dangling zzplant', 'linters byft-dangling')
    expect(report, 'FAIL linters map-dangling zzplantmap', 'linters map-dangling')
    expect(report, 'FAIL linters validate', 'linters validate forwarding')
    expect(report, 'FAIL linters exception-mirror-drift linters.zzghost', 'linters exception-mirror-drift')
    expect(report, 'FAIL dap module-not-required zzplant', 'dap module-not-required')
    expect(report, 'FAIL dap module-dangling zig', 'dap module-dangling')
    expect(report, 'FAIL dap adapter-not-registered zzplant', 'dap adapter-not-registered')
    expect(report, 'FAIL plugins spec-unlocked ' .. removed_lock_name, 'plugins spec-unlocked')
    expect(report, 'FAIL plugins lock-dangling zzplant', 'plugins lock-dangling')
    expect(report, 'FAIL plugins setup-orphan', 'plugins setup-orphan')
    expect(report, 'FAIL treesitter queries-unlisted zzplantq', 'treesitter queries-unlisted')
    expect(report, 'FAIL treesitter parser-unresolvable zzplant', 'treesitter parser-unresolvable')
    expect(report, 'FAIL coverage coverage-stale', 'coverage coverage-stale')
    expect(report, 'FAIL rocks file-not-shipped lua/zzplantmod.lua', 'rocks file-not-shipped')
    expect(report, 'FAIL rocks shipped-not-on-disk zzplant', 'rocks shipped-not-on-disk')
    expect(report, 'FAIL mcp duplicate-key bloch', 'mcp duplicate-key')
    expect(report, 'FAIL mcp invalid-entry zzplant', 'mcp invalid-entry')
end

local function main()
    local clean_dir = scratch .. '/clean'
    copy_tree(clean_dir)
    local clean_report = run_check(clean_dir)
    if clean_report:find('registry-check: PASS', 1, true) ~= nil then
        record('clean copy: check PASS (control)')
    else
        misses[#misses + 1] = 'clean copy did not PASS'
        record('clean copy: MISSED (check did not PASS on an unmodified copy)')
    end

    local planted_dir = scratch .. '/planted'
    copy_tree(planted_dir)
    local removed_lock_name = plant_all(planted_dir)
    local planted_report = run_check(planted_dir)
    if planted_report:find('registry-check: FAIL', 1, true) == nil then
        misses[#misses + 1] = 'planted copy did not FAIL overall'
        record('planted copy: MISSED (check did not FAIL on the planted copy)')
    end
    expect_all(planted_report, removed_lock_name)

    local broken_dir = scratch .. '/broken'
    copy_tree(broken_dir)
    write_file(broken_dir .. '/nvim-pack-lock.json', 'not json {\n')
    write_file(broken_dir .. '/scripts/rocks/utils/diver-utils-0.1.0-1.rockspec', 'this is not a rockspec (\n')
    local broken_report = run_check(broken_dir)
    expect(broken_report, 'FAIL plugins lock-invalid', 'plugins lock-invalid')
    expect(broken_report, 'FAIL rocks rockspec-invalid', 'rocks rockspec-invalid')

    if #misses == 0 then
        record('fixture: PASS (clean control + all plants caught)')
    else
        record(('fixture: FAIL (%d misses)'):format(#misses))
        for _, miss in ipairs(misses) do
            record('miss: ' .. miss)
        end
    end
    local fh = assert(io.open(report_path, 'w'))
    fh:write(table.concat(lines, '\n') .. '\n')
    fh:close()
    if #misses > 0 then
        vim.cmd('cquit 1')
    end
    vim.cmd('quit')
end

main()
