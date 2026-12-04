-- /qompassai/Diver/lsp/beckett_ls.lua
-- Qompass AI Beckett Spec
-- Copyright (C) 2025 Qompass AI, All rights reserved
-- ---------------------------------------------------
-- beckett 0.1.0 (qompassai/beckett, Apache-2.0) is the
-- GDScript server of record (Owner ruling 2026-12-04): the
-- estate's clean-room Rust server, measured
-- diagnostics-identical to Godot 4.7.2's analyzer on the
-- Desperado corpus (26/26 files exact; 0 errors, the same 10
-- warnings; parity gate in the beckett repo). The fallback
-- of record is gdls_ls -- gdls 3.1.1 (kurushimee/gdls, MIT)
-- -- whose config stays in this tree and whose seat stays
-- in the bridge; it is commented out of the enable lists,
-- not removed. gdscript_ls (the Godot editor's embedded
-- LSP over TCP :6005) remains the second fallback, also
-- commented out.
---@type vim.lsp.Config
return {
    cmd = { ---@type string[]
        '/home/phaedrus/.local/share/theodolite/bin/beckett',
    },
    filetypes = { ---@type string[]
        'gdscript',
    },
    root_markers = { ---@type string[]
        'project.godot',
        '.git',
    },
    settings = {},
}
