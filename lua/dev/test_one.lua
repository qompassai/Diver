-- /qompassai/diver/lua/dev/test_one.lua
-- Qompass AI Diver Test Runner — single-file worker (Tiger Style)
---@module 'dev.test_one'
--
-- Worker for dev.test: runs exactly ONE test file per nvim process, so a
-- test's os.exit() or Lua error can never swallow a sibling file's
-- verdict (the old single-process luafile chain lost both ways: a `-c`
-- error left the process exit code at 0, and the first plain script's
-- os.exit() silently ended the whole run).
--
-- Invoked by dev.test as:
--   nvim --headless --noplugin -i NONE -u <config>/init.lua \
--     -l <config>/lua/dev/test_one.lua <test-file>
--
-- Contract:
-- - The test file runs under pcall(dofile). A Lua error is reported as
--   `DiverTestOne: ERROR <file>: <err>` on stderr and the process
--   exits 1 — an erroring file can never exit 0.
-- - A test file that calls os.exit(code) itself (the plain-script
--   contract: report file + exit verdict) ends the process with its own
--   code. That code IS the file's verdict and is never overridden.
-- - A test file that returns without exiting exits 0.

local file = arg and arg[1] or nil
if file == nil then
    io.stderr:write('DiverTestOne: no test file argument given\n')
    os.exit(2)
end

local ok, err = pcall(dofile, file)
if not ok then
    io.stderr:write(string.format('DiverTestOne: ERROR %s: %s\n', file, tostring(err)))
    os.exit(1)
end
os.exit(0)
