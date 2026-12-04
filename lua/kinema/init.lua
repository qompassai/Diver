--- kinema — Native frame-sequence player for Neovim.
---
--- Plain-language version: kinema plays a folder of still frames as a
--- moving picture inside a floating window, using only Neovim's own Lua
--- API — no plugin framework, no external player, no helper binary.
--- Two backends render the frames. The `kitty` backend speaks the Kitty
--- graphics protocol directly: it writes the protocol's escape sequences
--- to the terminal itself, and the terminal decodes each PNG frame. The
--- `blocks` backend needs no terminal support at all: it draws raw RGB
--- frames as half-block ('▀') buffer text with per-cell highlights, so
--- it works in any terminal, tmux included.
---
--- Stated limits (by design, not by accident):
--- - No image decoding happens in Lua. The kitty backend forwards PNG
---   bytes untouched because the terminal owns PNG decoding; the blocks
---   backend consumes raw RGB frames (width * height * 3 bytes each).
--- - Playback is timer-stepped (default 15 fps), aimed at previews and
---   loops, not cinema. Audio is out of scope.
--- - The kitty backend writes to /dev/tty (or an injected sink) because
---   the protocol addresses the terminal, not a buffer. The image is
---   anchored to the float's screen rectangle and re-placed on resize;
---   a terminal that scrolls the region away can still detach it.
---
--- Module layout follows the config's alphabetical convention (constants,
--- tables, public functions); dependency order wins where Lua's lexical
--- scoping requires it, per the standing rule.
---@module 'kinema'

local api = vim.api
local uv = vim.uv

local M = {}

-- Constants (alphabetical).
local CHUNK_CHARS_MAX = 4096 -- Kitty protocol: max base64 chars per chunk.
local COLS_DEFAULT = 48
local COLS_MAX = 500
local ESC = '\27'
local FPS_DEFAULT = 15
local FPS_MAX = 60
local FRAME_COUNT_MAX = 10000
local HALF_BLOCK = '▀' -- U+2580, 3 bytes in UTF-8.
local IMAGE_BYTES_MAX = 32 * 1024 * 1024
local IMAGE_ID_FIRST = 1001
local ROWS_DEFAULT = 14
local ROWS_MAX = 200

---@class kinema.Options
---@field backend? string 'kitty' (default) or 'blocks'.
---@field cols? integer Float width in cells.
---@field fps? integer Frames per second, 1..FPS_MAX.
---@field height? integer Raw frame height in pixels (blocks backend).
---@field loop? boolean Loop the sequence (default true).
---@field rows? integer Float height in cells.
---@field sink? fun(bytes: string) Output sink override (tests); default /dev/tty.
---@field width? integer Raw frame width in pixels (blocks backend).

---@class kinema.Frame
---@field data string Raw RGB bytes, width * height * 3.
---@field height integer
---@field width integer

---@class kinema.SessionInfo
---@field backend string
---@field buf integer
---@field frame_index integer
---@field image_id? integer
---@field win integer

-- Setup-provided defaults; M.setup() mutates this copy, never the caller's.
local config = {
    backend = 'kitty',
    cols = COLS_DEFAULT,
    fps = FPS_DEFAULT,
    loop = true,
    raw_height = nil, ---@type integer?
    raw_width = nil, ---@type integer?
    rows = ROWS_DEFAULT,
    sink = nil, ---@type (fun(bytes: string))?
}

local namespace = api.nvim_create_namespace('kinema')
local session = nil ---@type table?
local generation_counter = 0
local setup_done = false

---Read a whole file as bytes.
---@param path string
---@return string? data
---@return string? err
local function read_file_bytes(path)
    local handle, open_err = io.open(path, 'rb')
    if handle == nil then
        return nil, 'kinema: cannot open ' .. path .. ': ' .. tostring(open_err)
    end
    local data = handle:read('*a')
    handle:close()
    if data == nil then
        return nil, 'kinema: cannot read ' .. path
    end
    if #data > IMAGE_BYTES_MAX then
        return nil, 'kinema: frame exceeds IMAGE_BYTES_MAX: ' .. path
    end
    return data
end

