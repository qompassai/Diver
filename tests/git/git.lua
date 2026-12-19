-- tests/git/git.lua
-- Balanced suite for the git + git-xet module: exactly half adversarial
-- and half validation (8 checks each, 16 total). Run from the repo root
-- with the FULL config (never -u NONE, never --clean):
--   nvim --headless -i NONE -u <checkout>/init.lua -l tests/git/git.lua
-- Exit 0 when every check behaves, 1 otherwise. Report goes to
-- $GIT_REPORT (default /tmp/git_report.txt).
-- Host expectations are derived at run time, never hard-coded: the
-- checks() verdicts are asserted against a probe of the PATH this
-- process actually sees, and repo_root() is asserted against the
-- checkout containing this file. The suite passes on a host with
-- pass/git-xet installed and under a bare PATH shim alike.
local report_path = os.getenv('GIT_REPORT') or '/tmp/git_report.txt'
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
local xet = git.xet

-- The COMPLETE set of commands dev.git's setup() registers. This list
-- is the contract: the exact-set validation check below fails if
-- setup() registers anything in the git namespace that is not listed
-- here, so a registration can no longer drift ahead of the list (and
-- of the review that puts it here) the way F3's phantoms did.
local EXPECTED_COMMANDS = {
	'Gcommit',
	'Ge',
	'GitBlame',
	'GitDocs',
	'GitHubIssues',
	'GitHubMerge',
	'GitHubNotifications',
	'GitHubPRs',
	'GitHubRepos',
	'GitHubSearch',
	'GitLog',
	'GitUpdateCheck',
	'GitValidate',
	'GitXetInstall',
	'GitXetStatus',
	'GitXetTrack',
	'Gpull',
	'Gpush',
}

-- Retired 2026-12-18 (trim review F3, Owner ruling): setup() used to
-- register these eight commands with callbacks into the six methods
-- below, which were never defined anywhere -- every invocation
-- errored. The Owner retired the surface rather than implement it;
-- pinned here so the suite fails if any of it reappears. Record:
-- TODO.md, 'Retired: the 8 phantom git commands'.
local RETIRED_COMMANDS = {
	'GitConflictNext',
	'GitConflictOurs',
	'GitConflictTheirs',
	'GitHunkNext',
	'GitHunkPrev',
	'GitHunkReset',
	'GitHunkStage',
	'GitPermalink',
}
local RETIRED_METHODS = {
	'conflict_next',
	'conflict_resolve',
	'hunk_nav',
	'hunk_reset',
	'hunk_stage',
	'permalink_copy',
}

local function user_commands()
	return vim.api.nvim_get_commands({})
end

local function check_by_name(checks, name)
	for _, check in ipairs(checks) do
		if check.name == name then
			return check
		end
	end
	return nil
end

