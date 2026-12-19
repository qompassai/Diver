-- tests/dev/git_github.lua
-- Balanced suite for the GitHub fold in dev/git (M.github), successor
-- to tests/dev/octo.lua: exactly half adversarial and half validation
-- (8 checks each, 16 total). Run from the repo root with the FULL
-- config (never -u NONE, never --clean):
--   nvim --headless -i NONE -u <repo>/init.lua -l tests/dev/git_github.lua
-- Exit 0 when every check behaves, 1 otherwise. Report goes to
-- $GIT_GITHUB_REPORT (default /tmp/git_github_report.txt).
-- The pure surface (setup_config / entry formatters / the guarded
-- merge's refusal paths) is exercised directly; no GitHub write is
-- attempted: the merge refusal paths stop before any merge call, and
-- headless vim.fn.confirm answers Cancel in any case.
local report_path = os.getenv('GIT_GITHUB_REPORT') or '/tmp/git_github_report.txt'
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

local git = require('dev.git')
local github = git.github

-- ---- validation -------------------------------------------------------
local defaults = git.setup_config({})
val_check(
	defaults.github_merge_method == 'merge' and defaults.github_confirm_merge == true,
	'defaults: merge method merge, confirmation on (D-1304)'
)
val_check(
	git.setup_config({ github_merge_method = 'squash' }).github_merge_method == 'squash',
	'valid github_merge_method override accepted'
)
val_check(
	type(github) == 'table' and type(github.merge) == 'function' and type(github.fetch_issues) == 'function',
	'github submodule exported with merge + fetch surface'
)

local issue = github.issue_entries({
	{
		number = 7,
		title = 'Fix the thing',
		state = 'OPEN',
		author = { login = 'PhaedrusFlow' },
		url = 'https://example.invalid/i/7',
	},
})
val_check(
	#issue == 1 and issue[1].label:find('#7', 1, true) ~= nil and issue[1].value == 'https://example.invalid/i/7',
	'issue entries: label carries number/title, value is the URL'
)

local pr = github.pr_entries({
	{
		number = 3,
		title = 'Add stuff',
		state = 'OPEN',
		headRefName = 'feat',
		baseRefName = 'main',
		isDraft = true,
		author = { login = 'PhaedrusFlow' },
		url = 'https://example.invalid/p/3',
	},
})
val_check(
	#pr == 1 and pr[1].label:find('[draft]', 1, true) ~= nil and pr[1].label:find('feat -> main', 1, true) ~= nil,
	'PR entries: draft marked, head -> base shown'
)

local repo = github.repo_entries({
	{ nameWithOwner = 'qompassai/Diver', description = 'Editor', isPrivate = true, url = 'https://example.invalid/r' },
})
val_check(
	#repo == 1 and repo[1].label:find('[private]', 1, true) ~= nil and repo[1].value == 'https://example.invalid/r',
	'repo entries: private marked, value is the URL'
)

local notif = github.notification_lines({
	{
		unread = true,
		reason = 'mention',
		subject = { title = 'Ping', type = 'Issue' },
		repository = { full_name = 'qompassai/Diver' },
	},
})
val_check(
	#notif == 1 and notif[1]:find('qompassai/Diver', 1, true) ~= nil and notif[1]:find('Ping', 1, true) ~= nil,
	'notification lines carry repo and subject title'
)

local found = github.search_entries('issues', {
	{
		number = 9,
		title = 'Found it',
		state = 'open',
		repository = { nameWithOwner = 'qompassai/Diver' },
		url = 'https://example.invalid/s/9',
	},
})
val_check(
	#found == 1 and found[1].label:find('qompassai/Diver#9', 1, true) ~= nil,
	'search entries: label carries owner/repo#number'
)

-- ---- adversarial ------------------------------------------------------
local function raises(fn)
	local ok = pcall(fn)
	return not ok
end
adv_check(
	raises(function()
		git.setup_config({ github_confirm_merge = false })
	end),
	'github_confirm_merge = false raises (silent merge is a D-1304 violation)'
)
adv_check(
	raises(function()
		git.setup_config({ github_confirm_merge = 'yes' })
	end),
	'non-boolean github_confirm_merge raises'
)
adv_check(
	raises(function()
		git.setup_config({ github_merge_method = 'fastforward' })
	end),
	'unknown github_merge_method raises'
)
adv_check(
	raises(function()
		git.setup_config({ github_list_limit = 'lots' })
	end),
	'non-number github_list_limit raises'
)
adv_check(github.merge({ method = 'bogus' }) == false, 'merge with unknown method refused, nothing invoked')
adv_check(
	github.merge({}) == false,
	'merge with no PR resolvable here refused (or confirm answers Cancel), nothing merged'
)
local garbage = github.issue_entries(github.parse_json_array('{"message":"not an array"}'))
adv_check(
	#garbage == 0 and #github.parse_json_array('not json') == 0,
	'garbage JSON yields empty lists, never an error'
)
local bad_kind = github.fetch_search('bogus', 'query')
local blank_query = github.fetch_search('issues', '   ')
adv_check(
	bad_kind == nil and blank_query == nil,
	'fetch_search refuses unknown kinds and blank queries before spawning'
)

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
