local M = {}

-- Verse comments are `#` line comments and `<# #>` block comments
-- (the digest files and the Book of Verse both use them).
M.commentstring = '# %s'
vim.bo.commentstring = M.commentstring

return M
