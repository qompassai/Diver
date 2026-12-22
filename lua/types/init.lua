#!/usr/bin/env lua5.1, JIT
-- /qompassai/Diver/lua/types/init.lua
-- Qompass AI Diver Types
---@module 'types'
-- Require order in this file is load order, not alphabetical (S-11 exception):
-- the sequence is semantic composition order; do not sort it.
local M = {} ---@version JIT
require('types.core.autocmds')
require('types.core.fixer')
require('types.core.lazy')
require('types.core.lint')
require('types.core.lsp')
require('types.core.plugins')
require('types.core.quickfix')
require('types.core.schema')
require('types.core.tree')
require('types.lang.c')
require('types.lang.cpp')
require('types.lang.lua')
require('types.lang.python')
require('types.lang.rattle')
require('types.lang.ts')
require('types.lang.zig')
require('types.nvim')
require('types.ui.colors')
require('types.ui.html')
require('types.ui.icons')
require('types.ui.image')
require('types.ui.line')
require('types.media.encoder')
require('types.media.rpc')
require('types.media.video')
require('types.security.blue.dap')
require('types.security.blue.gpg')
require('types.security.red.red')
require('types.utils.unreal')
require('types.utils.vulkan')
require('types.utils.wp')
return M
