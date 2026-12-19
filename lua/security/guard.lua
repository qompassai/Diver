-- /qompassai/diver/lua/security/guard.lua
-- Qompass AI Diver Sensitive File Guard
-- vim: ts=4 sw=4 sts=4 et
---Sensitive-file guard — refuses to let secrets into the editor session.
---
---Plain-language version: some files should never be opened in a full
---Neovim session — SSH keys, cloud credentials, tokens. If they load,
---plugins, LSP servers, AI tools, and session snapshots can all see them.
---This module wipes those buffers at read time, before anything else runs.
---
---Security model: this is a seatbelt, not a vault. It stops accidental
---exposure inside this editor. It does not protect secrets from anything
---outside Neovim, and a user can always bypass it with `nvim -u NONE`.
---
---Failure shapes that shaped the wipe: deleting a buffer is unsafe inside
---the temporary autocmd window a picker-style read goes through (the delete
---breaks that window, E813) and inside a 'winfixbuf' window (the delete
---forces a buffer switch the window forbids, E1513), so in those contexts
---the guard scrubs the content in place and deletes once the context
---unwinds. And BufRead can be suppressed outright when a file is opened
---from an autocmd that was not created with nested=true, so an enter/show
---net re-checks any unhandled sensitive buffer. Whenever the primary wipe
---cannot run, the guard writes the file, the catch line, and the opening
---context to its own log under the state directory; it never throws, and
---it stays silent while it works.
---@module 'security.guard'

local M = {}

local api = vim.api
local fn = vim.fn

---Master switch. Set false to open a sensitive file deliberately.
---(Still prefer `nvim -u NONE` for intentional secret edits.)
M.enabled = true

---Glob patterns (matched against the absolute path) treated as sensitive.
---Deliberately broad: a false positive costs one bypass, a false negative
---costs a leaked secret.
---@type string[]
M.patterns = {
    '*.env',
    '*.env.*',
    '*.key',
    '*.p12',
    '*.pem',
    '*.pfx',
    '*credential*',
    '*secret*',
    '*token*',
    '*/.aws/*',
    '*/.azure/*',
    '*/.config/gcloud/*',
    '*/.gnupg/*',
    '*/.ssh/*',
}

local AUGROUP = 'DiverSecurityGuard'
local setup_done = false

---@param path string absolute file path
---@return boolean true when the path matches a sensitive pattern
---@nodiscard
function M.is_sensitive(path)
    assert(type(path) == 'string', 'security.guard.is_sensitive: path must be a string')
    if path == '' then
        return false
    end
    for _, pattern in ipairs(M.patterns) do
        if fn.match(path, fn.glob2regpat(pattern)) >= 0 then
            return true
        end
    end
    return false
end

---Append one entry to the guard's own failure log (never raises).
---
---The log sits in the state directory and stays silent while the guard
---works: an entry exists only when the primary wipe could not run in the
---opening context, or a step inside the wipe failed. Each entry names the
---file, the guard line that caught the failure, and the opening method,
---so the next diagnosis starts from the log instead of a copied error.
---@param path string absolute file path (buffer name when no path is known)
---@param buf integer
---@param method string opening context, e.g. 'BufReadPost/winfixbuf-window'
---@param kind string 'degraded' | 'error'
---@param err string what failed, flattened to one line
local function log_failure(path, buf, method, kind, err)
    -- The catch line is the first caller frame inside this file, skipping
    -- log_failure itself: it is where the failure was caught, which is
    -- what the next diagnosis needs.
    local line = -1
    for level = 2, 8 do
        local info = debug.getinfo(level, 'Snl')
        if info == nil then
            break
        end
        if
            info.name ~= 'log_failure'
            and info.currentline > 0
            and info.short_src:find('security/guard.lua', 1, true)
        then
            line = info.currentline
            break
        end
    end
    pcall(function()
        local log_path = fn.stdpath('state') .. '/security-guard.log'
        if fn.getfsize(log_path) > 262144 then
            os.rename(log_path, log_path .. '.old')
        end
        local flat = tostring(err):gsub('%s+', ' ')
        local handle = io.open(log_path, 'a')
        if handle ~= nil then
            handle:write(
                ('%s\tkind=%s\tmethod=%s\tfile=%s\tbuf=%d\tline=%d\terror=%s\n'):format(
                    os.date('%Y-%m-%dT%H:%M:%S%z'),
                    kind,
                    method,
                    path,
                    buf,
                    line,
                    flat
                )
            )
            handle:close()
        end
    end)
end

