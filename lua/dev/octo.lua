-- dev/octo.lua
-- GitHub inside the editor: pwntester/octo.nvim wired into diver with its
-- FULL surface -- issues, pull requests, review threads, comments,
-- reactions, and write actions (comment, review submit, merge). Nothing
-- is amputated to read-only. Octo talks to GitHub through the `gh` CLI;
-- this module owns diver's octo configuration, the browse keymaps, and
-- the one guarded merge entry point described below.
--
-- GOVERNANCE (D-1304, Owner ruling 2026-12-06): in-editor GitHub writes
-- are Owner acts under the same per-push discipline as a command-line
-- push. A merge must never be a one-keystroke silent act. Octo's own
-- single-PR merge path (octo.commands.merge_pr, reached from the
-- <localleader>pm family and the picker) asks for NO confirmation at the
-- pinned revision, so those merge-class buffer mappings are disabled
-- here through octo's own configuration (a blank lhs is skipped by
-- octo.utils.apply_mappings) and the only merge route is :OctoMerge,
-- which demands an explicit vim.fn.confirm answer (default: Cancel)
-- before it calls octo. An agent must never drive octo write actions
-- headlessly; octo is an interactive, Owner-driven surface.
--
-- Requiring this module registers nothing and performs no I/O;
-- M.setup() runs octo's setup and creates the user commands.
---@module 'dev.octo'

local M = {}

local api = vim.api

---Merge methods octo accepts for default_merge_method / merge_pr.
local MERGE_METHODS = { merge = true, rebase = true, squash = true }

---Pickers octo accepts; diver's picker of record is fzf-lua.
local PICKERS = { default = true, ['fzf-lua'] = true, snacks = true, telescope = true }

---Merge-class octo actions in a pull-request buffer. Every one of these
---can merge (or queue a merge of) the PR, so every one loses its
---one-keystroke mapping; see the governance note at the top of the file.
---Kept alphabetical; :OctoMerge is the deliberate route for all of them.
local MERGE_ACTIONS = {
    'merge_pr',
    'merge_pr_queue',
    'merge_pr_stack',
    'rebase_and_merge_pr',
    'rebase_and_merge_queue',
    'squash_and_merge_pr',
    'squash_and_merge_queue',
}

---@class dev.octo.Config
---@field confirm_merge boolean Ask before any merge; must stay true (D-1304).
---@field delete_branch_on_merge boolean Delete the head branch after a merge.
---@field gh_cmd string The gh CLI octo shells out to.
---@field merge_method string Default merge method: merge | rebase | squash.
---@field picker string Octo picker: diver's is fzf-lua.

---Default configuration. Keys stay in alphabetical order.
---@type dev.octo.Config
M.default_config = {
    confirm_merge = true,
    delete_branch_on_merge = false,
    gh_cmd = 'gh',
    merge_method = 'merge',
    picker = 'fzf-lua',
}

---Live configuration. Rebuilt from M.default_config on every setup().
---@type dev.octo.Config
M.config = vim.deepcopy(M.default_config)

local setup_done = false

---Type-check one config option. Programmer errors raise, in the house
---pattern (mirrors dev.git): a bad octo config must fail loudly at
---startup, never degrade silently.
---@param name string Option name for the error message.
---@param value any Value to check.
---@param expected string Expected type() string.
local function check_type(name, value, expected)
    if type(value) ~= expected then
        error(('dev.octo: config option %s must be a %s, got %s'):format(name, expected, type(value)), 2)
    end
end

---Merge user config over the defaults and validate the result.
---@param config? table User overrides, same shape as M.default_config.
---@return dev.octo.Config merged The validated, merged configuration.
function M.setup_config(config)
    if config ~= nil then
        check_type('config', config, 'table')
    end
    local merged = vim.tbl_deep_extend('force', vim.deepcopy(M.default_config), config or {})
    check_type('confirm_merge', merged.confirm_merge, 'boolean')
    if merged.confirm_merge ~= true then
        error('dev.octo: confirm_merge must stay true; a silent merge is a D-1304 violation', 2)
    end
    check_type('delete_branch_on_merge', merged.delete_branch_on_merge, 'boolean')
    check_type('gh_cmd', merged.gh_cmd, 'string')
    check_type('merge_method', merged.merge_method, 'string')
    check_type('picker', merged.picker, 'string')
    if not MERGE_METHODS[merged.merge_method] then
        error(('dev.octo: merge_method must be merge, rebase or squash, got %q'):format(merged.merge_method), 2)
    end
    if not PICKERS[merged.picker] then
        error(('dev.octo: picker must be default, fzf-lua, snacks or telescope, got %q'):format(merged.picker), 2)
    end
    return merged
end

