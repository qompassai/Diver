-- /qompassai/diver/lua/dev/test.lua
-- Qompass AI Diver Test Runner (Tiger Style)
---@module 'dev.test'
--
-- In-editor test runner for the diver `tests/` tree.
--
-- Contract:
-- - Each test file runs in its OWN headless nvim subprocess with the
--   FULL config (`-u init.lua`), never in the current editor instance,
--   via the dev.test_one worker (`-l` route — the same route the plain
--   scripts document in their own headers). One file per process is
--   load-bearing: a plain script's os.exit() verdict and a spec's Lua
--   error must never swallow a sibling file's result. (The previous
--   single-process luafile chain failed both ways: `-c` errors left
--   the subprocess exit code at 0, and the first os.exit() silently
--   truncated the run.)
-- - A file's verdict is its subprocess exit code: 0 = pass, nonzero =
--   fail. Every requested file is accounted for in the output buffer,
--   ending in a summary line; a partial or failed run never presents
--   as a full pass.
-- - `:DiverTest` with no args runs the test file matching the current
--   buffer's subject (e.g. editing `lua/dev/git.lua` runs `tests/dev/`
--   and `tests/git/`); with an arg it runs that path.
-- - `:DiverTestAll` runs the whole `tests/` tree; each file is bounded
--   by TEST_TIMEOUT_MS.
-- - Output goes to a scratch buffer; failures are listed, never thrown.

local M = {}

local api = vim.api

local rce = require('security.rce')

local setup_done = false

---Subprocess wall-clock cap per test file.
M.TEST_TIMEOUT_MS = 120000

---Run one test file in its own headless subprocess via dev.test_one.
---@param root string Config root (stdpath('config')).
---@param rel string Test file path relative to root.
---@return table|nil result vim.system result ({ code, stdout, stderr }).
---@return string|nil exec_err Spawn/timeout error from safe_exec.
local function run_one(root, rel)
    local cmd = {
        'nvim',
        '--headless',
        '--noplugin',
        '-i',
        'NONE',
        '-u',
        root .. '/init.lua',
        '-l',
        root .. '/lua/dev/test_one.lua',
        root .. '/' .. rel,
    }
    return rce.safe_exec(cmd, {
        cwd = root,
        timeout_ms = M.TEST_TIMEOUT_MS,
    })
end

---Run test files, one subprocess each; show output in a scratch buffer.
---@param paths string[] Test files or directories (relative to config root).
local function run_tests(paths)
    local root = vim.fn.stdpath('config')
    local existing = {}
    for _, p in ipairs(paths) do
        local full = root .. '/' .. p
        if vim.fn.filereadable(full) == 1 or vim.fn.isdirectory(full) == 1 then
            existing[#existing + 1] = p
        end
    end
    if #existing == 0 then
        vim.notify('DiverTest: no test files found for ' .. table.concat(paths, ', '), vim.log.levels.WARN)
        return
    end
    -- Expand directories to their *.lua files; keep an explicit file list
    -- so every file can be accounted for in the summary.
    local files = {}
    for _, p in ipairs(existing) do
        local full = root .. '/' .. p
        if vim.fn.isdirectory(full) == 1 then
            for _, f in ipairs(vim.fn.glob(full .. '*.lua', false, true)) do
                files[#files + 1] = f:sub(#root + 2)
            end
        else
            files[#files + 1] = p
        end
    end
    if #files == 0 then
        vim.notify('DiverTest: no .lua test files under ' .. table.concat(existing, ', '), vim.log.levels.WARN)
        return
    end

    vim.notify('DiverTest: running ' .. #files .. ' file(s)…')
    local lines = {}
    local failed = {}
    for _, rel in ipairs(files) do
        lines[#lines + 1] = '== ' .. rel .. ' =='
        local result, exec_err = run_one(root, rel)
        if exec_err ~= nil then
            lines[#lines + 1] = 'ERROR: ' .. exec_err
            failed[#failed + 1] = rel
        elseif result ~= nil then
            for line in (result.stdout .. '\n' .. (result.stderr or '')):gmatch('[^\n]+') do
                lines[#lines + 1] = line
            end
            lines[#lines + 1] = string.format('-- exit code %d --', result.code)
            if result.code ~= 0 then
                failed[#failed + 1] = rel
            end
        end
    end
    lines[#lines + 1] = string.format(
        '== DiverTest summary: %d file(s) run, %d passed, %d failed ==',
        #files,
        #files - #failed,
        #failed
    )
    for _, rel in ipairs(failed) do
        lines[#lines + 1] = 'FAILED: ' .. rel
    end

    -- Reuse the output buffer across runs: naming a second buffer
    -- 'diver-test-output' throws E95, which would break the
    -- listed-never-thrown contract on any repeat :DiverTest.
    local buf = vim.fn.bufnr('diver-test-output')
    if buf ~= -1 and buf ~= api.nvim_get_current_buf() then
        api.nvim_buf_delete(buf, { force = true })
        buf = -1
    end
    if buf == -1 then
        buf = api.nvim_create_buf(false, true)
        api.nvim_buf_set_name(buf, 'diver-test-output')
    end
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    api.nvim_set_current_buf(buf)
    vim.bo[buf].filetype = 'diver-test'
end

---Map a source path to candidate test directories.
---@param src string Absolute source path.
---@return string[] test_dirs
local function test_dirs_for(src)
    local dirs = {}
    -- lua/dev/git.lua -> tests/dev/, tests/git/
    for area in src:gmatch('lua/([^/]+)/') do
        dirs[#dirs + 1] = 'tests/' .. area .. '/'
    end
    -- lua/dev/git.lua -> tests/git.lua, tests/dev_git.lua candidates
    local base = vim.fn.fnamemodify(src, ':t:r')
    dirs[#dirs + 1] = 'tests/' .. base .. '.lua'
    return dirs
end

---Run tests for the current buffer's subject area, or the given path.
function M.run(opts)
    local target = opts.args ~= '' and opts.args or nil
    if target then
        run_tests({ target })
        return
    end
    local src = api.nvim_buf_get_name(0)
    if src == '' then
        vim.notify('DiverTest: no file for current buffer; pass a path', vim.log.levels.WARN)
        return
    end
    run_tests(test_dirs_for(src))
end

---Run the entire tests/ tree.
function M.run_all()
    run_tests({ 'tests/' })
end

function M.setup()
    if setup_done then
        return
    end
    setup_done = true
    api.nvim_create_user_command('DiverTest', function(opts)
        M.run(opts)
    end, { nargs = '?', complete = 'dir', desc = 'Run tests for current buffer or given path' })
    api.nvim_create_user_command('DiverTestAll', function()
        M.run_all()
    end, { desc = 'Run the full diver test suite headless' })
end

return M