-- The default sink owns the /dev/tty handle for the life of the session
-- that opened it; teardown leaves it open (the editor owns the tty), the
-- injected sink replaces it wholesale in tests.
local tty_handle = nil ---@type file*?

---Emit raw bytes to the active sink.
---@param bytes string
local function emit(bytes)
    if config.sink ~= nil then
        config.sink(bytes)
        return
    end
    if tty_handle == nil then
        local handle = io.open('/dev/tty', 'wb')
        if handle == nil then
            return -- No tty (headless): bytes are dropped, playback is inert.
        end
        tty_handle = handle
    end
    tty_handle:write(bytes)
    tty_handle:flush()
end

-- ---- blocks backend ---------------------------------------------------
-- Pure cell math lives in blocks.cells() so tests can assert the exact
-- mapping without a window; blocks.render() is the only side-effecting
-- part (buffer lines + extmarks).

local blocks = {}

local hl_cache = {} ---@type table<string, boolean>

---@param pixel integer[] {r, g, b} bytes.
---@return string
local function hex_color(pixel)
    return string.format('#%02x%02x%02x', pixel[1], pixel[2], pixel[3])
end

---@param frame kinema.Frame
---@param x integer 0-based pixel column.
---@param y integer 0-based pixel row.
---@return integer[] pixel {r, g, b} bytes.
local function frame_pixel(frame, x, y)
    local offset = (y * frame.width + x) * 3
    return {
        frame.data:byte(offset + 1),
        frame.data:byte(offset + 2),
        frame.data:byte(offset + 3),
    }
end