---Build the configuration table handed to require('octo').setup. Pure:
---no I/O, no octo require, so the test suite can inspect the exact
---surface (picker, merge governance) without octo installed.
---@return table octo_config
function M.octo_config()
    local pull_request = {}
    for _, action in ipairs(MERGE_ACTIONS) do
        pull_request[action] = {
            desc = 'disabled: merge via :OctoMerge (D-1304 confirmation)',
            lhs = '',
        }
    end
    return {
        default_delete_branch = M.config.delete_branch_on_merge,
        default_merge_method = M.config.merge_method,
        default_remote = { 'upstream', 'origin' },
        enable_builtin = true,
        gh_cmd = M.config.gh_cmd,
        mappings = { pull_request = pull_request },
        picker = M.config.picker,
        picker_config = {
            mappings = {
                -- The fzf-lua picker binds no merge action at the pinned
                -- octo revision; blanked anyway so no picker switch can
                -- reintroduce a silent one-keystroke merge.
                merge_pr = { desc = 'disabled: merge via :OctoMerge (D-1304 confirmation)', lhs = '' },
            },
            use_emojis = true,
        },
        timeout = 5000,
        ui = { use_signcolumn = true },
    }
end

---The guarded merge: the only merge route in diver. Confirms with the
---Owner (default answer Cancel) and only then calls octo's merge. Run
---interactively from a pull-request buffer; never from a script.
---@param opts? table Optional { method = string, queue = boolean }.
---@return boolean merged True only when octo's merge was invoked.
function M.merge(opts)
    opts = opts or {}
    local method = opts.method or M.config.merge_method
    if not MERGE_METHODS[method] then
        vim.notify(('dev.octo: unknown merge method %q'):format(tostring(method)), vim.log.levels.ERROR)
        return false
    end
    local ok, commands = pcall(require, 'octo.commands')
    if not ok then
        vim.notify('dev.octo: octo is unavailable; merge not attempted', vim.log.levels.WARN)
        return false
    end
    local buffer = require('octo.utils').get_current_buffer()
    if buffer == nil or not buffer:isPullRequest() then
        vim.notify('dev.octo: :OctoMerge needs a pull-request buffer', vim.log.levels.WARN)
        return false
    end
    local node = buffer:pullRequest()
    local label = ('%s#%s'):format(node.baseRepository.nameWithOwner, buffer.number)
    if M.config.confirm_merge then
        local question = ('Merge %s (%s%s)? In-editor merges are D-1304 Owner acts.'):format(
            label,
            method,
            opts.queue and ', add to merge queue' or ''
        )
        if vim.fn.confirm(question, '&Merge\n&Cancel', 2) ~= 1 then
            vim.notify('dev.octo: merge cancelled', vim.log.levels.INFO)
            return false
        end
    end
    if opts.queue then
        commands.merge_pr(method, 'queue')
    else
        commands.merge_pr(method)
    end
    return true
end

---Register :OctoMerge and the <leader>o* browse keymaps. Browse actions
---are read-only lists; writes stay on octo's own buffer mappings and on
---the guarded :OctoMerge above.
local function register_surface()
    api.nvim_create_user_command('OctoMerge', function(cmd_opts)
        local queue = false
        local method = nil
        for _, arg in ipairs(cmd_opts.fargs) do
            if arg == 'queue' then
                queue = true
            else
                method = arg
            end
        end
        M.merge({ method = method, queue = queue })
    end, {
        complete = function()
            return { 'merge', 'queue', 'rebase', 'squash' }
        end,
        desc = 'Merge the current PR via octo, with D-1304 confirmation',
        nargs = '*',
    })
    local browse = {
        { cmd = 'Octo issue list', desc = 'Octo: list issues', lhs = '<leader>oi' },
        { cmd = 'Octo notification list', desc = 'Octo: list notifications', lhs = '<leader>on' },
        { cmd = 'Octo pr list', desc = 'Octo: list pull requests', lhs = '<leader>op' },
        { cmd = 'Octo repo list', desc = 'Octo: list repositories', lhs = '<leader>or' },
        { cmd = 'Octo search', desc = 'Octo: search GitHub', lhs = '<leader>os' },
    }
    for _, entry in ipairs(browse) do
        vim.keymap.set('n', entry.lhs, function()
            vim.cmd(entry.cmd)
        end, { desc = entry.desc })
    end
end

---Wire octo up: validate config, check for the gh CLI, run octo's own
---setup with diver's configuration, register diver's surface. A missing
---gh reports octo "unavailable" and returns without raising, in the
---dev-module pattern; a malformed config raises from setup_config.
---@param config? table User overrides, same shape as M.default_config.
function M.setup(config)
    if setup_done then
        return
    end
    M.config = M.setup_config(config)
    if vim.fn.executable(M.config.gh_cmd) == 0 then
        vim.notify('dev.octo: gh CLI unavailable; octo not loaded', vim.log.levels.WARN)
        return
    end
    local ok, octo = pcall(require, 'octo')
    if not ok then
        vim.notify('dev.octo: octo.nvim unavailable; octo not loaded', vim.log.levels.WARN)
        return
    end
    octo.setup(M.octo_config())
    register_surface()
    setup_done = true
end

return M