local function compare_versions(a, b)
	local parts_a = vim.split(a, '.', { plain = true })
	local parts_b = vim.split(b, '.', { plain = true })
	for index = 1, math.max(#parts_a, #parts_b) do
		local num_a = tonumber(parts_a[index]) or 0
		local num_b = tonumber(parts_b[index]) or 0
		if num_a ~= num_b then
			return num_a < num_b and -1 or 1
		end
	end
	return 0
end

---Predict one tool's git.Check status from this host alone, following
---the contract lua/dev/git.lua documents for utils.toolmgr: absent
---from PATH -> 'unavailable'; present but with an unreadable version
---or one below the configured minimum -> 'below minimum'; otherwise
---'ok'. Re-derived from primitives on purpose: importing the module's
---own probe would let a module regression move the expectation too.
local function host_status(name, version_argv, min_version)
	if vim.fn.executable(name) ~= 1 then
		return 'unavailable'
	end
	local argv = version_argv or { name, '--version' }
	local ran_ok, ran = pcall(function()
		return vim.system(argv, { text = true }):wait()
	end)
	local version = nil
	if ran_ok and ran ~= nil then
		version = (ran.stdout or ''):sub(1, 4096):match('%d+%.%d+%.?%d*')
	end
	if version == nil then
		return 'below minimum'
	end
	if min_version == nil or compare_versions(version, min_version) >= 0 then
		return 'ok'
	end
	return 'below minimum'
end

---Predict the 'repo' check's status for the current directory, the
---same way the module derives it: a git toplevel here means 'ok'.
local function repo_status_here()
	local ran_ok, ran = pcall(function()
		return vim.system({ 'git', 'rev-parse', '--show-toplevel' }, { text = true }):wait()
	end)
	if ran_ok and ran ~= nil and ran.code == 0 and vim.trim(ran.stdout or '') ~= '' then
		return 'ok'
	end
	return 'unavailable'
end

-- Validation ------------------------------------------------------------
do
	local commands = user_commands()
	local all_present = true
	for _, name in ipairs(EXPECTED_COMMANDS) do
		if commands[name] == nil then
			all_present = false
		end
	end
	val_check(all_present, 'all 18 commands registered by setup()')
end

do
	local twice_ok = pcall(git.setup) and pcall(git.setup)
	local commands = user_commands()
	local count = 0
	for _, name in ipairs(EXPECTED_COMMANDS) do
		if commands[name] ~= nil then
			count = count + 1
		end
	end
	val_check(twice_ok and count == 18, 'setup() is idempotent: twice without error, still exactly the 18 commands')
end

do
	-- Exact-set arm of the EXPECTED_COMMANDS contract: every command in
	-- this module's namespace (Git* plus the four G* shorthands) that
	-- exists after setup() must be listed above. A future registration
	-- that is not deliberately added to the list fails here, which is
	-- the census step whose absence let F3 survive.
	git.setup()
	local commands = user_commands()
	local listed = {}
	for _, name in ipairs(EXPECTED_COMMANDS) do
		listed[name] = true
	end
	local shorthand = { Gcommit = true, Ge = true, Gpull = true, Gpush = true }
	local unlisted = {}
	for name, _ in pairs(commands) do
		if (name:sub(1, 3) == 'Git' or shorthand[name] == true) and listed[name] ~= true then
			unlisted[#unlisted + 1] = name
		end
	end
	table.sort(unlisted)
	val_check(
		#unlisted == 0,
		'no unlisted command in the git namespace (unlisted: ' .. table.concat(unlisted, ', ') .. ')'
	)
end

do
	git.setup()
	local explicit = true
	for key, _ in pairs(git.default_config) do
		if git.config[key] == nil then
			explicit = false
		end
	end
	git.setup({ log_lines_max = 50 })
	local override_ok = git.config.log_lines_max == 50
	git.setup(nil)
	local restored = git.config.log_lines_max == 200
	local defaults_intact = git.default_config.log_lines_max == 200
	val_check(
		explicit and override_ok and restored and defaults_intact,
		'config fully explicit; overrides apply, nil restores defaults, default_config never mutated'
	)
end

do
	local checks = git.checks()
	local cfg = git.config
	local expected = {
		git = host_status('git', nil, cfg.git_version_min),
		repo = repo_status_here(),
		gpg = host_status('gpg', nil, nil),
		pass = host_status('pass', nil, nil),
		['git-lfs'] = host_status('git-lfs', nil, cfg.lfs_version_min),
		['git-xet'] = host_status('git-xet', { 'git', 'xet', '--version' }, cfg.xet_version_min),
	}
	local parts = {}
	local host_ok = true
	for _, name in ipairs({ 'git', 'repo', 'gpg', 'pass', 'git-lfs', 'git-xet' }) do
		local check = check_by_name(checks, name)
		if check == nil or check.status ~= expected[name] then
			host_ok = false
		end
		parts[#parts + 1] = name .. '=' .. expected[name]
	end
	-- Adversarial arm: a fake pass that exists on PATH but errors on
	-- --version is present-but-unreadable, which the module's contract
	-- classifies 'below minimum' -- never 'ok', never 'unavailable'.
	-- PATH is restored before the verdict is read, and the restored
	-- verdict must match the host probe again (the arm must not leak).
	local fake_ok = false
	local fakebin = vim.fn.tempname()
	if vim.fn.mkdir(fakebin, 'p') == 1 then
		local fake = io.open(fakebin .. '/pass', 'w')
		if fake ~= nil then
			fake:write('#!/bin/sh\necho fake-pass-refuses >&2\nexit 1\n')
			fake:close()
			vim.fn.setfperm(fakebin .. '/pass', 'rwxr-xr-x')
			local real_path = vim.env.PATH
			vim.env.PATH = fakebin .. ':' .. real_path
			local ran_ok, under_fake = pcall(git.checks)
			vim.env.PATH = real_path
			if ran_ok then
				local fake_pass = check_by_name(under_fake, 'pass')
				local restored_pass = check_by_name(git.checks(), 'pass')
				fake_ok = fake_pass ~= nil
					and fake_pass.status == 'below minimum'
					and restored_pass ~= nil
					and restored_pass.status == expected.pass
			end
		end
		vim.fn.delete(fakebin, 'rf')
	end
	val_check(
		host_ok and fake_ok,
		'checks() matches the host probe ('
			.. table.concat(parts, ', ')
			.. '); a fake pass on PATH classifies below minimum'
	)
end

do
	local diff = table.concat({
		'diff --git a/f.lua b/f.lua',
		'@@ -2,0 +2 @@',
		'+added',
		'@@ -5 +5,2 @@',
		'-b',
		'+c',
		'+d',
		'@@ -10,2 +12,0 @@',
		'-old1',
		'-old2',
		'',
	}, '\n')
	local signs = git.parse_signs(diff)
	local expected = {
		{ lnum = 2, kind = 'add' },
		{ lnum = 5, kind = 'change' },
		{ lnum = 6, kind = 'change' },
		{ lnum = 12, kind = 'delete' },
	}
	local exact = #signs == #expected
	if exact then
		for index, sign in ipairs(signs) do
			if sign.lnum ~= expected[index].lnum or sign.kind ~= expected[index].kind then
				exact = false
			end
		end
	end
	val_check(exact, 'parse_signs maps add/change/delete hunks to exact signs')
end

val_check(
	xet.transfer_for_remote('git@huggingface.co:user/model.git') == 'xet'
		and xet.transfer_for_remote('https://huggingface.co/user/model') == 'xet'
		and xet.transfer_for_remote('git@github.com:qompassai/diver.git') == 'basic'
		and xet.transfer_for_remote('https://github.com/qompassai/diver.git') == 'basic',
	"transfer_for_remote: HF Hub negotiates 'xet', plain GitHub falls back to 'basic'"
)

do
	-- Anchor on this file, not on a name: the suite lives at
	-- <root>/tests/git/git.lua, so repo_root() must return exactly
	-- the checkout containing this file, whatever it is called.
	local source = debug.getinfo(1, 'S').source:gsub('^@', '')
	local suite_root = vim.fn.fnamemodify(source, ':p:h:h:h')
	local root, root_err = git.repo_root()
	val_check(
		git.in_repo()
			and root ~= nil
			and root_err == nil
			and vim.fn.resolve(root) == vim.fn.resolve(suite_root)
			and vim.fn.filereadable(root .. '/tests/git/git.lua') == 1,
		'in_repo()/repo_root() detect the work tree containing this suite'
	)
end

-- Adversarial -----------------------------------------------------------
adv_check(
	not pcall(git.setup, 'nope') and not pcall(git.setup, { log_lines_max = 'many' }),
	'setup() rejects a non-table config and a mistyped option'
)

do
	-- F3 regression pin: the retired phantom surface stays retired.
	-- The commands are gone and the methods they called were never
	-- defined; if either half reappears, this fails.
	git.setup()
	local commands = user_commands()
	local surface_gone = true
	for _, name in ipairs(RETIRED_COMMANDS) do
		if commands[name] ~= nil then
			surface_gone = false
		end
	end
	for _, name in ipairs(RETIRED_METHODS) do
		if git[name] ~= nil then
			surface_gone = false
		end
	end
	adv_check(surface_gone, 'retired phantom commands and their undefined methods stay absent (F3)')
end

do
	local ok, signs = pcall(git.parse_signs, 'not a diff\n@@@ broken\n@@ -x +y @@')
	adv_check(ok and type(signs) == 'table' and #signs == 0, 'parse_signs on garbage returns empty, never throws')
end

adv_check(
	xet.transfer_for_remote(nil) == 'basic' and xet.transfer_for_remote('') == 'basic',
	"transfer_for_remote degrades to 'basic' on nil/empty input"
)

do
	local ok, err = git.commit('', {})
	adv_check(
		not ok and type(err) == 'string' and err:find('empty') ~= nil,
		'commit() refuses an empty message before spawning'
	)
end

do
	local ok, err = git.push({ cwd = '/tmp' })
	adv_check(not ok and type(err) == 'string', 'push() refuses outside a git repo with a clear reason')
end

do
	local ok, err = xet.track_pattern('', {})
	adv_check(
		not ok and type(err) == 'string' and err:find('non%-empty') ~= nil,
		'track_pattern() rejects an empty pattern'
	)
end

do
	local function cancelled_select(_, _, _on_choice)
		-- never calls back: simulates the user dismissing the dialog
	end
	local ok_install = pcall(xet.install, cancelled_select)
	local ok_track = pcall(xet.track, cancelled_select)
	adv_check(ok_install and ok_track, 'install()/track() survive a cancelled picker without side effects')
end

emit(string.format('adversarial: %d passed, %d failed', adv_passed, adv_failed))
emit(string.format('validation: %d passed, %d failed', val_passed, val_failed))
local f = io.open(report_path, 'w')
assert(f ~= nil, 'cannot open report path ' .. report_path)
f:write(table.concat(log_lines, '\n') .. '\n')
f:close()
os.exit((adv_failed == 0 and val_failed == 0) and 0 or 1)
