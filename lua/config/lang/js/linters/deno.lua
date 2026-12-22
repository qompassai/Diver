-- /qompassai/Diver/lua/config/lang/js/linters/deno.lua
-- Qompass AI Diver Native Deno Linter
---@module 'config.lang.js.linters.deno'
---@source https://github.com/denoland/deno
---
--- ELI5: Deno is a JavaScript/TypeScript runtime that ships its own linter.
--- `deno lint --json <file>` checks one file on disk and answers in JSON
--- with two lists: `diagnostics` (lint findings, shown as warnings) and
--- `errors` (things that stopped the check, shown as errors). Positions
--- are 1-based lines with 0-based columns, verified against the real tool.
--- It cannot read from stdin, so write the buffer first.
---
--- The run is scoped to the current file (`append_fname`), and the parser
--- drops any item that names a different file, so one file's findings can
--- never land on another file's buffer. Items that name no file are kept:
--- operational errors must not vanish.
---
--- The linter activates only inside a Deno project — a deno.json or
--- deno.jsonc ancestor, the same gate lsp/deno_ls.lua applies; filetype
--- alone must never activate Deno. The framework never reads the spec's
--- `condition` field (registered adapter-local in lua/linters/init.lua),
--- so the `cmd` resolver enforces the gate: outside a Deno project it
--- returns no executable candidates and the runner skips the run.
---

local api = vim.api
local diagnostic = vim.diagnostic
local fs = vim.fs

local ERROR = diagnostic.severity.ERROR
local WARN = diagnostic.severity.WARN

local DIAGNOSTICS_MAX = 4096
local MESSAGE_LENGTH_MAX = 16 * 1024
local OUTPUT_BYTES_MAX = 16 * 1024 * 1024
local TIMEOUT_MS = 60000

local floor = math.floor
local fnamemodify = vim.fn.fnamemodify
local max = math.max
local type = type

local SOURCE = 'deno'

---@class DenoPosition
---@field line? integer 1-based line.
---@field col? integer 0-based column.

---@class DenoDiagnostic
---@field code? string Rule code such as `no-unused-vars`.
---@field file_path? string Absolute path; the `errors` group uses this key.
---@field filename? string `file://` URI; the `diagnostics` group uses this key.
---@field hint? string Extra advice shown after the message.
---@field message? string Human-readable description.
---@field range? { start?: DenoPosition, end?: DenoPosition }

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

---@param context LintContext
---@return string
local function cwd(context)
    assert(context.root ~= '')

    return fs.normalize(context.root)
end

---@param context LintContext
---@return boolean
local function applicable(context)
    if type(context.filename) ~= 'string' or context.filename == '' then
        return false
    end

    return fs.root(context.filename, {
        'deno.json',
        'deno.jsonc',
    }) ~= nil
end

---@param context LintContext
---@return string|string[]
local function cmd(context)
    if not applicable(context) then
        -- No candidates: the runner resolves no executable and skips the
        -- run before any process starts (silently for automatic runs).
        return {}
    end

    return 'deno'
end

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

---@param position any
---@return integer row 0-based line.
---@return integer column 0-based column.
local function parse_position(position)
    local row = 0
    local column = 0

    if type(position) == 'table' then
        -- Deno reports 1-based lines and 0-based columns.
        row = integer_in_range(position.line, 1, 2147483647) or 1
        row = row - 1
        column = integer_in_range(position.col, 0, 2147483647) or 0
    end

    return row, column
end

