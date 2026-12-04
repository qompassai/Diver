-- /qompassai/Diver/lsp/gdls.lua
-- Qompass AI GDLS Spec
-- Copyright (C) 2025 Qompass AI, All rights reserved
-- ---------------------------------------------------
-- gdls 3.1.1 (kurushimee/gdls, MIT) is the GDScript server of
-- record (Owner ruling 2026-12-04): a standalone stdio server
-- whose analyzer is a frontend port of Godot's own, measured
-- diagnostics-identical to Godot 4.7.2's on the Desperado
-- corpus (0 errors, the same 10 warnings). The fallback of
-- record is gdscript_ls -- the Godot editor's embedded LSP
-- over TCP :6005 -- whose config stays in this tree and whose
-- theodolite seat stays in the bridge for validation duties;
-- it is commented out of the enable lists, not removed.
---@type vim.lsp.Config
return {
    cmd = { ---@type string[]
        '/home/phaedrus/.local/share/theodolite/bin/gdls',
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
