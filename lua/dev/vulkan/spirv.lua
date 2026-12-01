-- /qompassai/diver/lua/dev/vulkan/spirv.lua
-- Qompass AI Diver SPIR-V Inspection

--- SPIR-V inspection, in plain language.
---
--- Compiled shaders are binary SPIR-V (.spv) artefacts; this module
--- is the editor's read-only window into them. :SpvDis shows the
--- disassembly (spirv-dis) and :SpvReflect the reflection JSON
--- (spirv-cross --reflect) of the artefact for the current buffer —
--- either a .spv file itself or the compile-on-save output of the
--- shader source in the buffer (<file>.spv, the name
--- dev.vulkan.compile writes).
---
--- The inspected binary is provably the compiled one: the scratch
--- header names the artefact's path and SHA-256, the hash is taken
--- from the artefact's bytes immediately before and after the tool
--- runs (a change mid-inspection refuses instead of displaying),
--- and an artefact older than its source is refused as stale —
--- recompile first. Nothing here writes to the artefact or the
--- source; both scratch surfaces are read-only.
---
--- Highlighting is cosmetic: SPIR-V assembly is its own grammar,
--- and the disassembly scratch borrows the glsl treesitter parser
--- as the nearest available highlighting, named as such in the
--- header.
---@module 'dev.vulkan.spirv'

local api = vim.api
local fn = vim.fn
local fs = vim.fs
local uv = vim.uv

local compile = require('dev.vulkan.compile')

local M = {}

-- Bounds: disassembly/reflection of one artefact is a fast, small
-- job; output is capped well above any real shader in the tree.
local OUTPUT_BYTES_MAX = 4 * 1024 * 1024
local TOOL_TIMEOUT_MS = 15000

---@param path string
---@return integer? mtime in seconds, nil when the file is absent
local function mtime_of(path)
    local stat = uv.fs_stat(path)

    if stat == nil then
        return nil
    end

    return stat.mtime.sec
end

---@param path string
---@return string? hash, integer? size, string? error
local function hash_file(path)
    local handle, open_err = io.open(path, 'rb')

    if handle == nil then
        return nil, nil, 'cannot read ' .. path .. ': ' .. tostring(open_err)
    end

    local data = handle:read('*a')
    handle:close()

    if type(data) ~= 'string' then
        return nil, nil, 'cannot read ' .. path
    end

    return fn.sha256(data), #data, nil
end

---@param argv string[]
---@return string? output, string? error
local function run_tool(argv)
    if fn.executable(argv[1]) == 0 then
        return nil, argv[1] .. ' is not installed or not in PATH'
    end

    local ok, result = pcall(function()
        return vim.system(argv, { text = true, timeout = TOOL_TIMEOUT_MS }):wait()
    end)

    if not ok then
        return nil, 'failed to start ' .. argv[1] .. ': ' .. tostring(result)
    end

    if result.code ~= 0 then
        local stderr = type(result.stderr) == 'string' and vim.trim(result.stderr) or ''

        return nil, ('%s failed (exit %d)%s'):format(argv[1], result.code, stderr ~= '' and (': ' .. stderr) or '')
    end

    local stdout = type(result.stdout) == 'string' and result.stdout or ''

    if #stdout > OUTPUT_BYTES_MAX then
        return stdout:sub(1, OUTPUT_BYTES_MAX) .. ('\n-- [truncated at %d bytes]\n'):format(OUTPUT_BYTES_MAX), nil
    end

    return stdout, nil
end