---Map a raw RGB frame to half-block cells: each cell's foreground is the
---top pixel, its background the pixel below it. An unpaired last row
---renders solid (background = foreground).
---@param frame kinema.Frame
---@return table[] cell_rows Rows of { fg = pixel, bg = pixel } cells.
function blocks.cells(frame)
    assert(frame.width > 0 and frame.height > 0, 'kinema: frame dims must be positive')
    assert(#frame.data == frame.width * frame.height * 3, 'kinema: frame data size mismatch')
    local cell_rows = {}
    for y = 0, frame.height - 1, 2 do
        local row = {}
        for x = 0, frame.width - 1 do
            local top = frame_pixel(frame, x, y)
            local bottom = top
            if y + 1 < frame.height then
                bottom = frame_pixel(frame, x, y + 1)
            end
            row[#row + 1] = { bg = bottom, fg = top }
        end
        cell_rows[#cell_rows + 1] = row
    end
    return cell_rows
end

---@param cell table { fg = pixel, bg = pixel }
---@return string
local function cell_hl_name(cell)
    return string.format(
        'Kinema%02X%02X%02Xon%02X%02X%02X',
        cell.fg[1],
        cell.fg[2],
        cell.fg[3],
        cell.bg[1],
        cell.bg[2],
        cell.bg[3]
    )
end

---Render a raw frame into a buffer as half-block text + highlight spans.
---Consecutive cells sharing colours collapse into one extmark run.
---@param buf integer
---@param frame kinema.Frame
function blocks.render(buf, frame)
    local cell_rows = blocks.cells(frame)
    local lines = {}
    for index, row in ipairs(cell_rows) do
        lines[index] = string.rep(HALF_BLOCK, #row)
    end
    local was_modifiable = vim.bo[buf].modifiable
    vim.bo[buf].modifiable = true
    api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = was_modifiable
    api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    for row_index, row in ipairs(cell_rows) do
        local x = 0
        while x < #row do
            local cell = row[x + 1]
            local run_length = 1
            while x + run_length < #row do
                local next_cell = row[x + run_length + 1]
                if next_cell.fg[1] ~= cell.fg[1] or next_cell.fg[2] ~= cell.fg[2] or next_cell.fg[3] ~= cell.fg[3] then
                    break
                end
                if next_cell.bg[1] ~= cell.bg[1] or next_cell.bg[2] ~= cell.bg[2] or next_cell.bg[3] ~= cell.bg[3] then
                    break
                end
                run_length = run_length + 1
            end
            local name = cell_hl_name(cell)
            if not hl_cache[name] then
                api.nvim_set_hl(0, name, { bg = hex_color(cell.bg), fg = hex_color(cell.fg) })
                hl_cache[name] = true
            end
            api.nvim_buf_set_extmark(buf, namespace, row_index - 1, x * 3, {
                end_col = (x + run_length) * 3,
                hl_group = name,
            })
            x = x + run_length
        end
    end
end

-- ---- kitty backend ----------------------------------------------------
-- The module speaks the Kitty graphics protocol itself: APC sequences
-- (ESC _ G <control> ; <base64 payload> ESC \) written to the sink. The
-- terminal decodes PNG (f=100); payloads chunk at CHUNK_CHARS_MAX with
-- the m= continuation flag, exactly as the protocol specifies.

local kitty = {}

---Delete one transmitted image from the terminal.
---@param image_id integer
function kitty.delete(image_id)
    emit(ESC .. '_G' .. string.format('a=d,d=i,i=%d,q=1', image_id) .. ESC .. '\\')
end

---Place a transmitted image with its top-left at a screen cell.
---@param image_id integer
---@param row integer 0-based screen row.
---@param col integer 0-based screen column.
---@param cols integer Display width in cells.
---@param rows integer Display height in cells.
function kitty.place(image_id, row, col, cols, rows)
    local cursor = string.format('%s[%d;%dH', ESC, row + 1, col + 1)
    local control = string.format('a=p,i=%d,c=%d,r=%d,z=0,q=1', image_id, cols, rows)
    emit(cursor .. ESC .. '_G' .. control .. ESC .. '\\')
end

---Transmit PNG bytes under an image id (not yet displayed).
---@param image_id integer
---@param png_bytes string
function kitty.transmit(image_id, png_bytes)
    local encoded = vim.base64.encode(png_bytes)
    local chunk_count = math.ceil(#encoded / CHUNK_CHARS_MAX)
    assert(chunk_count >= 1, 'kinema: empty frame encodes to zero chunks')
    for index = 1, chunk_count do
        local first = index == 1
        local last = index == chunk_count
        local piece = encoded:sub((index - 1) * CHUNK_CHARS_MAX + 1, index * CHUNK_CHARS_MAX)
        local control
        if first and last then
            control = string.format('a=t,f=100,i=%d,q=1', image_id)
        elseif first then
            control = string.format('a=t,f=100,i=%d,m=1,q=1', image_id)
        elseif last then
            control = 'm=0'
        else
            control = 'm=1'
        end
        emit(ESC .. '_G' .. control .. ';' .. piece .. ESC .. '\\')
    end
end

-- ---- session lifecycle --------------------------------------------------
-- One session at a time (a stated invariant): M.play() stops any live
-- session before opening its own. The session owns its timer, float,
-- buffer, augroup and (kitty) terminal image; teardown releases each
-- exactly once and is reachable from M.stop(), the autocmds and error
-- paths alike. Timer callbacks carry the session's generation and drop
-- themselves when it no longer matches.

---@param dir string
---@param pattern string Glob tail, e.g. '*.png'.
---@return string[] paths Sorted frame paths.
local function sorted_frame_paths(dir, pattern)
    local paths = vim.fn.glob(dir .. '/' .. pattern, false, true)
    table.sort(paths)
    return paths
end

---@param sess table The live session.
local function place_current(sess)
    if sess.backend ~= 'kitty' or sess.image_id == nil then
        return
    end
    if not api.nvim_win_is_valid(sess.win) then
        return
    end
    local pos = api.nvim_win_get_position(sess.win)
    kitty.place(sess.image_id, pos[1], pos[2], sess.cols, sess.rows)
end

---@param sess table The live session.
local function open_float(sess)
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = 'wipe'
    vim.bo[buf].swapfile = false
    local row = math.max(0, math.floor((vim.o.lines - sess.rows) / 2))
    local col = math.max(0, math.floor((vim.o.columns - sess.cols) / 2))
    local win = api.nvim_open_win(buf, false, {
        border = 'none',
        col = col,
        height = sess.rows,
        relative = 'editor',
        row = row,
        style = 'minimal',
        width = sess.cols,
    })
    sess.buf = buf
    sess.win = win
    local blank = {}
    for index = 1, sess.rows do
        blank[index] = string.rep(' ', sess.cols)
    end
    api.nvim_buf_set_lines(buf, 0, -1, false, blank)
    local group = api.nvim_create_augroup('KinemaSession', { clear = true })
    sess.augroup = group
    api.nvim_create_autocmd('WinClosed', {
        group = group,
        callback = function(args)
            if tonumber(args.match) == sess.win then
                vim.schedule(function()
                    M.stop()
                end)
            end
        end,
    })
    api.nvim_create_autocmd('BufWipeout', {
        buffer = buf,
        group = group,
        callback = function()
            vim.schedule(function()
                M.stop()
            end)
        end,
    })
    api.nvim_create_autocmd({ 'VimResized', 'WinScrolled' }, {
        group = group,
        callback = function()
            place_current(sess)
        end,
    })
end

---@param sess table The live session.
local function stop_timer(sess)
    if sess.timer ~= nil then
        sess.timer:stop()
        sess.timer:close()
        sess.timer = nil
    end
end

---@param sess table The session being torn down.
local function teardown(sess)
    stop_timer(sess)
    if sess.backend == 'kitty' and sess.image_id ~= nil then
        kitty.delete(sess.image_id)
        sess.image_id = nil
    end
    if sess.augroup ~= nil then
        pcall(api.nvim_del_augroup_by_id, sess.augroup)
        sess.augroup = nil
    end
    if sess.win ~= nil and api.nvim_win_is_valid(sess.win) then
        api.nvim_win_close(sess.win, true)
    end
    if sess.buf ~= nil and api.nvim_buf_is_valid(sess.buf) then
        api.nvim_buf_delete(sess.buf, { force = true })
    end
    sess.win = nil
    sess.buf = nil
end

---@param sess table The live session.
local function step_frame(sess)
    if session ~= sess then
        return
    end
    sess.frame_index = sess.frame_index % #sess.frames + 1
    local path = sess.frames[sess.frame_index]
    local bytes = sess.cache[path]
    if bytes == nil then
        local data, err = read_file_bytes(path)
        if data == nil then
            vim.notify(tostring(err), vim.log.levels.ERROR)
            M.stop()
            return
        end
        sess.cache[path] = data
        bytes = data
    end
    if sess.backend == 'kitty' then
        local new_id = sess.next_image_id
        sess.next_image_id = new_id + 1
        kitty.transmit(new_id, bytes)
        local pos = api.nvim_win_get_position(sess.win)
        kitty.place(new_id, pos[1], pos[2], sess.cols, sess.rows)
        if sess.image_id ~= nil then
            kitty.delete(sess.image_id)
        end
        sess.image_id = new_id
    else
        if #bytes ~= sess.raw_width * sess.raw_height * 3 then
            vim.notify('kinema: raw frame size mismatch: ' .. path, vim.log.levels.ERROR)
            M.stop()
            return
        end
        blocks.render(sess.buf, { data = bytes, height = sess.raw_height, width = sess.raw_width })
    end
    if not sess.loop and sess.frame_index == #sess.frames then
        stop_timer(sess)
    end
end

-- ---- public API ---------------------------------------------------------

---Play a frame sequence from a directory in a floating window.
---Kitty backend: the directory holds *.png frames. Blocks backend: it
---holds *.rgb raw frames and width/height are required (options or the
---setup defaults). Stops any live session first.
---@param dir string Directory of frame files.
---@param opts? kinema.Options
---@return boolean ok
---@return string? err
function M.play(dir, opts)
    opts = opts or {}
    if type(dir) ~= 'string' or vim.fn.isdirectory(dir) ~= 1 then
        return false, 'kinema: not a directory: ' .. tostring(dir)
    end
    local backend = opts.backend or config.backend
    if backend ~= 'kitty' and backend ~= 'blocks' then
        return false, 'kinema: unknown backend: ' .. tostring(backend)
    end
    local fps = opts.fps or config.fps
    if type(fps) ~= 'number' or fps < 1 or fps > FPS_MAX then
        return false, 'kinema: fps out of range 1..' .. FPS_MAX
    end
    local cols = opts.cols or config.cols
    local rows = opts.rows or config.rows
    if cols < 1 or cols > COLS_MAX or rows < 1 or rows > ROWS_MAX then
        return false, 'kinema: float size out of range'
    end
    local raw_width = opts.width or config.raw_width
    local raw_height = opts.height or config.raw_height
    if backend == 'blocks' and (raw_width == nil or raw_height == nil) then
        return false, 'kinema: blocks backend needs width and height'
    end
    local pattern = backend == 'kitty' and '*.png' or '*.rgb'
    local frames = sorted_frame_paths(dir, pattern)
    if #frames == 0 then
        return false, 'kinema: no ' .. pattern .. ' frames in ' .. dir
    end
    if #frames > FRAME_COUNT_MAX then
        return false, 'kinema: frame count exceeds FRAME_COUNT_MAX'
    end
    local loop = opts.loop
    if loop == nil then
        loop = config.loop
    end
    M.stop()
    generation_counter = generation_counter + 1
    local sess = {
        augroup = nil,
        backend = backend,
        buf = nil,
        cache = {},
        cols = cols,
        frame_index = 0,
        frames = frames,
        generation = generation_counter,
        image_id = nil,
        loop = loop,
        next_image_id = IMAGE_ID_FIRST,
        raw_height = raw_height,
        raw_width = raw_width,
        rows = rows,
        timer = nil,
        win = nil,
    }
    session = sess
    open_float(sess)
    step_frame(sess)
    if session ~= sess then
        return false, 'kinema: first frame failed; session stopped (see notification)'
    end
    local timer = uv.new_timer()
    if timer == nil then
        teardown(sess)
        session = nil
        return false, 'kinema: could not allocate a timer'
    end
    sess.timer = timer
    local interval_ms = math.max(1, math.floor(1000 / fps))
    timer:start(
        interval_ms,
        interval_ms,
        vim.schedule_wrap(function()
            if sess.generation == generation_counter and session == sess then
                step_frame(sess)
            end
        end)
    )
    return true
end

---Register the genuine :KinemaPlay / :KinemaStop commands and apply
---setup-provided defaults. Idempotent.
---@param opts? kinema.Options
function M.setup(opts)
    opts = opts or {}
    if opts.backend ~= nil then
        config.backend = opts.backend
    end
    if opts.cols ~= nil then
        config.cols = opts.cols
    end
    if opts.fps ~= nil then
        config.fps = opts.fps
    end
    if opts.height ~= nil then
        config.raw_height = opts.height
    end
    if opts.loop ~= nil then
        config.loop = opts.loop
    end
    if opts.rows ~= nil then
        config.rows = opts.rows
    end
    if opts.sink ~= nil then
        config.sink = opts.sink
    end
    if opts.width ~= nil then
        config.raw_width = opts.width
    end
    if setup_done then
        return
    end
    setup_done = true
    api.nvim_create_user_command('KinemaPlay', function(cmd_opts)
        if #cmd_opts.fargs < 1 then
            vim.notify('kinema: :KinemaPlay needs a frame directory', vim.log.levels.ERROR)
            return
        end
        local ok, err = M.play(cmd_opts.fargs[1], { backend = cmd_opts.fargs[2] })
        if not ok then
            vim.notify(tostring(err), vim.log.levels.ERROR)
        end
    end, {
        complete = 'dir',
        desc = 'Kinema: play a frame sequence in a floating window',
        nargs = '+',
    })
    api.nvim_create_user_command('KinemaStop', function()
        M.stop()
    end, {
        desc = 'Kinema: stop playback and close the floating window',
        nargs = 0,
    })
end

---Stop playback and release every session resource. Idempotent.
function M.stop()
    local sess = session
    if sess == nil then
        return
    end
    session = nil
    generation_counter = generation_counter + 1
    teardown(sess)
end

-- ---- test surface -------------------------------------------------------
-- Underscored on purpose: supported for the headless probe, not part of
-- the public contract.

---@param frame kinema.Frame
---@return table[] cell_rows
function M._blocks_cells(frame)
    return blocks.cells(frame)
end

---@return integer namespace The module's extmark namespace.
function M._namespace()
    return namespace
end

---@return kinema.SessionInfo? info Snapshot of the live session, if any.
function M._session()
    if session == nil then
        return nil
    end
    return {
        backend = session.backend,
        buf = session.buf,
        frame_index = session.frame_index,
        image_id = session.image_id,
        win = session.win,
    }
end

return M
