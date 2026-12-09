-- /qompassai/Diver/lsp/snyk_ls.lua
-- Qompass AI Snyk LSP Spec
-- Token resolution: SNYK_TOKEN from the environment wins; otherwise the
-- scoped personal access token is read from Matt's pass store (snyk/pat),
-- falling back to the classic API token (snyk/api). A locked agent or a
-- missing entry yields nil, and the server then reports its usual
-- unauthenticated state instead of the config erroring. Resolution runs
-- in before_init, at server start, never at config load: evaluating it
-- here made every nvim startup pay the pass lookup.
---@return string|nil
local function snyk_token()
    local from_env = os.getenv('SNYK_TOKEN')
    if from_env ~= nil and from_env ~= '' then
        return from_env
    end
    if vim.system == nil then
        return nil
    end
    for _, entry in ipairs({ 'snyk/pat', 'snyk/api' }) do
        local result = vim.system({ 'pass', 'show', entry }, { text = true, timeout = 4000 }):wait()
        if result ~= nil and result.code == 0 and result.stdout ~= nil then
            local token = vim.trim(result.stdout)
            if token ~= '' then
                return token
            end
        end
    end
    return nil
end

---@type vim.lsp.Config
return {
    before_init = function(params, _config)
        -- Inject the token into the initialize params at server start;
        -- init_options below stays token-free (see header).
        params.initializationOptions.token = snyk_token() or vim.NIL
    end,
    cmd = { ---@type string[]
        'snyk',
        'language-server',
        '-l',
        'info',
    },
    filetypes = { ---@type string[]
        'apex',
        'apexcode',
        'c',
        'cpp',
        'cs',
        'dart',
        'dockerfile',
        'elixir',
        'eelixir',
        'go',
        'gomod',
        'groovy',
        'helm',
        'java',
        'javascript',
        'json',
        'kotlin',
        'objc',
        'objcpp',
        'php',
        'python',
        'requirements',
        'ruby',
        'rust',
        'scala',
        'swift',
        'terraform',
        'terraform-vars',
        'typescript',
        'yaml',
    },
    init_options = {
        -- nvim-lspconfig ships activateSnykCode = 'false'; diver turns SAST
        -- ON: this server exists to pre-audit code to the same bar an
        -- external Snyk assessment applies, not to watch dependencies only.
        activateSnykCode = 'true',
        activateSnykIac = 'true',
        activateSnykOpenSource = 'true',
        integrationName = 'Neovim',
        integrationVersion = tostring(vim.version()),
        -- Token auth is the only auth snyk-ls supports in Neovim. The
        -- token is injected by before_init above (snyk_token():
        -- environment, then the pass store) and never hardcoded here.
        -- Scanning executes package managers against the tree, so snyk-ls
        -- scans trusted folders only. Trust the roots that hold Matt's
        -- repositories, per Snyk's guidance; anything outside them prompts.
        trustedFolders = { ---@type string[]
            vim.fn.expand('~/.GH/Qompass'),
            vim.fn.expand('~/workspace'),
        },
    },
    root_markers = { ---@type string[]
        '.git',
        '.snyk',
    },
}