---@param title string
---@param lines string[]
---@param filetype string
---@param language? string treesitter language to start, if any
local function show_scratch(title, lines, filetype, language)
    local bufnr = api.nvim_create_buf(false, true)

    api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
    api.nvim_set_option_value('bufhidden', 'wipe', { buf = bufnr })
    api.nvim_set_option_value('buftype', 'nofile', { buf = bufnr })
    api.nvim_set_option_value('filetype', filetype, { buf = bufnr })
    api.nvim_set_option_value('modifiable', false, { buf = bufnr })

    if language ~= nil then
        pcall(vim.treesitter.start, bufnr, language)
    end

    local width = math.min(110, math.max(60, api.nvim_get_option_value('columns', {}) - 20))
    local height = math.min(40, #lines + 2)

    api.nvim_open_win(bufnr, true, {
        relative = 'editor',
        width = width,
        height = height,
        col = math.floor((api.nvim_get_option_value('columns', {}) - width) / 2),
        row = math.floor((api.nvim_get_option_value('lines', {}) - height) / 2),
        style = 'minimal',
        border = 'rounded',
        title = ' ' .. title .. ' ',
    })
end

--- The compile-on-save artefact for a shader source: the name
--- dev.vulkan.compile writes, beside the source.
---@param source string normalized source path
---@return string
function M.artifact_for_source(source)
    return source .. '.spv'
end

---@param artifact string
---@return string[]
function M.dis_argv(artifact)
    return { 'spirv-dis', artifact }
end

---@param artifact string
---@return string[]
function M.reflect_argv(artifact)
    return { 'spirv-cross', artifact, '--reflect' }
end

--- An artefact is stale when it is older than the source it was
--- compiled from; equal mtimes (a same-second compile) are fresh.
---@param source_mtime integer seconds
---@param artifact_mtime integer seconds
---@return boolean
function M.is_stale(source_mtime, artifact_mtime)
    return artifact_mtime < source_mtime
end

--- The scratch header: the artefact's identity, stated before any
--- tool output, so what is displayed is provably the artefact the
--- header names.
---@param kind 'dis'|'reflect'
---@param artifact string
---@param hash string sha256 hex of the artefact's bytes
---@param size integer artefact size in bytes
---@return string[]
function M.header_lines(kind, artifact, hash, size)
    local tool_line = '-- spirv-dis — SPIR-V disassembly (read-only scratch)'

    if kind == 'reflect' then
        tool_line = '-- spirv-cross --reflect — SPIR-V reflection JSON (read-only scratch)'
    end

    local lines = {
        tool_line,
        '-- artefact: ' .. artifact,
        '-- sha256: ' .. hash,
        ('-- bytes: %d'):format(size),
    }

    if kind == 'dis' then
        lines[#lines + 1] =
            '-- highlighting: glsl treesitter parser, cosmetic only — SPIR-V assembly is its own grammar'
    end

    lines[#lines + 1] = ''

    return lines
end

---@param kind 'dis'|'reflect'
---@param bufnr integer
---@return boolean, string?
local function inspect_buffer(kind, bufnr)
    if not api.nvim_buf_is_valid(bufnr) then
        return false, 'buffer is not valid'
    end

    local file = api.nvim_buf_get_name(bufnr)

    if file == '' then
        return false, 'buffer has no file name'
    end

    file = fs.normalize(file)

    local ext = file:match('(%.[^%.%/\\\\]+)$')
    local artifact ---@type string
    local source ---@type string?

    if ext == '.spv' then
        artifact = file
    else
        if ext == nil or compile.tool_for_ext(ext) == nil then
            return false, 'not a shader or SPIR-V buffer: ' .. file
        end

        source = file
        artifact = M.artifact_for_source(file)
    end

    local artifact_mtime = mtime_of(artifact)

    if artifact_mtime == nil then
        return false, 'no SPIR-V artefact at ' .. artifact .. ' — compile the shader first (:VulkanCompile)'
    end

    if source ~= nil then
        local source_mtime = mtime_of(source)

        if source_mtime ~= nil and M.is_stale(source_mtime, artifact_mtime) then
            return false,
                ('stale artefact: %s is older than %s — recompile (:VulkanCompile) and retry'):format(
                    artifact,
                    source
                )
        end
    end

    local hash, size, hash_err = hash_file(artifact)

    if hash == nil or size == nil then
        return false, hash_err
    end

    local argv = kind == 'dis' and M.dis_argv(artifact) or M.reflect_argv(artifact)
    local output, run_err = run_tool(argv)

    if output == nil then
        return false, run_err
    end

    local hash_after = hash_file(artifact)

    if hash_after ~= hash then
        return false, 'artefact changed while it was being inspected: ' .. artifact
    end

    local lines = M.header_lines(kind, artifact, hash, size)

    for _, line in ipairs(vim.split(output, '\n', { plain = true })) do
        lines[#lines + 1] = line
    end

    while #lines > 0 and lines[#lines] == '' do
        lines[#lines] = nil
    end

    if kind == 'dis' then
        show_scratch('SPIR-V disassembly', lines, 'spv', 'glsl')
    else
        show_scratch('SPIR-V reflection', lines, 'json', nil)
    end

    return true
end

--- Show the disassembly of the current buffer's SPIR-V artefact.
---@param bufnr integer
---@return boolean, string?
function M.disassemble_buffer(bufnr)
    return inspect_buffer('dis', bufnr)
end

--- Show the reflection JSON of the current buffer's SPIR-V artefact.
---@param bufnr integer
---@return boolean, string?
function M.reflect_buffer(bufnr)
    return inspect_buffer('reflect', bufnr)
end

return M
