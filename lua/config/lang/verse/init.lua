-- /qompassai/Diver/lua/config/lang/verse/init.lua
-- Qompass AI Diver Verse Lang Config
--
-- Verse (Epic Games): UEFN today, UE6 gameplay per Epic's roadmap.
-- This module carries the Verse-specific configuration the rest of
-- Diver needs: where the generated API digests live for a project and
-- where the estate language server (qompassai/verse-ls, Rust, IN-BUILD)
-- is expected. The full style standard is TIGER_STYLE_VERSE.md beside
-- this file; the LSP spec itself is lsp/verse_ls.lua.
--
-- Tiger Style rules for this module (per TEMPLATE.lua):
-- 1. Alphabetical order everywhere; dependency order wins only where
--    Lua requires it.
-- 2. NO side effects at require time. Everything goes inside
--    M.setup(), guarded by a once-flag.
---@module 'config.lang.verse'

local M = {}

-- ── 1. Locals (alphabetical) ──────────────────────────────────────
local api = vim.api
local fn = vim.fn

-- ── 2. Constants (alphabetical) ───────────────────────────────────
local DIGEST_FILES = {
    'Fortnite.digest.verse',
    'UnrealEngine.digest.verse',
    'Verse.digest.verse',
}
local FILETYPE = 'verse'
local GROUP = 'lang_verse'

-- ── 3. Configuration (alphabetical) ────────────────────────────────
---Verse configuration. digest_dir: directory holding the generated
---*.digest.verse files for the current project ('' = unset; UEFN
---regenerates them per project, so there is no sane global default).
---server_path: override for the verse-ls binary ('' = resolve
---'verse-ls' on PATH; the server is IN-BUILD, see lsp/verse_ls.lua).
M.config = {
    digest_dir = '',
    server_path = '',
}

-- ── 4. Local helpers (alphabetical) ────────────────────────────────
---Create the buffer-local VerseDigests command on a verse buffer.
---@param bufnr integer
local function create_digests_command(bufnr)
    api.nvim_buf_create_user_command(bufnr, 'VerseDigests', function()
        local files = M.digest_files()
        if #files == 0 then
            vim.notify('verse: no digest files found for this project', vim.log.levels.WARN)
            return
        end
        vim.notify('verse digests:\n' .. table.concat(files, '\n'), vim.log.levels.INFO)
    end, { desc = 'List the Verse API digest files for this project' })
end

---Resolve the digest directory: explicit config wins, otherwise the
---project root's directory when the buffer sits in a UEFN project.
---@param bufnr integer
---@return string|nil
local function digest_dir_for(bufnr)
    if M.config.digest_dir ~= '' then
        return M.config.digest_dir
    end
    local root = vim.fs.root(bufnr, { '.uefnproject' })
    return root
end

-- ── 5. Public API (alphabetical) ───────────────────────────────────
---List the digest files present for the current buffer's project.
---@return string[] paths of digest files that exist on disk
function M.digest_files()
    local dir = digest_dir_for(api.nvim_get_current_buf())
    local found = {}
    if not dir then
        return found
    end
    for _, name in ipairs(DIGEST_FILES) do
        local path = vim.fs.joinpath(dir, name)
        if fn.filereadable(path) == 1 then
            found[#found + 1] = path
        end
    end
    return found
end

---Resolve the verse-ls server binary, or nil while it is not
---installed (the server is in-build; nil is the expected answer
---until it lands). lsp/verse_ls.lua applies the same guard.
---@return string|nil
function M.server_binary()
    if M.config.server_path ~= '' then
        return fn.executable(M.config.server_path) == 1 and M.config.server_path or nil
    end
    local path = fn.exepath('verse-ls')
    return path ~= '' and path or nil
end

---Set up Verse tooling. Idempotent: safe to call multiple times.
function M.setup()
    if M._setup_done then
        return
    end
    M._setup_done = true

    local group = api.nvim_create_augroup(GROUP, { clear = true })

    api.nvim_create_autocmd('FileType', {
        group = group,
        pattern = FILETYPE,
        desc = 'Buffer-local command: VerseDigests',
        callback = function(args)
            create_digests_command(args.buf)
        end,
    })

    -- setup() runs from the lazy loader during the first FileType
    -- dispatch, so the autocmd above cannot see the buffer that
    -- triggered it. Cover buffers that are already verse.
    for _, bufnr in ipairs(api.nvim_list_bufs()) do
        if vim.bo[bufnr].filetype == FILETYPE then
            create_digests_command(bufnr)
        end
    end
end

return M
