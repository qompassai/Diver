-- /qompassai/Diver/lsp/stylua_ls.lua
-- Qompass AI Diver Stylua LSP Spec
-- The settings table below is the StyLua standard of record; the root
-- .stylua.toml mirrors it exactly for CLI use (scripts/check_stylua.sh);
-- mirror drift is checked by scripts/check_stylua_mirror.py.
---@source https://github.com/JohnnyMorganz/StyLua
return ---@type vim.lsp.Config
{
    cmd = {
        'stylua',
        '--lsp',
        '--search-parent-directories',
        '--sort-requires',
        '--respect-ignores',
        '--syntax=All',
    },
    filetypes = {
        'lua',
        'luau',
    },
    on_attach = function(client)
        client.server_capabilities.codeActionProvider = false
        client.server_capabilities.documentFormattingProvider = true
        client.server_capabilities.documentRangeFormattingProvider = true
        client.server_capabilities.completionProvider = nil
        client.server_capabilities.hoverProvider = false
        client.server_capabilities.definitionProvider = false
        client.server_capabilities.referencesProvider = false
        client.server_capabilities.renameProvider = false
    end,
    root_markers = {
        '.editorconfig',
        '.git',
        '.luarc.json',
    },
    settings = {
        stylua = {
            block_newline_gaps = 'Never',
            call_parentheses = 'Always',
            collapse_simple_statement = 'Never',
            column_width = 120,
            indent_type = 'Tabs',
            indent_width = 4,
            line_endings = 'Unix',
            quote_style = 'AutoPreferSingle',
            space_after_function_names = 'Never',
            sort_requires = {
                enabled = true,
            },
            syntax = 'All',
        },
    },
}
