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
}
