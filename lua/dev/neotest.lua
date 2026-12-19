-- /qompassai/diver/lua/dev/neotest.lua
-- Qompass AI Diver Neotest Wiring (Tiger Style)
---@module 'dev.neotest'
--
-- Neotest is wired for the busted corpus ONLY (tests/busted/**). The
-- head-to-head trial (neotest-trial-20261206) measured neotest +
-- neotest-busted reproducing the busted CLI ground truth exactly
-- (unit 243 pass / 2 fail, the same two tests by name; integration
-- 28/28), while :DiverTest remains the runner of record for the
-- plain-script and testmore suites, which no neotest adapter claims.
-- No python, jest, golang, rust or plenary adapter is wired: diver's
-- tree has no tests in those shapes, and the plenary adapter would
-- fight the busted adapter over the same *_spec.lua files.
--
-- Three cures from the trial are load-bearing:
-- - the neotest pin is upstream HEAD (lua/plugin/init.lua): the old
--   pin deadfb1 is broken on nvim 0.13-dev, whose treesitter
--   iter_matches returns node lists the old code cannot read;
-- - the busted adapter runs with local_luarocks_only = false, or it
--   never finds the user-tree busted installed on this host;
-- - tests/busted/helpers/init.lua installs its vim stub only when
--   no real vim global exists, or the adapter's `nvim -l` route
--   clobbers nvim's own loader.
--
-- Requiring this module registers nothing and performs no I/O;
-- M.setup() runs neotest's setup. The plugin specs live in
-- lua/plugin/init.lua and this module is driven from its
-- plugin_setup table, not from dev.setup(): plugin/init.lua runs
-- after dev.setup(), when neotest is on the runtimepath.

local M = {}

local setup_done = false

---Run neotest's setup with the busted adapter only.
---@return boolean ok False when neotest or the adapter is unavailable.
function M.setup()
    if setup_done then
        return true
    end
    local has_neotest, neotest = pcall(require, 'neotest')
    local has_adapter, adapter = pcall(require, 'neotest-busted')
    if not has_neotest or not has_adapter then
        vim.notify('dev.neotest: neotest or neotest-busted unavailable', vim.log.levels.WARN)
        return false
    end
    neotest.setup({
        adapters = {
            adapter({ local_luarocks_only = false }),
        },
    })
    setup_done = true
    return true
end

---Whether M.setup() has completed in this session (gate probe).
---@return boolean
function M.is_setup()
    return setup_done
end

return M
