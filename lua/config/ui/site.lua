--- Site preview helpers — preview the qompass.ai site while editing it.
---
--- Plain-language version: three views of the same route — the rendered
--- page in a browser (:SiteOpen), the HTML the server actually sent
--- (:SiteSource, a view-source: URL), and the Leptos source in this
--- editor. Two fidelity tiers: the cargo-leptos watch build for editing
--- (:SiteWatch), and the prerendered dist/ tree served statically
--- (:SiteProd) as a ship check. The terminals are config.ui.float
--- instances; :SiteStop wipes their buffers, and the pty hangup takes
--- the server process trees with them.
---@module 'config.ui.site'
-- /qompassai/Diver/lua/config/ui/site.lua
-- Qompass AI Diver UI Site Preview
-- Copyright (C) 2026 Qompass AI, All rights reserved
------------------------------------------------------
local M = {}
local api = vim.api
local fn = vim.fn
local levels = vim.log.levels
local notify = vim.notify
local ucmd = api.nvim_create_user_command

local float = require('config.ui.float')
local platform = require('utils.platform')

local setup_done = false
local group -- augroup id for the BufWipeout state cleanup, set in setup().

local BIND_ALL = '0.0.0.0' -- servers listen on every interface; URLs still use the Tailscale host.
local FLOAT_ID_PROD = 'site-prod' -- float id of the static dist/ server instance.
local FLOAT_ID_WATCH = 'site-watch' -- float id of the cargo-leptos watch instance.
local HOST_FALLBACK = '127.0.0.1' -- URL host when tailscale reports nothing usable.
local HOST_WAIT_TIMEOUT_MS = 3000 -- bound on the one-shot `tailscale ip -4` probe.
local ROUTE_CHARS_MAX = 200 -- longest route this module will build a URL for.

---@class config.ui.site.Config
---@field url_host string? Host used in browser URLs: Tailscale IPv4 of this machine, resolved at start time; loopback fallback. Servers bind 0.0.0.0 regardless.
---@field preview_port integer Port the cargo-leptos watch server binds.
---@field prod_port integer Port the static dist/ server binds.
---@field reload_port integer Port the cargo-leptos live-reload socket binds.
---@field root string Absolute path of the qompass.ai working tree.

--- Factory defaults. Never mutated; M.config is rebuilt from this on
--- every setup().
---@type config.ui.site.Config
M.default_config = {
    preview_port = 3000,
    prod_port = 3002,
    reload_port = 3001,
    root = platform.home_join('.GH', 'Qompass', 'qompass.ai'),
}

---@type config.ui.site.Config
M.config = vim.tbl_deep_extend('force', {}, M.default_config)

---@type { last_route: string, prod_buf: integer?, watch_buf: integer? }
local state = {
    last_route = '/',
}

---@type table? float instance driving the cargo-leptos watch terminal
local watch_float
---@type table? float instance driving the static dist/ server terminal
local prod_float

--- Resolve the URL host once and cache it in M.config: the first line
--- of `tailscale ip -4` when it is a plain IPv4 address, else loopback.
---@return string host
local function url_host()
    if M.config.url_host ~= nil then
        return M.config.url_host
    end
    local host = HOST_FALLBACK
    if fn.executable('tailscale') == 1 then
        local completed = vim.system({ 'tailscale', 'ip', '-4' }, { text = true }):wait(HOST_WAIT_TIMEOUT_MS)
        if completed.code == 0 and completed.stdout ~= nil then
            local candidate = completed.stdout:match('^%S+')
            if candidate ~= nil and candidate:match('^%d+%.%d+%.%d+%.%d+$') ~= nil then
                host = candidate
            end
        end
    end
    M.config.url_host = host
    return host
end

--- Open a URL in the desktop browser, codebase idiom: vim.ui.open
--- first, xdg-open as the fallback.
---@param url string
local function open_url(url)
    local opened = false
    if vim.ui.open ~= nil then
        opened = pcall(vim.ui.open, url)
    end
    if not opened then
        vim.system({ 'xdg-open', url }, { detach = true })
    end
end

--- Stop a server by wiping its float terminal buffer: the pty hangup
--- takes the whole process tree with it.
---@param buf integer? terminal buffer number recorded by an on_open hook
local function wipe_terminal(buf)
    if buf ~= nil and api.nvim_buf_is_valid(buf) then
        api.nvim_buf_delete(buf, { force = true })
    end
end

--- Create the two float instances (watch + prod). Each records its
--- terminal buffer into state from float's on_open hook, which is the
--- handle :SiteStop wipes and the liveness test :SiteProd reads.
local function build_floats()
    watch_float = float.setup({
        cmd = { 'cargo', 'leptos', 'watch' },
        cwd = M.config.root,
        env = {
            LEPTOS_RELOAD_PORT = tostring(M.config.reload_port),
            LEPTOS_SITE_ADDR = BIND_ALL .. ':' .. M.config.preview_port,
            PATH = vim.env.PATH or '',
        },
        id = FLOAT_ID_WATCH,
        on_open = function(_, buf)
            state.watch_buf = buf
        end,
    })
    prod_float = float.setup({
        cmd = {
            'python3',
            '-m',
            'http.server',
            tostring(M.config.prod_port),
            '--bind',
            BIND_ALL,
            '--directory',
            M.config.root .. '/dist',
        },
        cwd = M.config.root,
        id = FLOAT_ID_PROD,
        on_open = function(_, buf)
            state.prod_buf = buf
        end,
    })
