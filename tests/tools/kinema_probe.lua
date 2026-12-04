-- /qompassai/Diver/tests/tools/kinema_probe.lua
-- Qompass AI Kinema Probe
--
-- Headless integration probe for lua/kinema. Run from anywhere:
--   nvim --headless -i NONE -u NONE \
--     --cmd 'set rtp^=/home/phaedrus/.GH/Qompass/Diver' \
--     -l /home/phaedrus/.GH/Qompass/Diver/tests/tools/kinema_probe.lua
-- Exit code: 0 = all checks pass, 1 = check failures, 2 = probe error.
-- Output goes through io.write: print() is swallowed by `nvim -l`.
--
-- The two PNG fixtures are real 2x1 PNGs generated independently
-- (Python zlib/struct); their base64 forms below are the independent
-- expectation the module's encoder is checked against.

local api = vim.api

local RED_B64 = 'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAAEElEQVR4nGP4z8DwnwFEAAAT9gP9uKbxygAAAABJRU5ErkJggg=='
local RED_HEX = '89504e470d0a1a0a0000000d4948445200000002000000010806000000f4227f8a'
    .. '0000001049444154789c63f8cfc0f09f0144000013f603fdb8a6f1ca0000000049454e44ae426082'
local BLU_B64 = 'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAAEElEQVR4nGNgYPj/nwFEAAAP+gP9jN1qlAAAAABJRU5ErkJggg=='
local BLU_HEX = '89504e470d0a1a0a0000000d4948445200000002000000010806000000f4227f8a'
    .. '0000001049444154789c636060f8ff9f014400000ffa03fd8cdd6a940000000049454e44ae426082'

---@param hex string
---@return string
local function hex_to_bytes(hex)
    return (hex:gsub('%x%x', function(pair)
        return string.char(tonumber(pair, 16))
    end))
end

---@param path string
---@param bytes string
local function write_file(path, bytes)
    local handle = assert(io.open(path, 'wb'))
    handle:write(bytes)
    handle:close()
end