---Refuse one sensitive buffer: wipe it, or scrub it in place when the
---opening context makes a synchronous delete unsafe. Never raises.
---@param buf integer
---@param path string absolute file path
---@param method string autocmd event that delivered the buffer
---@param defer_delete boolean true from the enter/show net: the buffer is
---already loaded and other callbacks in the same event chain may still
---hold its id, so scrub in place and only ever delete asynchronously
local function refuse(buf, path, method, defer_delete)
    pcall(function()
        vim.b[buf].guard_refused = true
    end)
    -- The opening context decides whether a synchronous delete is safe.
    -- It is unsafe inside the temporary autocmd window (a picker-style
    -- bufload reads through it; the delete breaks the window, E813) and
    -- inside a 'winfixbuf' window (the delete forces a buffer switch the
    -- window forbids, E1513). There the content is scrubbed in place —
    -- still synchronously, before FileType/LSP/AI can attach — and the
    -- delete is retried once the context unwinds.
    local win = fn.bufwinid(buf)
    local autocmd_window = api.nvim_get_current_buf() == buf and fn.win_gettype() == 'autocmd'
    local fixed_window = win ~= -1 and vim.wo[win].winfixbuf
    local context = 'undisplayed'
    if autocmd_window then
        context = 'autocmd-window'
    elseif fixed_window then
        context = 'winfixbuf-window'
    elseif win ~= -1 then
        context = 'current-window'
    end
    local where = method .. '/' .. context
    local deleted = false
    if not defer_delete and win ~= -1 and not autocmd_window and not fixed_window then
        local ok, err = pcall(api.nvim_buf_delete, buf, { force = true })
        deleted = ok
        if not ok then
            log_failure(path, buf, where, 'error', 'buffer delete failed: ' .. tostring(err))
        end
    end
    local scrubbed = false
    if not deleted and api.nvim_buf_is_valid(buf) then
        if fixed_window then
            log_failure(
                path,
                buf,
                where,
                'degraded',
                'buffer delete deferred: window is winfixbuf; contents scrubbed, delete retried async'
            )
        end
        -- Fail closed, synchronously: kill the undo tree first so the
        -- scrub cannot be undone back to the secret, then blank the
        -- lines in place. A holder may have locked the buffer
        -- nomodifiable; unlock it just for the blanking and re-lock after.
        local locked = false
        local ok, err = pcall(function()
            vim.bo[buf].undofile = false
            vim.bo[buf].undolevels = -1
            if not vim.bo[buf].modifiable then
                vim.bo[buf].modifiable = true
                locked = true
            end
            api.nvim_buf_set_lines(buf, 0, -1, false, {})
            vim.bo[buf].modified = false
            vim.bo[buf].buftype = 'nofile'
            vim.bo[buf].bufhidden = 'wipe'
        end)
        if locked then
            pcall(function()
                vim.bo[buf].modifiable = false
            end)
        end
        scrubbed = ok
        if not ok then
            log_failure(path, buf, where, 'error', 'content scrub failed: ' .. tostring(err))
        end
        -- Retry the real delete once the current context unwinds.
        vim.schedule(function()
            if api.nvim_buf_is_valid(buf) then
                pcall(api.nvim_buf_delete, buf, { force = true })
            end
        end)
    end
    local notified = pcall(
        vim.notify,
        ('[guard] Refused sensitive file: %s\nOpen with `nvim -u NONE` if intentional.%s'):format(
            fn.fnamemodify(path, ':~'),
            scrubbed and '\n(Buffer delete failed in this context; contents scrubbed instead.)' or ''
        ),
        vim.log.levels.WARN
    )
    if not notified then
        log_failure(path, buf, where, 'error', 'refusal notification failed')
    end
end

---Wire up the guard. Idempotent.
function M.setup()
    if setup_done then
        return M
    end
    setup_done = true

    -- Buffers marked sensitive during BufReadPre. Vim forbids deleting a
    -- buffer inside *ReadPre (E201), so we mark there and wipe in
    -- BufReadPost — which still fires before FileType, so no filetype
    -- detection, LSP, AI tool, or session snapshot ever sees the content.
    ---@type table<integer, string>
    local pending_wipe = {}

    api.nvim_create_augroup(AUGROUP, { clear = true })
    api.nvim_create_autocmd({ 'BufEnter', 'BufWinEnter', 'CursorHold', 'CursorHoldI', 'WinEnter' }, {
        callback = function(args)
            if not M.enabled then
                return
            end
            -- Safety net: BufRead* does not fire when a file is opened
            -- from inside another autocmd that was not created with
            -- nested=true, so a sensitive buffer can load unmarked.
            -- Re-check any unhandled file buffer when it is entered or
            -- shown; refuse() flags the buffers it has handled, so this
            -- stays a no-op on the normal read path.
            local ok, err = pcall(function()
                if vim.b[args.buf].guard_refused or vim.bo[args.buf].buftype ~= '' then
                    return
                end
                local name = api.nvim_buf_get_name(args.buf)
                if name == '' then
                    return
                end
                local path = fn.fnamemodify(name, ':p')
                if M.is_sensitive(path) then
                    refuse(args.buf, path, args.event, true)
                end
            end)
            if not ok then
                local name_ok, name = pcall(api.nvim_buf_get_name, args.buf)
                log_failure(name_ok and name or '', args.buf, args.event, 'error', tostring(err))
            end
        end,
        desc = 'Refuse sensitive buffers that slipped past BufRead (unnested autocmd opens)',
        group = AUGROUP,
    })
    api.nvim_create_autocmd('BufReadPost', {
        callback = function(args)
            local path = pending_wipe[args.buf]
            if path == nil then
                return
            end
            pending_wipe[args.buf] = nil
            local ok, err = pcall(refuse, args.buf, path, 'BufReadPost', false)
            if not ok then
                log_failure(path, args.buf, 'BufReadPost', 'error', tostring(err))
            end
        end,
        desc = 'Wipe marked sensitive buffers before FileType/LSP runs',
        group = AUGROUP,
    })
    api.nvim_create_autocmd('BufReadPre', {
        callback = function(args)
            if not M.enabled then
                return
            end
            local path = fn.fnamemodify(args.file, ':p')
            if M.is_sensitive(path) then
                pending_wipe[args.buf] = path
            end
        end,
        desc = 'Mark sensitive files for wipe before plugins/LSP/AI see them',
        group = AUGROUP,
    })
    api.nvim_create_autocmd('BufWipeout', {
        callback = function(args)
            pending_wipe[args.buf] = nil
        end,
        desc = 'Drop pending guard marks with the buffer',
        group = AUGROUP,
    })

    api.nvim_create_user_command('GuardToggle', function()
        M.enabled = not M.enabled
        vim.notify(
            ('[guard] %s'):format(M.enabled and 'enabled' or 'DISABLED — sensitive files will open'),
            M.enabled and vim.log.levels.INFO or vim.log.levels.WARN
        )
    end, { desc = 'Toggle the sensitive-file guard' })

    return M
end

return M
