-- /qompassai/Diver/lua/utils/statix.lua
-- Qompass AI Diver Statix Binary Guard
---@module 'utils.statix'
--
-- Two unrelated programs answer to the name `statix`: the Nix linter
-- (statix 0.5.x, /usr/bin/statix) and a static-file server (Statix
-- v4.x, ~/.cargo/bin/statix) that shadows the linter on PATH and
-- rejects the `check` subcommand. Every editor surface that runs
-- statix resolves its binary through M.bin(): each candidate is
-- verified against the linter's `--version` banner before use, and
-- resolution fails closed -- nil plus one ERROR notification -- when
-- no candidate is the Nix linter, so the file server is never invoked
-- as the linter and a missing linter is never silently skipped.
local M = {}

local bin ---@type string|false|nil
local notified = false

---Verify that `path` is the statix Nix linter, not the file server.
---@param path string
---@return boolean
local function is_nix_linter(path)
    if vim.fn.executable(path) ~= 1 then
        return false
    end
    local out = vim.fn.system({ path, '--version' })
    if vim.v.shell_error ~= 0 then
        return false
    end
    local banner = vim.trim(vim.split(out, '\n', { plain = true })[1] or '')
    return banner:match('^statix 0%.%d+%.%d+$') ~= nil
end

---Resolve the verified statix Nix linter binary. The result is cached
---for the session: a linter installed mid-session is picked up after
---a restart, and a failed resolution notifies exactly once.
---@return string|nil path absolute path, or nil when no candidate verifies
function M.bin()
    if bin ~= nil then
        return bin or nil
    end
    local candidates = { vim.fn.exepath('statix'), '/usr/bin/statix' }
    local seen = {}
    for _, candidate in ipairs(candidates) do
        if candidate ~= '' and not seen[candidate] then
            seen[candidate] = true
            if is_nix_linter(candidate) then
                bin = candidate
                return candidate
            end
        end
    end
    bin = false
    if not notified then
        notified = true
        vim.notify(
            'statix: no verified Nix linter found ("statix" on PATH is an unrelated file server); '
                .. 'statix checks are disabled',
            vim.log.levels.ERROR
        )
    end
    return nil
end

return M
