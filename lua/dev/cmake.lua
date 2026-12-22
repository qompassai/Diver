-- /qompassai/diver/lua/dev/cmake.lua
-- Qompass AI CMake Integration (Tiger Style)
---@module 'dev.cmake'
--
-- Behavioural clean-room reimplementation of CMake configure / build /
-- run / test integration, mirroring lua/dev/cargo.lua's shape. Written
-- from CMake's documented public protocols only — the CMakePresets
-- JSON schema and the CMake File API (codemodel-v2) — because the
-- upstream plugin in this space is GPL-3.0-only and its code may not
-- enter this Apache-2.0 tree. No upstream code was read or copied.
--
-- Scope: presets, configure/build, target picker data, run, CTest,
-- and a debug hand-off to diver's own DAP stack. Kits and variants
-- (legacy VS Code concepts) are out of scope per the clean-room
-- review.
--
-- Contract:
-- - Code surface: M.parse_presets and M.parse_codemodel are pure;
--   M.state is inspectable; runners are injectable (M._runner).
-- - Hand surface: :CMakeConfigure / :CMakeBuild / :CMakeRun /
--   :CMakeTest / :CMakeTargets / :CMakeDebug.

local M = {}

local api = vim.api

---Default build directory name under the project root.
M.BUILD_DIR = 'build'

---Subprocess wall-clock cap for configure/build/test runs.
M.RUN_TIMEOUT_MS = 600000

---Per-project state, keyed by project root:
---{ build_preset, build_dir, configure_preset, target }.
local projects = {}

local setup_done = false

-- --------------------------------------------------------------------
-- Pure protocol parsers
-- --------------------------------------------------------------------

