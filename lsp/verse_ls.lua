-- /qompassai/Diver/lsp/verse_ls.lua
-- Qompass AI Diver Verse LSP Spec
--
-- Estate server: qompassai/verse-ls (Rust), binary `verse-ls`,
-- invoked as `verse-ls --stdio`, project root keyed on .uefnproject.
--
-- STATUS: IN-BUILD (2026-11-23). The server's M0 skeleton is being
-- built in parallel with this spec; no released binary exists yet.
-- The cmd below is therefore guarded on the binary being executable:
-- while `verse-ls` is absent from PATH, the function-form cmd returns
-- an inert client that accepts and drops every request, so enabling
-- this spec is a no-op until the server lands. Epic's own verse-lsp
-- is closed-source and VS Code-only; it is the reference behaviour
-- for this server, never a dependency (Owner ruling, 2026-11-23).
---@source https://github.com/qompassai/verse-ls
return ---@type vim.lsp.Config
{
    cmd = function(dispatchers, _config)
        local binary = vim.fn.exepath('verse-ls')
        if binary == '' then
            -- Inert until the estate server is installed: a client
            -- that answers nothing and never errors.
            local closing = false
            return {
                is_closing = function()
                    return closing
                end,
                notify = function(_method, _params)
                    return true
                end,
                request = function(_method, _params, callback, _notify_reply_callback)
                    if callback then
                        callback(nil, nil)
                    end
                    return true, 0
                end,
                terminate = function()
                    closing = true
                end,
            }
        end
        return vim.lsp.rpc.start(binary, { '--stdio' }, dispatchers)
    end,
    filetypes = { 'verse' },
    root_dir = function(bufnr, on_dir)
        local root = vim.fs.root(bufnr, { '.uefnproject' })
        if root then
            on_dir(root)
        end
    end,
    workspace_required = true,
}
