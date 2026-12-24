-- /qompassai/Diver/lua/config/lang/rattle/linters/rattle.lua
-- Qompass AI Diver Native Rattle Linter
---@module 'config.lang.rattle.linters.rattle'
---@source https://rattle.readthedocs.io/en/latest/guide/commands.html
---@source https://rattle.readthedocs.io/en/latest/guide/configuration.html
---
--- ELI5: Rattle is a LibCST-based Python linter (a fork of Fixit) that
--- complements Ruff: it checks modernization and policy rules Ruff does
--- not, most of them with autofixes. You hand it your file through stdin
--- (`- PATH` means "read what I pipe you, and pretend it is PATH"), and
--- with `--json` it answers a JSON array of complaints on stdout (the
--- human summary goes to stderr, which is why this adapter reads stdout
--- only). Each complaint names its rule, its message, and a span whose
--- lines are 1-based and whose columns are already 0-based, Neovim
--- style. Rattle emits no severity of its own; its language server
--- publishes rule violations as warnings, so this adapter does the
--- same, while a file Rattle cannot parse at all is an error.
---
--- Configuration model (measured against rattle 3.5.0, not assumed):
--- a Rattle config only governs files inside its own directory tree,
--- so pointing `--config` at Diver's config in this lang dir would
--- silently enable zero rules for every real project. Instead this
--- adapter defers to a project's own [tool.rattle] when one exists in
--- an ancestor pyproject.toml (Rattle's native hierarchical
--- discovery), and otherwise passes Diver's baseline enable list from
--- ../pyproject.toml -- Diver's config of record -- via `--rules`,
--- which applies the named selectors to any file. The language
--- server (lsp/rattle_ls.lua) has no `--rules` equivalent, so it runs
--- on discovery alone, exactly as the Rattle IDE guide configures it.
---
--- The baseline's second selector is Diver's own rule collection
--- (../rules/diver_rules.py, estate-authored; the first rule is
--- no-ollama-alias, rose-client law from the C5 grill). A qualified
--- selector resolves by importing its module in the rattle process,
--- so this adapter puts ../rules on the process's PYTHONPATH via
--- `env` -- unconditionally, not only on the `--rules` path, so a
--- project config that enables the same selector resolves it too.
--- The failure shape is closed: with the module unreachable, rattle
--- exits 2 on the `--rules` path (a code this adapter deliberately
--- does not accept, so the run surfaces as an error) instead of
--- silently linting without the estate rule.

local diagnostic = vim.diagnostic
local fs = vim.fs

local ERROR = diagnostic.severity.ERROR
local WARN = diagnostic.severity.WARN

local DIAGNOSTICS_MAX = 4096
local MESSAGE_LENGTH_MAX = 16 * 1024
local OUTPUT_BYTES_MAX = 4 * 1024 * 1024
local TIMEOUT_MS = 30000
local WALK_MAX = 64

local floor = math.floor
local max = math.max
local type = type

local SOURCE = 'rattle'

-- Diver's baseline enable list, mirroring `enable` in
-- ../pyproject.toml (the config of record). Keep the two in sync:
-- the pyproject is the prose, this is the form the CLI can carry
-- into projects that carry no Rattle config of their own. Entries
-- are rule selectors: a builtin collection name, or a qualified
-- selector (`module:rule-name`) naming one of Diver's own rules.
local BASELINE_SELECTORS = { 'modernization', 'diver_rules:no-ollama-alias' }

-- The directory holding Diver's own rattle rule modules
-- (../rules beside this file), named the way the selene adapter
-- names its sibling config: from the editor's config root.
local RULES_DIR = fs.joinpath(vim.fn.stdpath('config'), 'lua', 'config', 'lang', 'rattle', 'rules')

-- PYTHONPATH for the rattle process: the rules directory first, any
-- PYTHONPATH the editor itself carries after it. The core runner
-- merges `env` over the editor's environment, so naming the variable
-- here replaces it for the child; prepending by hand keeps a
-- user-set PYTHONPATH working instead of dropping it.
local pythonpath = RULES_DIR
local inherited_pythonpath = vim.env.PYTHONPATH
if type(inherited_pythonpath) == 'string' and inherited_pythonpath ~= '' then
	pythonpath = RULES_DIR .. ':' .. inherited_pythonpath
end

---@class RattlePosition
---@field line integer 1-based line number.
---@field column integer 0-based column number.

---@class RattleFinding
---@field rule? string Rule name such as `use-f-string`.
---@field message? string Human-readable description.
---@field error? string Parse failure text (mutually exclusive with rule).
---@field start? RattlePosition Start position.
---@field end? RattlePosition End position.

---@param value any
---@param minimum integer
---@param maximum integer
---@return integer?
local function integer_in_range(value, minimum, maximum)
	assert(minimum >= 0)
	assert(maximum >= minimum)

	if type(value) ~= 'number' or value ~= floor(value) then
		return nil
	end

	if value < minimum or value > maximum then
		return nil
	end

	---@cast value integer
	return value
end

---@param value any
---@return string?
local function clean_message(value)
	if type(value) ~= 'string' or value == '' then
		return nil
	end

	local message = vim.trim(value:gsub('[%z\1-\8\11-\31\127]', ' '))

	if message == '' then
		return nil
	end

	if #message > MESSAGE_LENGTH_MAX then
		message = message:sub(1, MESSAGE_LENGTH_MAX) .. '…'
	end

	return message
end