---Parse CMakePresets JSON text into preset name lists by kind.
---@param text string
---@return table|nil presets { build = string[], configure = string[], test = string[] }
---@return string|nil err
function M.parse_presets(text)
    if type(text) ~= 'string' then
        return nil, 'presets text must be a string'
    end
    local ok, decoded = pcall(vim.json.decode, text)
    if not ok or type(decoded) ~= 'table' then
        return nil, 'presets file is not valid JSON'
    end
    local out = { build = {}, configure = {}, test = {} }
    local kinds = {
        buildPresets = 'build',
        configurePresets = 'configure',
        testPresets = 'test',
    }
    for field, kind in pairs(kinds) do
        local list = decoded[field]
        if type(list) == 'table' then
            for _, preset in ipairs(list) do
                if type(preset) == 'table' and type(preset.name) == 'string' and preset.hidden ~= true then
                    out[kind][#out[kind] + 1] = preset.name
                end
            end
        end
    end
    return out, nil
end

---Extract targets from a decoded codemodel-v2 reply.
---Target: { name, type, artifacts = string[] }.
---@param codemodel table decoded codemodel JSON
---@return table[] targets
function M.parse_codemodel(codemodel)
    local targets = {}
    if type(codemodel) ~= 'table' or type(codemodel.configurations) ~= 'table' then
        return targets
    end
    for _, config in ipairs(codemodel.configurations) do
        for _, target in ipairs(config.targets or {}) do
            local artifacts = {}
            for _, artifact in ipairs(target.artifacts or {}) do
                if type(artifact.path) == 'string' then
                    artifacts[#artifacts + 1] = artifact.path
                end
            end
            targets[#targets + 1] = {
                name = target.name,
                type = target.type,
                artifacts = artifacts,
            }
        end
    end
    return targets
end

---Parse compiler output lines into quickfix entries (gcc/clang shape).
---@param lines string[]
---@return table[] entries
function M.parse_diagnostics(lines)
    local entries = {}
    for _, line in ipairs(lines) do
        local file, lno, col, kind, msg = line:match('^(.-):(%d+):(%d+):%s*(%w+):%s*(.*)$')
        if file ~= nil then
            entries[#entries + 1] = {
                filename = file,
                lnum = tonumber(lno),
                col = tonumber(col),
                type = kind == 'error' and 'E' or 'W',
                text = msg,
            }
        end
    end
    return entries
end

-- --------------------------------------------------------------------
-- State and subprocess plumbing
-- --------------------------------------------------------------------

---Project root for a directory: nearest ancestor holding CMakeLists.
---@param dir string
---@return string root
function M.project_root(dir)
    local found = vim.fs.find('CMakeLists.txt', { upward = true, path = dir, limit = 1 })
    if #found > 0 then
        return vim.fs.dirname(found[1])
    end
    return dir
end

---State table for a project root (created on first use).
---@param root string
---@return table state
function M.state(root)
    if projects[root] == nil then
        projects[root] = { build_dir = root .. '/' .. M.BUILD_DIR }
    end
    return projects[root]
end

---Runner: (argv, cwd, callback(exit_code, output_lines)). Injectable;
---production uses vim.system in argv form, never a shell.
M._runner = function(argv, cwd, callback)
    vim.system(argv, { cwd = cwd, text = true, timeout = M.RUN_TIMEOUT_MS }, function(out)
        vim.schedule(function()
            local lines = {}
            local text = (out.stdout or '') .. '\n' .. (out.stderr or '')
            for line in text:gmatch('[^\n]+') do
                lines[#lines + 1] = line
            end
            callback(out.code or 1, lines)
        end)
    end)
end

---Show run output in a scratch buffer; diagnostics go to quickfix.
---@param title string
---@param lines string[]
local function show_output(title, lines)
    local buf = api.nvim_create_buf(false, true)
    api.nvim_buf_set_name(buf, title)
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    api.nvim_set_current_buf(buf)
    local diags = M.parse_diagnostics(lines)
    if #diags > 0 then
        vim.fn.setqflist(diags, 'r')
    end
end

---Configure a project with the selected (or given) preset.
---@param root string
---@param preset string|nil
function M.configure(root, preset)
    local st = M.state(root)
    st.configure_preset = preset or st.configure_preset
    local argv = { 'cmake', '-S', root, '-B', st.build_dir }
    if st.configure_preset ~= nil then
        argv = { 'cmake', '--preset', st.configure_preset }
    end
    M._runner(argv, root, function(_, lines)
        show_output('cmake-configure', lines)
    end)
end

---Build a project (selected target when set).
---@param root string
function M.build(root)
    local st = M.state(root)
    local argv = { 'cmake', '--build', st.build_dir }
    if st.build_preset ~= nil then
        argv = { 'cmake', '--build', '--preset', st.build_preset }
    elseif st.target ~= nil then
        argv[#argv + 1] = '--target'
        argv[#argv + 1] = st.target
    end
    M._runner(argv, root, function(_, lines)
        show_output('cmake-build', lines)
    end)
end

---List test names via CTest for the picker surface.
---@param root string
---@param callback fun(names: string[])
function M.test_names(root, callback)
    local st = M.state(root)
    M._runner({ 'ctest', '--test-dir', st.build_dir, '-N' }, root, function(_, lines)
        local names = {}
        for _, line in ipairs(lines) do
            local name = line:match('Test%s+#%d+:%s+(.+)$')
            if name ~= nil then
                names[#names + 1] = name
            end
        end
        callback(names)
    end)
end

---Run CTest for a project.
---@param root string
function M.test(root)
    local st = M.state(root)
    M._runner({ 'ctest', '--test-dir', st.build_dir, '--output-on-failure' }, root, function(_, lines)
        show_output('cmake-test', lines)
    end)
end

---Read targets through the File API: drop a query file, configure
---must have run once; reads the newest codemodel reply.
---@param root string
---@return table[] targets
function M.targets(root)
    local st = M.state(root)
    local reply_dir = st.build_dir .. '/.cmake/api/v1/reply'
    local files = vim.fn.glob(reply_dir .. '/codemodel-v2-*.json', false, true)
    if #files == 0 then
        return {}
    end
    table.sort(files)
    local text = table.concat(vim.fn.readfile(files[#files]), '\n')
    local ok, decoded = pcall(vim.json.decode, text)
    if not ok then
        return {}
    end
    return M.parse_codemodel(decoded)
end

---Install the File API query files so the next configure emits a
---codemodel reply.
---@param root string
---@return boolean ok
function M.install_query(root)
    local st = M.state(root)
    local query_dir = st.build_dir .. '/.cmake/api/v1/query'
    vim.fn.mkdir(query_dir, 'p')
    local file = io.open(query_dir .. '/codemodel-v2', 'w')
    if file == nil then
        return false
    end
    file:close()
    return true
end

---Executable path for a target name, from the File API targets.
---@param root string
---@param name string
---@return string|nil path
function M.executable_for(root, name)
    for _, target in ipairs(M.targets(root)) do
        if target.name == name and target.type == 'EXECUTABLE' and #target.artifacts > 0 then
            return target.artifacts[1]
        end
    end
    return nil
end

---Hand a target's executable to diver's own DAP stack.
---Diver does not use nvim-dap; when its dap module exposes a run
---entry this uses it, otherwise the resolved path is reported so the
---operator can launch it from the DAP surface by hand.
---@param root string
---@param name string
---@return boolean ok
function M.debug_target(root, name)
    local exe = M.executable_for(root, name)
    if exe == nil then
        vim.notify('CMake: no executable artifact for target ' .. name, vim.log.levels.WARN)
        return false
    end
    local ok, dap = pcall(require, 'config.core.dap')
    if ok and type(dap) == 'table' and type(dap.run) == 'function' then
        dap.run({
            name = 'CMake: ' .. name,
            type = 'codelldb',
            request = 'launch',
            program = exe,
            cwd = root,
            stopOnEntry = false,
        })
        return true
    end
    vim.notify('CMake: executable for ' .. name .. ' is ' .. exe .. ' (DAP run entry unavailable)')
    return false
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    local function root()
        return M.project_root(vim.fn.getcwd())
    end
    api.nvim_create_user_command('CMakeBuild', function()
        M.build(root())
    end, { desc = 'Build the CMake project' })
    api.nvim_create_user_command('CMakeConfigure', function(opts)
        M.install_query(root())
        M.configure(root(), opts.args ~= '' and opts.args or nil)
    end, { nargs = '?', desc = 'Configure the CMake project (optional preset)' })
    api.nvim_create_user_command('CMakeDebug', function(opts)
        M.debug_target(root(), opts.args)
    end, { nargs = 1, desc = 'Debug a CMake target via diver DAP' })
    api.nvim_create_user_command('CMakeRun', function(opts)
        local exe = M.executable_for(root(), opts.args)
        if exe == nil then
            vim.notify('CMake: no executable artifact for ' .. opts.args, vim.log.levels.WARN)
            return
        end
        M._runner({ exe }, root(), function(_, lines)
            show_output('cmake-run', lines)
        end)
    end, { nargs = 1, desc = 'Run a CMake target executable' })
    api.nvim_create_user_command('CMakeTargets', function()
        local names = {}
        for _, target in ipairs(M.targets(root())) do
            names[#names + 1] = target.name .. ' (' .. tostring(target.type) .. ')'
        end
        if #names == 0 then
            vim.notify('CMake: no targets (configure first)', vim.log.levels.WARN)
            return
        end
        vim.ui.select(names, { prompt = 'CMake targets' }, function(_, idx)
            if idx ~= nil then
                M.state(root()).target = M.targets(root())[idx].name
            end
        end)
    end, { desc = 'Pick the CMake build target' })
    api.nvim_create_user_command('CMakeTest', function()
        M.test(root())
    end, { desc = 'Run CTest for the CMake project' })
end

return M
