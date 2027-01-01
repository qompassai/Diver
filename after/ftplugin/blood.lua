-- /qompassai/Diver/after/ftplugin/blood.lua
-- Qompass AI Diver After Ftplugin Blood Config
-- Settings adapted from anomalyco/blood editors/nvim/ftplugin/blood.lua (MIT).
local M = {}

M.commentstring = '// %s'
vim.bo.commentstring = M.commentstring

-- With `//` alone, `gq` would turn all but the first line of a `///`
-- comment into `//` comments.
vim.bo.comments = ':///,://'
vim.bo.shiftwidth = 4
vim.bo.expandtab = true

return M
