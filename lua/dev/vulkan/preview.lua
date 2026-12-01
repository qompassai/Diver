-- /qompassai/diver/lua/dev/vulkan/preview.lua
-- Qompass AI Diver Shader Preview

--- One-shot shader preview, in plain language.
---
--- :ShaderPreview answers the authoring question "what does the
--- current shader actually render?" without leaving the editor and
--- without a live session: it rebuilds torogao-render3d's headless
--- still renderer (toon_still) so the crate's build.rs compiles the
--- shaders on disk with the build's own glslc argv, renders the
--- named fixture once, shows the PNG through the native image
--- preview (config.ui.image), and records the frame SHA-256 the
--- renderer prints (render3d's compare::sha256_hex gate). The hash
--- is the regression instrument: revert a change, preview again,
--- and an identical hash proves the frame is identical — no
--- eyeballing required.
---
--- Fail-closed by construction: a shader that does not compile
--- surfaces the compiler's diagnostics on the buffer and a named
--- failure, never the previous frame presented as current. One
--- preview job at a time (the estate's heavy-compute discipline);
--- a second invocation while one runs is refused by name. The
--- preview renders the SAVED file — cargo reads disk, so unsaved
--- buffer changes are called out in the report, never rendered.
---
--- The fixture (scene + parameters for the still) resolves as:
--- per-call opts, then setup(), then the estate's own
--- TOROGAO_RENDER3D_TOON_FIXTURE environment variable (the same
--- variable render3d's proving tests read). No fixture is a named
--- refusal, never a silent default scene.
---@module 'dev.vulkan.preview'

local api = vim.api
local diagnostic = vim.diagnostic
local fn = vim.fn
local fs = vim.fs
local levels = vim.log.levels
local uv = vim.uv

local compile = require('dev.vulkan.compile')

local M = {}

local NAMESPACE = api.nvim_create_namespace('diver_vulkan_preview')
local SOURCE = 'vulkan-preview'

-- Bounds: a cold renderer build takes minutes (incremental builds
-- are seconds), a still render is one bounded frame job, and
-- compiler/renderer output is small text capped like compile.lua's.
local BUILD_TIMEOUT_MS = 600000
local MAX_PARENTS = 12
local OUTPUT_BYTES_MAX = 1024 * 1024
local RENDER_TIMEOUT_MS = 120000

local DEFAULT_SUN = 'right'

---@type table<string, boolean>
local SUNS = {
    left = true,
    profile = true,
    right = true,
}

-- Shader extensions of the render3d crate (build.rs programs plus
-- the shared .glsl chunks it includes).
---@type table<string, boolean>
local SHADER_EXTS = {
    ['.comp'] = true,
    ['.frag'] = true,
    ['.geom'] = true,
    ['.glsl'] = true,
    ['.vert'] = true,
}

---@class VulkanPreviewOptions
---@field cargo? string cargo executable (default "cargo")
---@field fixture? string toon fixture directory (default: TOROGAO_RENDER3D_TOON_FIXTURE)
---@field out_dir? string directory for the preview PNG (default: stdpath("cache")/diver/shader-preview)
---@field profile? string cargo profile: "debug" (default) or "release"
---@field sun? string fixture sun side: "right" (default), "left" or "profile"

---@class VulkanPreviewResult
---@field ok boolean
---@field stage string "build" | "render" | "done"
---@field changed? boolean frame hash differs from the previous preview
---@field error? string named failure when ok is false
---@field findings? VulkanFinding[] compiler findings on a build failure
---@field hash? string frame SHA-256 when ok
---@field png? string written PNG path when ok
---@field previous_hash? string frame SHA-256 of the previous preview

---@type VulkanPreviewOptions
local config = {
    cargo = 'cargo',
    sun = DEFAULT_SUN,
}

---@class VulkanPreviewLast
---@field backend string
---@field fixture string
---@field hash string
---@field png string
---@field shader string
---@field sun string
---@field when integer

---@type { last: VulkanPreviewLast?, running: boolean }
local state = {
    last = nil,
    running = false,
}

---@param message string
---@param level? integer
local function notify(message, level)
    vim.notify(('[%s] %s'):format(SOURCE, message), level or levels.INFO)
end

---@param path string
---@return boolean
local function is_dir(path)
    local stat = uv.fs_stat(path)

    return stat ~= nil and stat.type == 'directory'
end

---@param path string
---@return boolean
local function is_file(path)
    local stat = uv.fs_stat(path)

    return stat ~= nil and stat.type == 'file'
end

---@param title string
---@param lines string[]
local function show_scratch(title, lines)
    local bufnr = api.nvim_create_buf(false, true)

    api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
    api.nvim_set_option_value('bufhidden', 'wipe', { buf = bufnr })
    api.nvim_set_option_value('filetype', 'markdown', { buf = bufnr })

    local width = math.min(100, math.max(60, api.nvim_get_option_value('columns', {}) - 20))
    local height = math.min(30, #lines + 2)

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

--- Show the PNG through the native image preview when it is
--- available and enabled; the scratch report always names the PNG
--- path, so the frame is reachable either way.
---@param png string
local function display_image(png)
    local ok, image = pcall(require, 'config.ui.image')

    if ok and type(image) == 'table' and type(image.render) == 'function' then
        pcall(image.render, png)
    end
end

--- The workspace target directory for a crate: the first ancestor
--- (the crate itself included) that already carries a target/ dir,
--- else the crate's own target/.
---@param crate_dir string
---@return string
local function target_dir_for(crate_dir)
    local dir = crate_dir

    for _ = 1, MAX_PARENTS do
        local candidate = fs.joinpath(dir, 'target')

        if is_dir(candidate) then
            return candidate
        end

        local parent = fs.dirname(dir)

        if parent == dir then
            break
        end

        dir = parent
    end

    return fs.joinpath(crate_dir, 'target')
end

---@class VulkanPreviewContext
---@field bin_name string
---@field bufnr integer
---@field callback? fun(result: VulkanPreviewResult)
---@field crate_dir string
---@field file string
---@field fixture string
---@field modified boolean
---@field out_dir string
---@field profile? string
---@field sun string

--- Terminal step of every preview path: release the job guard,
--- report (scratch + notify + image on success), then hand the
--- result to the caller's callback.
---@param ctx VulkanPreviewContext
---@param result VulkanPreviewResult
local function complete(ctx, result)
    state.running = false

    ---@type string[]
    local lines = { ('Shader preview — %s'):format(fn.fnamemodify(ctx.file, ':t')), '' }

    if result.ok then
        lines[#lines + 1] = 'frame sha256: ' .. (result.hash or '?')
        lines[#lines + 1] = 'previous:     ' .. (result.previous_hash or '—')
        lines[#lines + 1] = 'verdict:      '
            .. (result.previous_hash == nil and 'first preview' or (result.changed and 'CHANGED' or 'unchanged'))
        lines[#lines + 1] = 'png:          ' .. (result.png or '?')
        notify(('frame sha256 %s'):format((result.hash or '?'):sub(1, 16)))
    else
        lines[#lines + 1] = ('FAILED (%s): %s'):format(result.stage, result.error or 'unknown failure')

        if result.findings ~= nil then
            lines[#lines + 1] = ('compiler findings: %d (see buffer diagnostics)'):format(#result.findings)
        end

        if state.last ~= nil then
            lines[#lines + 1] = 'previous frame sha256: ' .. state.last.hash .. ' — stale, not current'
        end

        notify(result.error or 'shader preview failed', levels.ERROR)
    end

    lines[#lines + 1] = 'shader:       ' .. ctx.file
    lines[#lines + 1] = 'fixture:      ' .. ctx.fixture
    lines[#lines + 1] = 'sun:          ' .. ctx.sun

    if ctx.modified then
        lines[#lines + 1] = 'note: buffer has unsaved changes — the preview rendered the saved file'
    end

    show_scratch('Shader preview', lines)

    if result.ok and result.png ~= nil then
        display_image(result.png)
    end

    if ctx.callback ~= nil then
        ctx.callback(result)
    end
end

---@param ctx VulkanPreviewContext
---@param bin string
local function run_render(ctx, bin)
    fn.mkdir(ctx.out_dir, 'p')

    local argv = M.render_argv(bin, ctx.fixture, ctx.out_dir, ctx.sun)
    local ok, spawn_err = pcall(vim.system, argv, {
        cwd = ctx.crate_dir,
        text = true,
        timeout = RENDER_TIMEOUT_MS,
    }, function(result)
        vim.schedule(function()
            if type(result) ~= 'table' then
                complete(ctx, { ok = false, stage = 'render', error = 'renderer returned no result' })

                return
            end

            local text = (type(result.stdout) == 'string' and result.stdout or '')
                .. (type(result.stderr) == 'string' and result.stderr or '')

            if result.code ~= 0 then
                local detail = vim.trim(text)

                complete(ctx, {
                    ok = false,
                    stage = 'render',
                    error = ('toon_still exited %d: %s'):format(result.code, detail:sub(-512)),
                })

                return
            end

            local parsed, parse_err = M.parse_render_output(text)

            if parsed == nil then
                complete(ctx, { ok = false, stage = 'render', error = parse_err })

                return
            end

            if parsed.hash_a ~= parsed.hash_b then
                complete(ctx, { ok = false, stage = 'render', error = 'twin-render hashes differ' })

                return
            end

            if not is_file(parsed.png) then
                complete(ctx, { ok = false, stage = 'render', error = 'renderer wrote no PNG at ' .. parsed.png })

                return
            end

            local previous = state.last

            state.last = {
                backend = parsed.backend,
                fixture = ctx.fixture,
                hash = parsed.hash_a,
                png = parsed.png,
                shader = ctx.file,
                sun = ctx.sun,
                when = os.time(),
            }

            complete(ctx, {
                ok = true,
                stage = 'done',
                changed = previous ~= nil and previous.hash ~= parsed.hash_a or false,
                hash = parsed.hash_a,
                png = parsed.png,
                previous_hash = previous ~= nil and previous.hash or nil,
            })
        end)
    end)

    if not ok then
        complete(ctx, { ok = false, stage = 'render', error = 'failed to start toon_still: ' .. tostring(spawn_err) })
    end
end

---@param ctx VulkanPreviewContext
local function run_build(ctx)
    local argv = M.build_argv(ctx.crate_dir, ctx.profile, ctx.bin_name)
    local ok, spawn_err = pcall(vim.system, argv, {
        cwd = ctx.crate_dir,
        text = true,
        timeout = BUILD_TIMEOUT_MS,
    }, function(result)
        vim.schedule(function()
            if type(result) ~= 'table' then
                complete(ctx, { ok = false, stage = 'build', error = 'renderer build returned no result' })

                return
            end

            local text = (type(result.stdout) == 'string' and result.stdout or '')
                .. (type(result.stderr) == 'string' and result.stderr or '')

            if result.code ~= 0 then
                local findings = compile.parse_findings(text)

                if api.nvim_buf_is_valid(ctx.bufnr) then
                    diagnostic.set(NAMESPACE, ctx.bufnr, compile.to_diagnostics(findings, ctx.bufnr, ctx.file))
                end

                -- Compiler findings in the output are what makes a
                -- build failure a shader compile error; without
                -- them the failure is reported as the build's own.
                local detail = #findings > 0 and ' — shader compile error (see buffer diagnostics)' or ''

                complete(ctx, {
                    ok = false,
                    stage = 'build',
                    error = ('renderer build failed (exit %d)%s'):format(result.code, detail),
                    findings = findings,
                })

                return
            end

            if api.nvim_buf_is_valid(ctx.bufnr) then
                diagnostic.set(NAMESPACE, ctx.bufnr, {})
            end

            local bin = fs.joinpath(
                target_dir_for(ctx.crate_dir),
                ctx.profile == 'release' and 'release' or 'debug',
                ctx.bin_name
            )

            if not is_file(bin) then
                complete(ctx, { ok = false, stage = 'build', error = 'renderer binary missing after build: ' .. bin })

                return
            end

            run_render(ctx, bin)
        end)
    end)

    if not ok then
        complete(ctx, { ok = false, stage = 'build', error = 'failed to start cargo: ' .. tostring(spawn_err) })
    end
end

--- Synchronous half of a preview: validate the request and resolve
--- every input before any job starts, so refusals are named and
--- immediate.
---@param bufnr integer
---@param opts VulkanPreviewOptions?
---@return VulkanPreviewContext?, string?
local function validate_request(bufnr, opts)
    opts = opts or {}

    if not api.nvim_buf_is_valid(bufnr) then
        return nil, 'buffer is not valid'
    end

    local file = api.nvim_buf_get_name(bufnr)

    if file == '' then
        return nil, 'buffer has no file name'
    end

    file = fs.normalize(file)

    local ext = file:match('(%.[^%.%/\\]+)$')

    if ext == nil or not SHADER_EXTS[ext:lower()] then
        return nil, 'not a shader source (want .comp/.frag/.geom/.glsl/.vert): ' .. file
    end

    local crate_dir = M.find_crate_root(file)

    if crate_dir == nil then
        return nil, 'no torogao render3d crate (toon_still) found above ' .. file
    end

    local fixture, fixture_err = M.resolve_fixture(opts)

    if fixture == nil then
        return nil, fixture_err
    end

    if not is_dir(fixture) or not is_file(fs.joinpath(fixture, 'manifest.json')) then
        return nil, 'fixture is not a toon fixture directory (manifest.json missing): ' .. fixture
    end

    local sun = opts.sun or config.sun or DEFAULT_SUN

    if not SUNS[sun] then
        return nil, ('unknown sun side %q (want right, left or profile)'):format(sun)
    end

    if fn.executable(config.cargo) ~= 1 then
        return nil, config.cargo .. ' is not installed or not in PATH'
    end

    local out_dir = opts.out_dir or config.out_dir or fs.joinpath(fn.stdpath('cache'), 'diver', 'shader-preview')

    return {
        bin_name = M.bin_name_for(crate_dir),
        bufnr = bufnr,
        crate_dir = crate_dir,
        file = file,
        fixture = fixture,
        modified = vim.bo[bufnr].modified,
        out_dir = out_dir,
        profile = opts.profile or config.profile,
        sun = sun,
    }
end

--- The cargo bin target name for the still renderer: the [[bin]]
--- name the crate's Cargo.toml declares for src/bin/toon_still.rs
--- (render3d declares "render3d-toon-still"), else the
--- file-derived default "toon_still". Pure file read.
---@param crate_dir string
---@return string
function M.bin_name_for(crate_dir)
    local handle = io.open(fs.joinpath(crate_dir, 'Cargo.toml'), 'r')

    if handle == nil then
        return 'toon_still'
    end

    local found = nil
    local in_bin = false
    local bin_name = nil
    local bin_path = nil

    local function flush()
        if in_bin and bin_path == 'src/bin/toon_still.rs' and bin_name ~= nil then
            found = bin_name
        end

        in_bin = false
        bin_name = nil
        bin_path = nil
    end

    for line in handle:lines() do
        if line:match('^%s*%[%[bin%]%]%s*$') ~= nil then
            flush()
            in_bin = true
        elseif line:match('^%s*%[') ~= nil then
            flush()
        elseif in_bin then
            bin_name = line:match('^%s*name%s*=%s*"(.-)"%s*$') or bin_name
            bin_path = line:match('^%s*path%s*=%s*"(.-)"%s*$') or bin_path
        end
    end

    flush()
    handle:close()

    return found or 'toon_still'
end

--- The cargo build argv for the still renderer. Pure.
---@param crate_dir string
---@param profile? string
---@param bin_name? string bin target name (default "toon_still")
---@return string[]
function M.build_argv(crate_dir, profile, bin_name)
    local argv = {
        config.cargo,
        'build',
        '--bin',
        bin_name or 'toon_still',
        '--manifest-path',
        fs.joinpath(crate_dir, 'Cargo.toml'),
    }

    if profile == 'release' then
        argv[#argv + 1] = '--release'
    end

    return argv
end

--- Walk up from a shader file to the render3d crate root: the
--- first ancestor carrying the crate's markers (Cargo.toml,
--- build.rs, shaders/, src/bin/toon_still.rs).
---@param file string
---@return string?
function M.find_crate_root(file)
    local dir = fs.dirname(fs.normalize(file))

    for _ = 1, MAX_PARENTS do
        if
            is_file(fs.joinpath(dir, 'Cargo.toml'))
            and is_file(fs.joinpath(dir, 'build.rs'))
            and is_dir(fs.joinpath(dir, 'shaders'))
            and is_file(fs.joinpath(dir, 'src', 'bin', 'toon_still.rs'))
        then
            return dir
        end

        local parent = fs.dirname(dir)

        if parent == dir then
            return nil
        end

        dir = parent
    end

    return nil
end

---@return VulkanPreviewLast?
function M.last_result()
    if state.last == nil then
        return nil
    end

    return vim.deepcopy(state.last)
end

--- Parse toon_still's stdout: the backend line, the twin render
--- hashes and the written PNG path. Pure.
---@param text string
---@return { backend: string, hash_a: string, hash_b: string, png: string }?, string?
function M.parse_render_output(text)
    if type(text) ~= 'string' or text == '' then
        return nil, 'renderer output is empty'
    end

    if #text > OUTPUT_BYTES_MAX then
        text = text:sub(1, OUTPUT_BYTES_MAX)
    end

    local backend = text:match('backend:%s*([^\r\n]+)')
    local hash_a = text:match('render 1 sha256:%s*(%x+)')
    local hash_b = text:match('render 2 sha256:%s*(%x+)')
    local png = text:match('wrote%s+([^\r\n]+)')

    if hash_a == nil or #hash_a ~= 64 then
        return nil, 'renderer output is missing the render 1 sha256'
    end

    if hash_b == nil or #hash_b ~= 64 then
        return nil, 'renderer output is missing the render 2 sha256'
    end

    if png == nil then
        return nil, 'renderer output is missing the wrote-PNG line'
    end

    return {
        backend = backend ~= nil and vim.trim(backend) or '',
        hash_a = hash_a,
        hash_b = hash_b,
        png = vim.trim(png),
    }
end

--- Preview the shader programme of the crate the buffer's file
--- belongs to. Returns false with a named error for every
--- synchronous refusal; the job itself reports through the
--- scratch surface and the optional callback.
---@param bufnr integer
---@param opts? VulkanPreviewOptions
---@param callback? fun(result: VulkanPreviewResult)
---@return boolean, string?
function M.preview_buffer(bufnr, opts, callback)
    if state.running then
        return false, 'a shader preview is already running'
    end

    local ctx, err = validate_request(bufnr, opts)

    if ctx == nil then
        return false, err
    end

    ctx.callback = callback
    state.running = true

    run_build(ctx)

    return true
end

--- The toon_still argv for one preview render. Pure.
---@param bin string
---@param fixture string
---@param out_dir string
---@param sun string
---@return string[]
function M.render_argv(bin, fixture, out_dir, sun)
    return { bin, '--fixture', fixture, '--out', out_dir, '--sun', sun }
end

--- Fixture resolution order: per-call opts, setup() config, then
--- the TOROGAO_RENDER3D_TOON_FIXTURE environment variable.
---@param opts? VulkanPreviewOptions
---@return string?, string?
function M.resolve_fixture(opts)
    opts = opts or {}

    for _, candidate in ipairs({ opts.fixture, config.fixture, vim.env.TOROGAO_RENDER3D_TOON_FIXTURE }) do
        if type(candidate) == 'string' and candidate ~= '' then
            return fs.normalize(candidate)
        end
    end

    return nil, 'no toon fixture configured: pass fixture via setup() or set TOROGAO_RENDER3D_TOON_FIXTURE'
end

---@param opts? VulkanPreviewOptions
function M.setup(opts)
    opts = opts or {}

    for _, key in ipairs({ 'cargo', 'fixture', 'out_dir', 'profile', 'sun' }) do
        local value = opts[key]

        if type(value) == 'string' and value ~= '' then
            config[key] = value
        end
    end
end

return M
