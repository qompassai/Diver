-- tests/dev/octo.lua
-- Balanced suite for the dev/octo module: exactly half adversarial and
-- half validation (8 checks each, 16 total). Run from the repo root with
-- the FULL config (never -u NONE, never --clean):
--   nvim --headless -i NONE -u <repo>/init.lua -l tests/dev/octo.lua
-- Exit 0 when every check behaves, 1 otherwise. Report goes to
-- $OCTO_REPORT (default /tmp/octo_report.txt).
-- The pure surface (setup_config / octo_config / the guarded merge's
-- refusal paths) is exercised directly; no GitHub write is attempted.
local report_path = os.getenv('OCTO_REPORT') or '/tmp/octo_report.txt'
local log_lines = {}
local function emit(line)
    log_lines[#log_lines + 1] = line
end
local adv_passed, adv_failed = 0, 0
local val_passed, val_failed = 0, 0
local function adv_check(cond, msg)
    if cond then
        adv_passed = adv_passed + 1
        emit('ok [A] - ' .. msg)
    else
        adv_failed = adv_failed + 1
        emit('NOT OK [A] - ' .. msg)
    end
end
local function val_check(cond, msg)
    if cond then
        val_passed = val_passed + 1
        emit('ok [V] - ' .. msg)
    else
        val_failed = val_failed + 1
        emit('NOT OK [V] - ' .. msg)
    end
end

local octo = require('dev.octo')

local MERGE_ACTIONS = {
    'merge_pr',
    'merge_pr_queue',
    'merge_pr_stack',
    'rebase_and_merge_pr',
    'rebase_and_merge_queue',
    'squash_and_merge_pr',
    'squash_and_merge_queue',
}

-- ---- validation -------------------------------------------------------
local defaults = octo.setup_config({})
val_check(defaults.picker == 'fzf-lua', 'default picker is fzf-lua (diver picker of record)')
val_check(
    defaults.merge_method == 'merge' and defaults.confirm_merge == true,
    'defaults: merge method merge, confirmation on'
)
val_check(octo.setup_config({ merge_method = 'squash' }).merge_method == 'squash', 'valid merge_method override accepted')

local built = octo.octo_config()
val_check(built.picker == 'fzf-lua' and built.gh_cmd == 'gh', 'octo_config carries picker and gh_cmd')
val_check(
    built.default_merge_method == 'merge' and built.default_delete_branch == false,
    'octo_config merge defaults: merge, keep branch'
)
local all_blank = true
for _, action in ipairs(MERGE_ACTIONS) do
    local entry = built.mappings.pull_request[action]
    if entry == nil or entry.lhs ~= '' then
        all_blank = false
    end
end
val_check(all_blank, 'all seven merge-class PR mappings are blanked (D-1304)')
val_check(built.picker_config.mappings.merge_pr.lhs == '', 'picker merge_pr mapping is blanked (D-1304)')
val_check(
    built.mappings.issue == nil and built.mappings.review_thread == nil and built.mappings.submit_win == nil,
    'non-merge surfaces untouched: issue/review/submit mappings stay octo defaults (full surface)'
)

-- ---- adversarial ------------------------------------------------------
local function raises(fn)
    local ok = pcall(fn)
    return not ok
end
adv_check(raises(function()
    octo.setup_config({ picker = 'bogus-picker' })
end), 'unknown picker value raises')
adv_check(raises(function()
    octo.setup_config({ merge_method = 'fastforward' })
end), 'unknown merge_method raises')
adv_check(raises(function()
    octo.setup_config({ confirm_merge = false })
end), 'confirm_merge = false raises (silent merge is a D-1304 violation)')
adv_check(raises(function()
    octo.setup_config({ confirm_merge = 'yes' })
end), 'non-boolean confirm_merge raises')
adv_check(raises(function()
    octo.setup_config('not-a-table')
end), 'non-table config raises')
adv_check(octo.merge({ method = 'bogus' }) == false, 'merge with unknown method refused, nothing invoked')
adv_check(octo.merge({}) == false, 'merge outside a pull-request buffer refused, nothing invoked')
-- A config table smuggling octo mappings past the module must not reopen
-- a silent merge key: octo_config() builds its mappings itself.
octo.setup_config({ mappings = { pull_request = { merge_pr = { lhs = '<localleader>pm' } } } })
local rebuilt = octo.octo_config()
adv_check(rebuilt.mappings.pull_request.merge_pr.lhs == '', 'smuggled mappings override cannot re-enable a merge key')

-- ---- report -----------------------------------------------------------
emit(('validation: %d passed, %d failed'):format(val_passed, val_failed))
emit(('adversarial: %d passed, %d failed'):format(adv_passed, adv_failed))
local fh = io.open(report_path, 'w')
if fh then
    fh:write(table.concat(log_lines, '\n') .. '\n')
    fh:close()
end
print(table.concat(log_lines, '\n'))
os.exit((val_failed == 0 and adv_failed == 0) and 0 or 1)