---@param item DenoDiagnostic
---@param severity integer
---@return vim.Diagnostic.Set?
local function diagnostic_from_item(item, severity)
    if type(item) ~= 'table' then
        return nil
    end

    local message = clean_message(item.message)
    if message == nil then
        return nil
    end

    local hint = clean_message(item.hint)
    if hint ~= nil then
        message = message .. ' Hint: ' .. hint
    end

    local range = item.range
    local start_row, start_column = parse_position(type(range) == 'table' and range.start or nil)
    local end_row, end_column = parse_position(type(range) == 'table' and range['end'] or nil)

    if end_row < start_row or (end_row == start_row and end_column < start_column) then
        end_row = start_row
        end_column = start_column
    end

    local code = type(item.code) == 'string' and item.code ~= '' and item.code or nil

    return {
        code = code,
        col = start_column,
        end_col = max(end_column, start_column),
        end_lnum = end_row,
        lnum = start_row,
        message = message,
        severity = severity,
        source = SOURCE,
    }
end

---@param value any
---@param root string?
---@return string?
local function normalize_filename(value, root)
    if type(value) ~= 'string' or value == '' then
        return nil
    end

    local path = value

    -- Deno names diagnostics by `file://` URI and errors by plain path.
    if path:sub(1, 7) == 'file://' then
        path = path:sub(8)
    end

    if path:sub(1, 1) ~= '/' then
        if type(root) == 'string' and root ~= '' then
            path = fs.joinpath(root, path)
        else
            path = fnamemodify(path, ':p')
        end
    end

    return fs.normalize(path)
end

---@param item DenoDiagnostic
---@param target string?
---@param root string?
---@return boolean
local function item_matches(item, target, root)
    if target == nil or type(item) ~= 'table' then
        return true
    end

    local filename = normalize_filename(item.filename, root) or normalize_filename(item.file_path, root)

    -- An item that names no file is an operational error; keep it.
    if filename == nil then
        return true
    end

    return filename == target
end

---@param decoded table
---@param key string
---@param severity integer
---@param diagnostics vim.Diagnostic.Set[]
---@param target string?
---@param root string?
local function append_group(decoded, key, severity, diagnostics, target, root)
    local group = decoded[key]
    if not vim.islist(group) then
        return
    end

    for _, item in ipairs(group) do
        if #diagnostics >= DIAGNOSTICS_MAX then
            break
        end

        if item_matches(item, target, root) then
            local diagnostic_item = diagnostic_from_item(item, severity)
            if diagnostic_item ~= nil then
                diagnostics[#diagnostics + 1] = diagnostic_item
            end
        end
    end
end

---@param context LintContext|integer
---@return string? target Normalized filename of the linted buffer.
---@return string? root Project root, for resolving relative item filenames.
local function target_for(context)
    if type(context) == 'table' then
        local root = type(context.root) == 'string' and context.root ~= '' and context.root or nil

        return normalize_filename(context.filename, root), root
    end

    if type(context) == 'number' then
        return normalize_filename(api.nvim_buf_get_name(context), nil), nil
    end

    return nil, nil
end

---@param output string
---@param context LintContext|integer
---@return vim.Diagnostic.Set[]
local function parse(output, context)
    ---@type vim.Diagnostic.Set[]
    local diagnostics = {}

    if output == '' then
        return diagnostics
    end

    assert(#output <= OUTPUT_BYTES_MAX, 'deno output exceeded maximum size')

    local ok, decoded = pcall(vim.json.decode, output)
    if not ok or type(decoded) ~= 'table' then
        return diagnostics
    end

    local target, root = target_for(context)

    append_group(decoded, 'diagnostics', WARN, diagnostics, target, root)
    append_group(decoded, 'errors', ERROR, diagnostics, target, root)

    assert(#diagnostics <= DIAGNOSTICS_MAX)

    return diagnostics
end

return ---@type Linter
{
    append_fname = true,
    -- Machine-readable output; the default human format is not parsed.
    args = { 'lint', '--json' },
    automatic = true,
    cmd = cmd,
    condition = applicable,
    cwd = cwd,
    ignore_exitcode = true,
    parser = parse,
    root_markers = {
        'deno.json',
        'deno.jsonc',
        '.git',
    },
    -- Reads the file from disk, so the runner refuses unsaved buffers.
    stdin = false,
    stream = 'stdout',
    timeout = TIMEOUT_MS,
}
