-- /qompassai/Diver/lsp/glsld_ls.lua
-- Qompass AI GLSLD LSP Spec
---@source https://github.com/daiyousei-qz/glsld
return ---@type vim.lsp.Config
{
    cmd = {
        '/home/phaedrus/.work/toolchains/theodolite/bin/glsl-lsp',
    },
    filetypes = {
        'comp',
        'glsl',
        'vert',
        'frag',
        'geom',
        'tesc',
        'tese',
    },
    on_attach = function(client, bufnr)
        -- 0.14 Capability framework: live-probed 2026-12-18 advertising
        -- inlayHint; opt this server in per-server. Config on_attach
        -- runs after core's defensive global default, which stays off
        -- for unmeasured servers.
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
    end,
}
