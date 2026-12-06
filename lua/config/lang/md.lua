-- /qompassai/Diver/lua/config/lang/md.lua
-- Qompass AI Diver Markdown Config
---@module 'config.lang.md'
local M = {}
local api = vim.api
local modernize = require('config.lang.modernize')

---Create a buffer-local user command when a Markdown buffer opens.
---Lang commands only exist in buffers of their own language: they never
---pollute command-line completion elsewhere.
---@param name string command name
---@param fn function|string command implementation
---@param opts? table nvim_create_user_command options
local function buf_command(name, fn, opts)
    vim.api.nvim_create_autocmd('FileType', {
        pattern = 'markdown',
        desc = ('Buffer-local command: %s'):format(name),
        callback = function(args)
            vim.api.nvim_buf_create_user_command(args.buf, name, fn, opts or {})
        end,
    })
end

local REPLACEMENTS = {}

function M.md_anchor(link, opts)
    opts = opts or {}
    local prefix = opts.prefix or '#'
    local separator = opts.separator or '-'
    local lowercase = opts.lowercase ~= false
    local result = link
    if lowercase then
        result = string.lower(result)
    end
    return prefix .. result:gsub(' ', separator)
end

function M.md_autocmds()
    api.nvim_create_autocmd('FileType', {
        pattern = {
            'markdown',
            'md',
        },
        callback = function()
            vim.g.mkdp_auto_start = 0
            vim.g.mkdp_auto_close = 0
            vim.g.mkdp_refresh_slow = 1
            vim.g.mkdp_port = ''
            vim.g.mkdp_command_for_global = 0
            vim.g.mkdp_open_to_the_world = 0
            vim.g.mkdp_open_ip = ''
            vim.g.mkdp_combine_preview = 1
            vim.g.mkdp_browser = ''
            vim.g.mkdp_echo_preview_url = 1
            vim.g.mkdp_page_title = '${name}'
            vim.g.mkdp_filetypes = {
                'markdown',
            }
        end,
    })
end

function M.md_config(opts)
    opts = opts or {}
    M.md_anchor(opts)
    M.md_autocmds()
    M.md_preview(opts)
    -- Native renderer (replaces render-markdown.nvim): extmarks +
    -- conceallevel only, no plugin. setup() is idempotent.
    require('config.ui.render').setup(opts)
    M.md_table_mode()
end

function M.md_diagram(opts)
    opts = opts or {}
    -- diagram.nvim requires image.nvim (its lua/diagram/hover.lua requires the
    -- 'image' module), which was removed. Detach from the missing module:
    -- degrade gracefully instead of erroring when it is unavailable.
    local ok, err = pcall(function()
        require('diagram').setup(
            {
                integrations = {
                    require('diagram.integrations.markdown'),
                    require('diagram.integrations.neorg'),
                },
                events = {
                    render_buffer = {
                        'InsertLeave',
                        'BufWinEnter',
                        'TextChanged',
                    },
                    clear_buffer = {
                        'BufLeave',
                    },
                },
                renderer_options = {
                    mermaid = {
                        background = nil,
                        height = 600,
                        theme = 'dark',
                        scale = 1,
                        width = 800,
                    },
                    plantuml = {
                        charset = 'utf-8',
                    },
                    d2 = {
                        theme_id = 'neutral',
                        dark_theme_id = 'dark',
                        scale = 1.0,
                        layout = 'dagre',
                        sketch = true,
                        gnuplot = {
                            size = nil,
                            font = nil,
                            theme = nil,
                        },
                    },
                },
            },
            buf_command('DiagramRender', function()
                require('diagram').render_buffer()
            end, { desc = 'Render diagrams in current buffer' })
        )
    end)
    if not ok then
        vim.notify(
            'diagram.nvim is unavailable (it requires image.nvim, which was removed); diagram rendering disabled: '
                .. tostring(err),
            vim.log.levels.WARN
        )
    end
    return opts
end

function M.md_table_mode()
    api.nvim_create_autocmd('FileType', {
        pattern = {
            'markdown',
            'md',
        },
        callback = function()
            vim.cmd('TableModeEnable')
        end,
    })
end

---Modernize deprecated md syntax in the current buffer.
function M.modernize()
    modernize.buffer('md', REPLACEMENTS, 'md')
end

return M