---@param finding RattleFinding
---@return vim.Diagnostic.Set?
local function diagnostic_from_error(finding)
	local message = clean_message(finding.error)
	if message == nil then
		return nil
	end

	-- Parse failures carry their position in the message text
	-- ("Syntax Error @ 1:12", 1-based line and column); fall back to
	-- the top of the file when the text does not carry one.
	local line, column = message:match('@%s*(%d+):(%d+)')
	local lnum = (line and integer_in_range(tonumber(line), 1, 2147483647) or 1) - 1
	local col = (column and integer_in_range(tonumber(column), 1, 2147483647) or 1) - 1
	local code = message:match('^([%a][%w]*):')

	return {
		lnum = lnum,
		end_lnum = lnum,
		col = col,
		end_col = col + 1,
		severity = ERROR,
		source = SOURCE,
		code = code,
		message = message,
	}
end

---@param finding RattleFinding
---@return vim.Diagnostic.Set?
local function diagnostic_from_finding(finding)
	if type(finding) ~= 'table' then
		return nil
	end

	if type(finding.error) == 'string' then
		return diagnostic_from_error(finding)
	end

	local message = clean_message(finding.message)
	local start = finding.start
	if message == nil or type(start) ~= 'table' then
		return nil
	end

	local row = integer_in_range(start.line, 1, 2147483647)
	local column = integer_in_range(start.column, 0, 2147483647)
	if row == nil or column == nil then
		return nil
	end

	local end_position = finding['end']
	local end_row = row
	local end_column = column
	if type(end_position) == 'table' then
		end_row = integer_in_range(end_position.line, 1, 2147483647) or row
		end_column = integer_in_range(end_position.column, 0, 2147483647) or column
	end
	if end_row < row or (end_row == row and end_column < column) then
		end_row = row
		end_column = column
	end

	local code = type(finding.rule) == 'string' and finding.rule or nil

	return {
		lnum = row - 1,
		end_lnum = end_row - 1,
		col = column,
		end_col = max(end_column, column),
		severity = WARN,
		source = SOURCE,
		code = code,
		message = message,
	}
end

---@param output string
---@param _ LintContext|integer
---@return vim.Diagnostic.Set[]
local function parse(output, _)
	---@type vim.Diagnostic.Set[]
	local diagnostics = {}

	if output == '' then
		return diagnostics
	end

	assert(#output <= OUTPUT_BYTES_MAX, 'rattle output exceeded maximum size')

	local ok, decoded = pcall(vim.json.decode, output)
	if not ok or type(decoded) ~= 'table' then
		return diagnostics
	end

	-- The document must be a JSON array; an object (or a scalar)
	-- decodes to a table with no first element and is not findings.
	if decoded[1] == nil and next(decoded) ~= nil then
		return diagnostics
	end

	for _, finding in ipairs(decoded) do
		if #diagnostics >= DIAGNOSTICS_MAX then
			break
		end

		local item = diagnostic_from_finding(finding)
		if item ~= nil then
			diagnostics[#diagnostics + 1] = item
		end
	end

	assert(#diagnostics <= DIAGNOSTICS_MAX)

	return diagnostics
end

---Whether any pyproject.toml in the file's ancestor chain carries a
---[tool.rattle] table. Rattle's own discovery walks the same chain;
---this only decides who governs, never what the rules are.
---@param filename string
---@return boolean
local function project_has_rattle_config(filename)
	local dir = fs.dirname(filename)
	local steps = 0
	while dir ~= nil and steps < WALK_MAX do
		steps = steps + 1
		local candidate = fs.joinpath(dir, 'pyproject.toml')
		if vim.fn.filereadable(candidate) == 1 then
			local ok, lines = pcall(vim.fn.readfile, candidate)
			if ok and type(lines) == 'table' then
				for _, line in ipairs(lines) do
					if line:match('^%s*%[tool%.rattle%]') or line:match('^%s*%[tool%.rattle%.') then
						return true
					end
				end
			end
		end
		local parent = fs.dirname(dir)
		if parent == dir then
			break
		end
		dir = parent
	end
	return false
end

---@param context LintContext
---@return string[]
local function args(context)
	assert(context.filename ~= '')

	local argv = {
		'check',
		-- JSON is machine-readable; the default format is not.
		'--json',
	}

	-- A project that configures Rattle governs itself (discovery);
	-- a project that does not gets Diver's baseline collections.
	if not project_has_rattle_config(context.filename) then
		argv[#argv + 1] = '--rules'
		argv[#argv + 1] = table.concat(BASELINE_SELECTORS, ',')
	end

	-- Read the buffer from stdin, as this path.
	argv[#argv + 1] = '-'
	argv[#argv + 1] = context.filename

	return argv
end

---@param context LintContext
---@return string
local function cwd(context)
	assert(context.root ~= '')

	return fs.normalize(context.root)
end

return ---@type Linter
{

	append_fname = false,

	args = args,
	automatic = true,

	cmd = 'rattle',

	cwd = cwd,

	-- The rules directory rides PYTHONPATH so the baseline's
	-- qualified selector (and the same selector in a project's own
	-- config) resolves in the rattle process; see the header.
	env = { PYTHONPATH = pythonpath },

	-- Rattle exits 0 when clean and 1 when it found violations (or a
	-- file could not be parsed, which still produces JSON); both are
	-- normal diagnostic-producing outcomes. Exit 2 -- invalid usage or
	-- invalid configuration -- is deliberately NOT accepted: the core
	-- runner then surfaces the run as an error instead of silently
	-- publishing no diagnostics.
	exit_codes = { 0, 1 },

	parser = parse,

	root_markers = {
		'pyproject.toml',
		'setup.py',
		'setup.cfg',
		'requirements.txt',
		'.git',
	},

	stdin = true,

	stream = 'stdout',

	timeout = TIMEOUT_MS,
}