---@return string[]
local function main()
    local failures = {}
    local function check(name, condition)
        io.write((condition and 'ok' or 'FAIL') .. ' - ' .. name .. '\n')
        if not condition then
            failures[#failures + 1] = name
        end
    end

    local chunks = {}
    local function sink(bytes)
        chunks[#chunks + 1] = bytes
    end
    local function sink_text()
        return table.concat(chunks)
    end
    local function sink_reset()
        chunks = {}
    end

    local kinema = require('kinema')
    check('module loads as a table', type(kinema) == 'table')
    kinema.setup({ sink = sink })
    check(':KinemaPlay registered', vim.fn.exists(':KinemaPlay') == 2)
    check(':KinemaStop registered', vim.fn.exists(':KinemaStop') == 2)

    local root = vim.fn.tempname()
    local png_dir = root .. '/png'
    local rgb_dir = root .. '/rgb'
    local empty_dir = root .. '/empty'
    vim.fn.mkdir(png_dir, 'p')
    vim.fn.mkdir(rgb_dir, 'p')
    vim.fn.mkdir(empty_dir, 'p')
    write_file(png_dir .. '/01.png', hex_to_bytes(RED_HEX))
    write_file(png_dir .. '/02.png', hex_to_bytes(BLU_HEX))

    -- Kitty backend: first frame is transmitted + placed synchronously.
    local ok, err = kinema.play(png_dir, { backend = 'kitty', cols = 20, fps = 50, rows = 6 })
    check('kitty play succeeds', ok == true and err == nil)
    local text = sink_text()
    local esc = '\27'
    local frame_one = esc .. '_Ga=t,f=100,i=1001,q=1;' .. RED_B64 .. esc .. '\\'
    check('frame 1 transmit sequence is byte-exact', text:find(frame_one, 1, true) ~= nil)
    check('frame 1 placed', text:find('a=p,i=1001', 1, true) ~= nil)
    local info = kinema._session()
    check('session live with image 1001', info ~= nil and info.image_id == 1001)

    -- Timer steps to frame 2; frame 1's image is deleted after placement.
    local stepped = vim.wait(2000, function()
        return sink_text():find('i=1002', 1, true) ~= nil
    end, 10)
    check('timer stepped to frame 2', stepped)
    check('frame 2 payload is byte-exact', sink_text():find(BLU_B64, 1, true) ~= nil)
    check('frame 1 image deleted', sink_text():find('a=d,d=i,i=1001', 1, true) ~= nil)

    -- Stop deletes the current image and is idempotent. No wait between
    -- the snapshot and stop(), so no timer callback can interleave.
    info = kinema._session()
    local last_id = info ~= nil and info.image_id or -1
    kinema.stop()
    check('stop deletes current image', sink_text():find('a=d,d=i,i=' .. last_id, 1, true) ~= nil)
    check('session cleared after stop', kinema._session() == nil)
    kinema.stop()
    check('second stop is a no-op', kinema._session() == nil)

    -- Closing the float deletes the image and ends the session.
    sink_reset()
    ok = kinema.play(png_dir, { backend = 'kitty', cols = 20, fps = 50, rows = 6 })
    info = kinema._session()
    check('second play succeeds', ok == true and info ~= nil)
    if info ~= nil then
        api.nvim_win_close(info.win, true)
        local closed = vim.wait(2000, function()
            return kinema._session() == nil
        end, 10)
        check('float close ends the session', closed)
        check('float close deletes the image', sink_text():find('a=d,d=i,i=' .. info.image_id, 1, true) ~= nil)
    end

    -- Blocks backend: exact cell mapping on a known 4x2 frame.
    local row0 = string.char(255, 0, 0, 0, 255, 0, 0, 0, 255, 255, 255, 0)
    local row1 = string.char(0, 0, 0, 255, 255, 255, 128, 128, 128, 0, 255, 255)
    local rgb = row0 .. row1
    write_file(rgb_dir .. '/frame.rgb', rgb)
    local cells = kinema._blocks_cells({ data = rgb, height = 2, width = 4 })
    local function pixel_eq(pixel, r, g, b)
        return pixel[1] == r and pixel[2] == g and pixel[3] == b
    end
    check('cells shape is 1 row of 4', #cells == 1 and #cells[1] == 4)
    check('cell 1 fg/bg', pixel_eq(cells[1][1].fg, 255, 0, 0) and pixel_eq(cells[1][1].bg, 0, 0, 0))
    check('cell 2 fg/bg', pixel_eq(cells[1][2].fg, 0, 255, 0) and pixel_eq(cells[1][2].bg, 255, 255, 255))
    check('cell 3 fg/bg', pixel_eq(cells[1][3].fg, 0, 0, 255) and pixel_eq(cells[1][3].bg, 128, 128, 128))
    check('cell 4 fg/bg', pixel_eq(cells[1][4].fg, 255, 255, 0) and pixel_eq(cells[1][4].bg, 0, 255, 255))

    -- Blocks backend: rendered buffer contents + highlight spans.
    ok = kinema.play(rgb_dir, { backend = 'blocks', cols = 8, fps = 5, height = 2, rows = 2, width = 4 })
    info = kinema._session()
    check('blocks play succeeds', ok == true and info ~= nil)
    if info ~= nil then
        local lines = api.nvim_buf_get_lines(info.buf, 0, -1, false)
        check('buffer shows one half-block line', #lines == 1 and lines[1] == '▀▀▀▀')
        local marks = api.nvim_buf_get_extmarks(info.buf, kinema._namespace(), 0, -1, { details = true })
        check('four colour runs marked', #marks == 4)
        check('first run highlight name', marks[1] ~= nil and marks[1][4].hl_group == 'KinemaFF0000on000000')
        local hl = api.nvim_get_hl(0, { name = 'KinemaFF0000on000000' })
        check('highlight colours exact', hl.fg == 0xFF0000 and hl.bg == 0x000000)
    end
    kinema.stop()

    -- Adversarial: bad inputs refuse cleanly and leave no session behind.
    local bad_ok, bad_err = kinema.play('/nonexistent-kinema-dir')
    check('missing dir refused', bad_ok == false and type(bad_err) == 'string')
    bad_ok = kinema.play(png_dir, { backend = 'blocks' })
    check('blocks without dims refused', bad_ok == false)
    bad_ok = kinema.play(empty_dir, { backend = 'kitty' })
    check('empty dir refused', bad_ok == false)
    bad_ok = kinema.play(png_dir, { backend = 'bogus' })
    check('unknown backend refused', bad_ok == false)
    bad_ok = kinema.play(png_dir, { fps = 0 })
    check('fps 0 refused', bad_ok == false)
    check('no session after refusals', kinema._session() == nil)
    local cells_ok = pcall(kinema._blocks_cells, { data = 'short', height = 2, width = 4 })
    check('undersized frame asserts', cells_ok == false)

    vim.fn.delete(root, 'rf')
    return failures
end

local ok, result = xpcall(main, debug.traceback)
if not ok then
    io.write('ERROR: ' .. tostring(result) .. '\n')
    os.exit(2)
end
if #result > 0 then
    io.write('FAILURES: ' .. table.concat(result, '; ') .. '\n')
    os.exit(1)
end
io.write('PASS: all kinema probe checks\n')
os.exit(0)