end

--- Build the preview URL for a route; opts.prod selects the static
--- dist/ server's port instead of the watch server's.
---@param route string Absolute path beginning with '/'.
---@param opts? { prod?: boolean }
---@return string url
function M.url(route, opts)
    assert(type(route) == 'string' and route:sub(1, 1) == '/', 'site.url: route must be an absolute path')
    local port = M.config.preview_port
    if opts ~= nil and opts.prod == true then
        port = M.config.prod_port
    end
    return 'http://' .. url_host() .. ':' .. port .. route
end

--- Validate a route: an absolute path, bounded length, no whitespace
--- or control characters (it lands in a URL verbatim).
---@param route any
---@return string? route
---@return string? err
function M.validate_route(route)
    if type(route) ~= 'string' then
        return nil, 'route must be a string'
    end
    if #route > ROUTE_CHARS_MAX then
        return nil, 'route is longer than ' .. ROUTE_CHARS_MAX .. ' characters'
    end
    if route:sub(1, 1) ~= '/' then
        return nil, 'route must start with /'
    end
    if route:find('[%s%c]') ~= nil then
        return nil, 'route must not contain whitespace or control characters'
    end
    return route
end

--- The route a command acts on: its argument when given, else the
--- last route any :Site* command touched (the toggle memory).
---@param cmd_opts table nvim_create_user_command callback options.
---@return string? route
---@return string? err
local function route_from_args(cmd_opts)
    local raw = cmd_opts.args
    if raw == nil or raw == '' then
        return state.last_route
    end
    return M.validate_route(raw)
end

---@param cmd_opts table nvim_create_user_command callback options.
local function cmd_open(cmd_opts)
    local route, err = route_from_args(cmd_opts)
    if route == nil then
        notify('site open: ' .. (err or 'invalid route'), levels.ERROR)
        return
    end
    state.last_route = route
    open_url(M.url(route))
end

---@param cmd_opts table nvim_create_user_command callback options.
local function cmd_prod(cmd_opts)
    local route, err = route_from_args(cmd_opts)
    if route == nil then
        notify('site prod: ' .. (err or 'invalid route'), levels.ERROR)
        return
    end
    state.last_route = route
    if state.prod_buf ~= nil and api.nvim_buf_is_valid(state.prod_buf) then
        prod_float.toggle()
        return
    end
    if fn.filereadable(M.config.root .. '/dist/index.html') ~= 1 then
        notify(
            'site prod: no dist/ build under '
                .. M.config.root
                .. ' — run cargo leptos build --release and scripts/prerender.sh first',
            levels.ERROR
        )
        return
    end
    prod_float.toggle()
    open_url(M.url(route, { prod = true }))
end

---@param cmd_opts table nvim_create_user_command callback options.
local function cmd_source(cmd_opts)
    local route, err = route_from_args(cmd_opts)
    if route == nil then
        notify('site source: ' .. (err or 'invalid route'), levels.ERROR)
        return
    end
    state.last_route = route
    open_url('view-source:' .. M.url(route))
end

local function cmd_stop()
    local stopped = {}
    if state.prod_buf ~= nil then
        prod_float.close(FLOAT_ID_PROD)
        wipe_terminal(state.prod_buf)
        state.prod_buf = nil
        table.insert(stopped, 'prod')
    end
    if state.watch_buf ~= nil then
        watch_float.close(FLOAT_ID_WATCH)
        wipe_terminal(state.watch_buf)
        state.watch_buf = nil
        table.insert(stopped, 'watch')
    end
    if #stopped > 0 then
        notify('site: stopped ' .. table.concat(stopped, ' and '), levels.INFO)
    else
        notify('site: no preview servers running', levels.WARN)
    end
end

local function cmd_watch()
    watch_float.toggle()
end

---Register the :Site* family of user commands.
---@return nil
function M.create_commands()
    ucmd('SiteOpen', cmd_open, {
        desc = 'Open the site preview (visuals) in a browser',
        nargs = '?',
    })
    ucmd('SiteProd', cmd_prod, {
        desc = 'Toggle the production dist/ preview server',
        nargs = '?',
    })
    ucmd('SiteSource', cmd_source, {
        desc = 'Open the served source (view-source:) for the preview route',
        nargs = '?',
    })
    ucmd('SiteStop', cmd_stop, {
        desc = 'Stop the site watch and prod preview servers',
    })
    ucmd('SiteWatch', cmd_watch, {
        desc = 'Toggle the cargo-leptos watch preview terminal',
    })
end

---Wire the float instances, the buffer-lifecycle cleanup, and the
---:Site* commands. Safe to call more than once; later calls are no-ops.
---@param opts? config.ui.site.Config User overrides, merged over the defaults.
---@return boolean ok true when site preview setup completed
function M.setup(opts)
    if setup_done then
        return true
    end
    setup_done = true
    M.config = vim.tbl_deep_extend('force', {}, M.default_config, opts or {})
    build_floats()
    group = api.nvim_create_augroup('UiSite_terminal_lifecycle', { clear = true })
    api.nvim_create_autocmd('BufWipeout', {
        group = group,
        callback = function(event)
            if state.prod_buf == event.buf then
                state.prod_buf = nil
            end
            if state.watch_buf == event.buf then
                state.watch_buf = nil
            end
        end,
    })
    M.create_commands()
    return true
end

return M
