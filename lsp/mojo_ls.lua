-- /qompassai/Diver/lsp/mojo_ls.lua
-- Qompass AI Diver Mojo LSP Spec
---@source  https://github.com/modularml/mojo
local uv = vim.uv
-- Candidate server paths are in resolution order (the estate toolchain
-- pin first), not alphabetical: order is the priority contract here.
-- The server locates its stdlib relative to its own binary, so no
-- MOJO_STDLIB_PATH / CONDA_PREFIX env is set: the pixi paths the old
-- config exported do not exist on primo, and the bare `mojo-lsp-server`
-- name is not on PATH there either (both reproduced 2026-12-03 — the
-- server never spawned and diagnostics silently read zero).
local server_candidates = {
    '~/.local/share/pax/mojo-ptx-20261127/venv/bin/mojo-lsp-server',
    '~/.local/share/mojo/.pixi/envs/default/bin/mojo-lsp-server',
}
---@return string
local function resolve_server()
    for _, candidate in ipairs(server_candidates) do
        local expanded = vim.fn.expand(candidate)
        if expanded ~= '' and uv.fs_stat(expanded) ~= nil then
            return expanded
        end
    end
    return 'mojo-lsp-server'
end
return ---@type vim.lsp.Config
{
    cmd = {
        resolve_server(),
        '--log=info',
        -- '--pretty',
        --  '--attach-debugger-on-startup',
    },
    filetypes = {
        'mojo',
    },
    root_markers = {
        {
            'pixi.toml',
            'pixi.lock',
        },
        {
            '.git',
        },
    },
}
