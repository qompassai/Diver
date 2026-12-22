-- /qompassai/Diver/lua/config/ui/visuals.lua
-- Qompass AI Diver Native Visual Previews
---@module 'config.ui.visuals'
-- Companion to config.ui.image. This module owns the two native
-- visual routes that do not need a terminal graphics protocol:
--
--   * timer-driven truecolour half-block animation for GIF files and
--     sprite sheets, rendered by writing ordinary buffer lines and
--     extmarks from Lua; and
--   * offscreen f3d turntables, rendered to PNG frames first and then
--     played through the same half-block blitter (or shown as a Sixel
--     still through config.ui.image).
--
-- The animation work is deliberately bounded. GIF and sprite work is
-- capped at 20 frames per second, 48 decoded frames, and 4,096 cells
-- per frame. Those caps are CPU guards, not quality settings: decoding
-- and painting terminal cells from Lua is useful for previews, but it
-- must never be able to turn a large animation into an editor stall.

local api = vim.api
local fn = vim.fn

local M = {}

local MAX_ANIMATION_FPS = 20
local MAX_ANIMATION_FRAMES = 48
local MAX_ANIMATION_CELLS = 4096
local DEFAULT_FRAME_DELAY_MS = 100
local MAX_FRAME_DELAY_MS = 5000
local TURNTABLE_FRAME_COUNT = 12
local TURNTABLE_DELAY_MS = 120

M.MAX_ANIMATION_FPS = MAX_ANIMATION_FPS
M.MAX_ANIMATION_FRAMES = MAX_ANIMATION_FRAMES
M.MAX_ANIMATION_CELLS = MAX_ANIMATION_CELLS
M.DEFAULT_FRAME_DELAY_MS = DEFAULT_FRAME_DELAY_MS
M.TURNTABLE_FRAME_COUNT = TURNTABLE_FRAME_COUNT

---@param value any
---@return boolean
local function positive_number(value)
	return type(value) == 'number' and value > 0 and value == value and value ~= math.huge and value ~= -math.huge
end

---@param value any
---@return boolean
local function positive_integer(value)
	return positive_number(value) and value == math.floor(value)
end

---@param red integer
---@param green integer
---@param blue integer
---@return string
local function rgb_hex(red, green, blue)
	return string.format('#%02X%02X%02X', red, green, blue)
end

---Fit an image into a terminal-cell box without changing its displayed
---aspect ratio. `cell_width` and `cell_height` are terminal cell pixel
---dimensions; foot on this machine measured 8x18 in the 2026-12-18
---determination.
---@param image_width number
---@param image_height number
---@param max_columns number
---@param max_rows number
---@param cell_width number
---@param cell_height number
---@return table? box
---@return string? error_message
local function cell_box(image_width, image_height, max_columns, max_rows, cell_width, cell_height)
	if not positive_number(image_width) or not positive_number(image_height) then
		return nil, 'image dimensions must be positive numbers'
	end
	if not positive_integer(max_columns) or not positive_integer(max_rows) then
		return nil, 'cell box dimensions must be positive integers'
	end
	if not positive_number(cell_width) or not positive_number(cell_height) then
		return nil, 'terminal cell dimensions must be positive numbers'
	end

	local scale = math.min((max_columns * cell_width) / image_width, (max_rows * cell_height) / image_height)
	local columns = math.max(1, math.min(max_columns, math.floor((image_width * scale) / cell_width)))
	local rows = math.max(1, math.min(max_rows, math.floor((image_height * scale) / cell_height)))

	return {
		columns = columns,
		rows = rows,
		pixel_width = columns * cell_width,
		pixel_height = rows * cell_height,
	}
end

---Return the zero-based pixel rectangle for one frame in a sprite
---sheet. Boundaries are distributed with floor() so sheets whose
---dimensions are not exactly divisible by the grid still slice every
---frame without dropping the final partial pixel row or column.
---@param sheet_width number
---@param sheet_height number
---@param columns number
---@param rows number
---@param frame_index number zero-based frame index
---@return table? rect
---@return string? error_message
local function frame_rect(sheet_width, sheet_height, columns, rows, frame_index)
	if not positive_number(sheet_width) or not positive_number(sheet_height) then
		return nil, 'sheet dimensions must be positive numbers'
	end
	if not positive_integer(columns) or not positive_integer(rows) then
		return nil, 'sprite grid dimensions must be positive integers'
	end
	if not positive_integer(frame_index + 1) then
		return nil, 'frame index must be a non-negative integer'
	end

	local frame_count = columns * rows
	if frame_index < 0 or frame_index >= frame_count then
		return nil, 'frame index is outside the sprite grid'
	end

	local column = frame_index % columns
	local row = math.floor(frame_index / columns)
	local x = math.floor((column * sheet_width) / columns)
	local y = math.floor((row * sheet_height) / rows)
	local next_x = math.floor(((column + 1) * sheet_width) / columns)
	local next_y = math.floor(((row + 1) * sheet_height) / rows)

	return {
		column = column,
		row = row,
		x = x,
		y = y,
		width = next_x - x,
		height = next_y - y,
	}
end

---Convert a GIF-style delay (centiseconds) to a bounded timer delay.
---A zero or missing delay means the file did not carry useful timing;
---use 100 ms rather than spinning as fast as Lua can paint.
---@param delay_centiseconds number?
---@param max_fps number?
---@return integer delay_ms
local function frame_delay_ms(delay_centiseconds, max_fps)
	local fps = positive_number(max_fps) and max_fps or MAX_ANIMATION_FPS
	local minimum = math.ceil(1000 / fps)
	local delay = DEFAULT_FRAME_DELAY_MS

	if positive_number(delay_centiseconds) then
		delay = math.floor(delay_centiseconds * 10)
	end

	if delay < minimum then
		delay = minimum
	end
	if delay > MAX_FRAME_DELAY_MS then
		delay = MAX_FRAME_DELAY_MS
	end
	return delay
end

---Choose at most `cap` frame indices, evenly distributed and always
---including the first and last frame when the source has to be sampled.
---@param frame_count number
---@param cap number?
---@return integer[] indices zero-based frame indices
local function frame_sample_indices(frame_count, cap)
	local limit = positive_integer(cap) and cap or MAX_ANIMATION_FRAMES
	local indices = {}

	if not positive_integer(frame_count) then
		return indices
	end
	if frame_count <= limit then
		for index = 0, frame_count - 1 do
			indices[#indices + 1] = index
		end
		return indices
	end
	if limit == 1 then
		return { 0 }
	end

	local seen = {}
	for step = 0, limit - 1 do
		local index = math.floor((step * (frame_count - 1)) / (limit - 1))
		if not seen[index] then
			seen[index] = true
			indices[#indices + 1] = index
		end
	end
	return indices
end

---Frame a Sixel payload for direct writing to /dev/tty. The DCS span
---is extracted byte-for-byte from whatever terminal management bytes
---the encoder wrapped around it; the wrapper saves the cursor, moves
---to the target cell, emits the payload, and restores the cursor.
---This is intentionally a pure function so the exact wire shape is
---covered by unit specs.
---@param payload string
---@param row number one-based terminal row
---@param column number one-based terminal column
---@return string? framed
---@return string? error_message
local function sixel_frame(payload, row, column)
	if type(payload) ~= 'string' or payload == '' then
		return nil, 'sixel payload must be a non-empty string'
	end
	if not positive_integer(row) or not positive_integer(column) then
		return nil, 'sixel position must use positive integer row and column values'
	end

	-- Chafa wraps its payload in terminal management sequences when it
	-- can probe a real terminal (cursor hide/restore, Sixel scrolling
	-- mode toggles). The writer owns cursor state itself, so extract
	-- exactly the DCS span: the first ESC P through its ESC \\ 
	-- terminator. Sixel data bytes never contain ESC, so the first
	-- terminator after the opener is the real end of the sequence.
	local start = payload:find('\27P', 1, true)
	local finish = start and payload:find('\27\\', start, true) or nil
	if start == nil or finish == nil then
		return nil, 'payload is not a complete DCS Sixel sequence'
	end
	payload = payload:sub(start, finish + 1)

	return '\27\55' .. string.format('\27[%d;%dH', row, column) .. payload .. '\27\56'
end

---Build the escape sequence that erases a previously written Sixel
---region. Sixel has no portable "delete image" operation, so the
---region is overwritten with spaces at the terminal-cell level.
---@param row number one-based terminal row
---@param column number one-based terminal column
---@param width number region width in cells
---@param height number region height in cells
---@return string? sequence
---@return string? error_message
local function erase_region_sequence(row, column, width, height)
	if
		not positive_integer(row)
		or not positive_integer(column)
		or not positive_integer(width)
		or not positive_integer(height)
	then
		return nil, 'sixel erase region must use positive integer geometry'
	end

	local parts = { '\27\55' }
	local blank = string.rep(' ', width)
	for offset = 0, height - 1 do
		parts[#parts + 1] = string.format('\27[%d;%dH%s', row + offset, column, blank)
	end
	parts[#parts + 1] = '\27\56'
	return table.concat(parts)
end

---Parse ImageMagick's `txt:-` pixel enumeration into a flat RGBA pixel
---array. This is the decoder boundary for the native blitter: external
---tools decode compressed image formats, while Lua owns the terminal
---cell layout and painting.
---@param text string
---@param width number
---@param height number
---@return table? pixels flat array of {r,g,b,a} tables
---@return string? error_message
local function parse_pixel_enumeration(text, width, height)
	if type(text) ~= 'string' or not positive_integer(width) or not positive_integer(height) then
		return nil, 'pixel enumeration needs text and positive integer dimensions'
	end

	local pixels = {}
	local expected = width * height
	for line in (text .. '\n'):gmatch('(.-)\n') do
		local x_text, y_text, red_text, green_text, blue_text, alpha_text =
			line:match('^(%d+),(%d+): %((%d+),(%d+),(%d+),?(%d*)%)')
		if x_text then
			local x = tonumber(x_text)
			local y = tonumber(y_text)
			if x and y and x >= 0 and x < width and y >= 0 and y < height then
				pixels[y * width + x + 1] = {
					r = tonumber(red_text),
					g = tonumber(green_text),
					b = tonumber(blue_text),
					a = alpha_text ~= '' and tonumber(alpha_text) or 255,
				}
			end
		end
	end

	for index = 1, expected do
		if pixels[index] == nil then
			return nil, 'pixel enumeration is incomplete'
		end
	end
	return pixels
end

---@param pixel table
---@return integer red
---@return integer green
---@return integer blue
local function blended_rgb(pixel)
	local alpha = math.max(0, math.min(255, pixel.a or 255))
	return math.floor(((pixel.r or 0) * alpha) / 255),
		math.floor(((pixel.g or 0) * alpha) / 255),
		math.floor(((pixel.b or 0) * alpha) / 255)
end

---Convert a flat RGBA pixel array to half-block buffer lines and
---per-cell foreground/background colours. Every cell is emitted as the
---same three-byte UTF-8 upper-half-block character, including fully
---transparent cells (painted black on black), so byte columns stay
---regular for extmark placement.
---@param pixels table
---@param width number
---@param height number
---@return table? frame {lines=string[], colors=table[]}
---@return string? error_message
local function halfblock_frame(pixels, width, height)
	if type(pixels) ~= 'table' or not positive_integer(width) or not positive_integer(height) then
		return nil, 'half-block conversion needs pixels and positive integer dimensions'
	end
	if #pixels < width * height then
		return nil, 'pixel array is incomplete'
	end

	local lines = {}
	local colors = {}
	local cell_rows = math.ceil(height / 2)
	for cell_row = 0, cell_rows - 1 do
		local chars = {}
		local row_colors = {}
		local top_y = cell_row * 2
		local bottom_y = math.min(top_y + 1, height - 1)
		for x = 0, width - 1 do
			local top = pixels[top_y * width + x + 1]
			local bottom = pixels[bottom_y * width + x + 1]
			local top_alpha = top.a or 255
			local bottom_alpha = bottom.a or 255
			local tr, tg, tb = blended_rgb(top)
			local br, bg, bb = blended_rgb(bottom)
			local foreground
			local background

			if top_alpha < 128 and bottom_alpha < 128 then
				foreground = '#000000'
				background = '#000000'
			elseif top_alpha < 128 then
				foreground = rgb_hex(br, bg, bb)
				background = foreground
			elseif bottom_alpha < 128 then
				foreground = rgb_hex(tr, tg, tb)
				background = '#000000'
			else
				foreground = rgb_hex(tr, tg, tb)
				background = rgb_hex(br, bg, bb)
			end

			chars[#chars + 1] = '\226\150\128'
			row_colors[#row_colors + 1] = { fg = foreground, bg = background }
		end
		lines[#lines + 1] = table.concat(chars)
		colors[#colors + 1] = row_colors
	end

	return { lines = lines, colors = colors }
end

M.pure = {
	cell_box = cell_box,
	erase_region_sequence = erase_region_sequence,
	frame_delay_ms = frame_delay_ms,
	frame_rect = frame_rect,
	frame_sample_indices = frame_sample_indices,
	halfblock_frame = halfblock_frame,
	parse_pixel_enumeration = parse_pixel_enumeration,
	sixel_frame = sixel_frame,
}

---@param message string
local function notify(message)
	vim.notify(message, vim.log.levels.WARN, { title = 'Native visual preview' })
end

---@param args string[]
---@return string? output
---@return string? error_message
local function run(args)
	local output = fn.system(args)
	if vim.v.shell_error ~= 0 then
		return nil, ('command failed (%s): %s'):format(args[1] or '?', vim.trim(output or ''))
	end
	return output, nil
end

---@param path string
---@return string
local function normalize_path(path)
	path = vim.trim(path or '')
	path = path:gsub('^<', ''):gsub('>$', '')
	if path:match('^~') then
		path = fn.expand(path)
	elseif not path:match('^/') and not path:match('^%a:[/\\]') then
		local buffer_name = api.nvim_buf_get_name(0)
		if buffer_name ~= '' then
			path = vim.fs.joinpath(fn.fnamemodify(buffer_name, ':h'), path)
		end
	end
	return vim.fs.normalize(path)
end

local animation = {
	buffer = nil,
	color_groups = {},
	frame_index = 1,
	frames = {},
	namespace = nil,
	playing = false,
	source = nil,
	timer = nil,
}

---@return integer namespace
local function animation_namespace()
	if animation.namespace == nil then
		animation.namespace = api.nvim_create_namespace('DiverNativeVisualAnimation')
	end
	return animation.namespace
end

local function stop_timer()
	if animation.timer ~= nil then
		pcall(fn.timer_stop, animation.timer)
		animation.timer = nil
	end
	animation.playing = false
end

function M.stop_animation()
	stop_timer()
end

---@param frame table
local function paint_frame(frame)
	local buffer = animation.buffer
	if not buffer or not api.nvim_buf_is_valid(buffer) then
		stop_timer()
		return
	end

	api.nvim_set_option_value('modifiable', true, { buf = buffer })
	api.nvim_buf_set_lines(buffer, 0, -1, false, frame.lines)
	local namespace = animation_namespace()
	api.nvim_buf_clear_namespace(buffer, namespace, 0, -1)

	for row_index, row_colors in ipairs(frame.colors) do
		local row = row_index - 1
		for column_index, color in ipairs(row_colors) do
			local key = color.fg .. '/' .. color.bg
			local group = animation.color_groups[key]
			if not group then
				group = 'DiverVisualCell' .. color.fg:sub(2) .. color.bg:sub(2)
				api.nvim_set_hl(0, group, { fg = color.fg, bg = color.bg })
				animation.color_groups[key] = group
			end
			local byte_column = (column_index - 1) * 3
			api.nvim_buf_set_extmark(buffer, namespace, row, byte_column, {
				end_col = byte_column + 3,
				hl_group = group,
			})
		end
	end

	api.nvim_set_option_value('modifiable', false, { buf = buffer })
end

local schedule_next
schedule_next = function()
	stop_timer()
	if #animation.frames == 0 then
		return
	end

	local frame = animation.frames[animation.frame_index]
	animation.playing = true
	animation.timer = fn.timer_start(frame.delay_ms, function()
		vim.schedule(function()
			if not animation.playing then
				return
			end
			if not animation.buffer or not api.nvim_buf_is_valid(animation.buffer) then
				stop_timer()
				return
			end
			animation.frame_index = animation.frame_index % #animation.frames + 1
			paint_frame(animation.frames[animation.frame_index])
			schedule_next()
		end)
	end)
end

function M.toggle_animation()
	if #animation.frames == 0 then
		notify('no cell animation is loaded')
		return
	end
	if animation.playing then
		stop_timer()
	else
		schedule_next()
	end
end

---@param frames table[]
---@param source string
---@return boolean
local function play_frames(frames, source)
	if #frames == 0 then
		notify('no animation frames could be decoded')
		return false
	end

	stop_timer()
	animation.frames = frames
	animation.frame_index = 1
	animation.source = source

	local buffer = api.nvim_create_buf(false, true)
	animation.buffer = buffer
	vim.cmd('botright vsplit')
	api.nvim_set_current_buf(buffer)
	api.nvim_set_option_value('bufhidden', 'wipe', { buf = buffer })
	api.nvim_set_option_value('buftype', 'nofile', { buf = buffer })
	api.nvim_set_option_value('swapfile', false, { buf = buffer })
	api.nvim_buf_set_name(buffer, 'visual-preview://' .. fn.fnamemodify(source, ':t'))

	local group = api.nvim_create_augroup('NativeVisualAnimationBuffer' .. tostring(buffer), { clear = true })
	api.nvim_create_autocmd({ 'BufLeave', 'BufWipeout' }, {
		buffer = buffer,
		group = group,
		callback = function()
			if animation.buffer == buffer then
				stop_timer()
			end
		end,
		desc = 'Stop native visual animation when its preview buffer is left or wiped',
	})

	paint_frame(frames[1])
	schedule_next()
	return true
end

M.play_frames = play_frames

---@param path string
---@return table? info {width,height,frames={delay_cs,...}}
---@return string? error_message
local function identify_frames(path)
	local output, run_error = run({
		'identify',
		'-format',
		'%w %h %T %D\n',
		'--',
		path,
	})
	if not output then
		return nil, run_error
	end

	local frames = {}
	local width = nil
	local height = nil
	for line in (output .. '\n'):gmatch('(.-)\n') do
		local w, h, delay = line:match('^(%d+)%s+(%d+)%s+(%d+)')
		if w and h then
			width = width or tonumber(w)
			height = height or tonumber(h)
			frames[#frames + 1] = { delay_cs = tonumber(delay) or 0 }
		end
	end
	if not width or not height or #frames == 0 then
		return nil, 'ImageMagick could not identify any frames in ' .. path
	end
	return { width = width, height = height, frames = frames }, nil
end

---@param image_path string
---@param sample_width integer
---@param sample_height integer
---@param crop table?
---@return table? pixels
---@return string? error_message
local function decode_pixels(image_path, sample_width, sample_height, crop)
	local args = { 'magick' }
	if crop then
		args[#args + 1] = image_path
		args[#args + 1] = '-crop'
		args[#args + 1] = string.format('%dx%d+%d+%d', crop.width, crop.height, crop.x, crop.y)
		args[#args + 1] = '+repage'
	else
		args[#args + 1] = image_path
	end
	args[#args + 1] = '-resize'
	args[#args + 1] = string.format('%dx%d!', sample_width, sample_height)
	args[#args + 1] = '-depth'
	args[#args + 1] = '8'
	args[#args + 1] = 'txt:-'

	local output, run_error = run(args)
	if not output then
		return nil, run_error
	end
	return parse_pixel_enumeration(output, sample_width, sample_height)
end

---@param decoded table[] pixel frames with delay_ms
---@return table[] frames half-block frames with delay_ms
---@return string? error_message
local function convert_decoded_frames(decoded)
	local frames = {}
	for _, item in ipairs(decoded) do
		local frame, conversion_error = halfblock_frame(item.pixels, item.width, item.height)
		if not frame then
			return {}, conversion_error
		end
		frame.delay_ms = item.delay_ms
		frames[#frames + 1] = frame
	end
	return frames, nil
end

---@param path string
---@param grid table? {columns,rows}
---@return boolean
local function animate_path(path, grid)
	if fn.executable('magick') ~= 1 or fn.executable('identify') ~= 1 then
		notify('ImageMagick is not installed; cell animation needs magick and identify')
		return false
	end
	if fn.filereadable(path) ~= 1 then
		notify('animation source is not readable: ' .. path)
		return false
	end

	local info, identify_error = identify_frames(path)
	if not info then
		notify(identify_error or 'could not identify animation source')
		return false
	end

	local box, box_error = cell_box(info.width, info.height, 56, 28, 8, 18)
	if not box then
		notify(box_error or 'could not fit animation into a cell box')
		return false
	end
	if box.columns * box.rows > MAX_ANIMATION_CELLS then
		notify('animation exceeds the native cell CPU guard')
		return false
	end

	local sample_width = box.columns
	local sample_height = box.rows * 2
	local decoded = {}

	if grid then
		local total = grid.columns * grid.rows
		local indices = frame_sample_indices(total, MAX_ANIMATION_FRAMES)
		for _, frame_index in ipairs(indices) do
			local rect, rect_error = frame_rect(info.width, info.height, grid.columns, grid.rows, frame_index)
			if not rect then
				notify(rect_error or 'could not slice sprite sheet')
				return false
			end
			local pixels, decode_error = decode_pixels(path, sample_width, sample_height, rect)
			if not pixels then
				notify(decode_error or 'could not decode sprite frame')
				return false
			end
			decoded[#decoded + 1] = {
				pixels = pixels,
				width = sample_width,
				height = sample_height,
				delay_ms = frame_delay_ms(10),
			}
		end
	else
		local indices = frame_sample_indices(#info.frames, MAX_ANIMATION_FRAMES)
		local temp_dir = nil
		local frame_paths = {}

		if #info.frames > 1 then
			temp_dir = fn.tempname()
			fn.mkdir(temp_dir, 'p')
			local _, coalesce_error = run({ 'magick', path, '-coalesce', vim.fs.joinpath(temp_dir, 'frame-%03d.png') })
			if coalesce_error then
				fn.delete(temp_dir, 'rf')
				notify(coalesce_error)
				return false
			end
			local names = fn.readdir(temp_dir)
			table.sort(names)
			for _, name in ipairs(names) do
				frame_paths[#frame_paths + 1] = vim.fs.joinpath(temp_dir, name)
			end
		else
			frame_paths = { path }
		end

		for _, frame_index in ipairs(indices) do
			local frame_path = frame_paths[frame_index + 1]
			if not frame_path then
				if temp_dir then
					fn.delete(temp_dir, 'rf')
				end
				notify('ImageMagick produced fewer frames than identify reported')
				return false
			end
			local pixels, decode_error = decode_pixels(frame_path, sample_width, sample_height, nil)
			if not pixels then
				if temp_dir then
					fn.delete(temp_dir, 'rf')
				end
				notify(decode_error or 'could not decode animation frame')
				return false
			end
			decoded[#decoded + 1] = {
				pixels = pixels,
				width = sample_width,
				height = sample_height,
				delay_ms = frame_delay_ms(info.frames[frame_index + 1].delay_cs),
			}
		end

		if temp_dir then
			fn.delete(temp_dir, 'rf')
		end
	end

	local frames, conversion_error = convert_decoded_frames(decoded)
	if conversion_error then
		notify(conversion_error)
		return false
	end
	return play_frames(frames, path)
end

---@param args string[]
---@return string? path
---@return table? grid {columns,rows}
---@return string? mode
local function parse_visual_args(args)
	local path = nil
	local grid = nil
	local mode = nil
	for _, arg in ipairs(args or {}) do
		local columns, rows = arg:match('^(%d+)x(%d+)$')
		if columns and rows then
			grid = { columns = tonumber(columns), rows = tonumber(rows) }
		elseif arg == 'sixel' or arg == 'still' or arg == 'animate' then
			mode = arg
		elseif path == nil then
			path = arg
		end
	end
	return path, grid, mode
end

---@param args string[] command arguments
function M.animate_command(args)
	local path_arg, grid = parse_visual_args(args)
	local path = path_arg and normalize_path(path_arg) or nil

	if not path then
		local ok, image = pcall(require, 'config.ui.image')
		if ok and type(image) == 'table' and type(image._target_viewable_path) == 'function' then
			path = image._target_viewable_path()
		end
	end
	if not path then
		notify('no GIF or sprite sheet under the cursor')
		return
	end

	animate_path(path, grid)
end

local model_extensions = {
	dae = true,
	fbx = true,
	glb = true,
	gltf = true,
	obj = true,
	off = true,
	ply = true,
	stl = true,
}

---@param path string?
---@return boolean
local function is_model_path(path)
	if not path then
		return false
	end
	local extension = path:lower():match('%.([a-z0-9]+)$')
	return extension ~= nil and model_extensions[extension] == true
end

---@return string? path
local function target_model_path()
	local name = api.nvim_buf_get_name(0)
	if is_model_path(name) and fn.filereadable(name) == 1 then
		return name
	end

	local under_cursor = fn.expand('<cfile>')
	if under_cursor ~= '' then
		local resolved = normalize_path(under_cursor)
		if is_model_path(resolved) and fn.filereadable(resolved) == 1 then
			return resolved
		end
	end
	return nil
end

---@param path string
---@param mode string?
---@return boolean
local function turntable_path(path, mode)
	if fn.executable('f3d') ~= 1 then
		notify('f3d is not installed; the turntable preview needs it')
		return false
	end
	if fn.executable('magick') ~= 1 or fn.executable('identify') ~= 1 then
		notify('ImageMagick is not installed; the turntable display legs need magick and identify')
		return false
	end
	if fn.filereadable(path) ~= 1 then
		notify('model file is not readable: ' .. path)
		return false
	end
	if not is_model_path(path) then
		notify('not a model file f3d is wired for: ' .. path)
		return false
	end

	local temp_dir = fn.tempname()
	fn.mkdir(temp_dir, 'p')
	local frame_paths = {}

	-- f3d is used strictly as an offscreen renderer here: --output
	-- writes a PNG and exits; no f3d window is opened.
	for index = 0, TURNTABLE_FRAME_COUNT - 1 do
		local frame_path = vim.fs.joinpath(temp_dir, string.format('turntable-%02d.png', index))
		local azimuth = math.floor((index * 360) / TURNTABLE_FRAME_COUNT)
		local _, render_error = run({
			'f3d',
			'--no-config',
			'--verbose=error',
			'--resolution=640,480',
			'--background-color=0.08,0.09,0.12',
			'--camera-elevation-angle=18',
			'--camera-azimuth-angle=' .. tostring(azimuth),
			'--output=' .. frame_path,
			'--',
			path,
		})
		if render_error then
			fn.delete(temp_dir, 'rf')
			notify(render_error)
			return false
		end
		frame_paths[#frame_paths + 1] = frame_path
	end

	if mode == 'sixel' or mode == 'still' then
		local ok, image = pcall(require, 'config.ui.image')
		local displayed = false
		if ok and type(image) == 'table' and type(image._display_sixel_path) == 'function' then
			displayed = image._display_sixel_path(frame_paths[1], true)
		end
		fn.delete(temp_dir, 'rf')
		if not displayed then
			notify('f3d rendered the model, but the Sixel still could not be displayed')
		end
		return displayed
	end

	local info, identify_error = identify_frames(frame_paths[1])
	if not info then
		fn.delete(temp_dir, 'rf')
		notify(identify_error or 'could not identify the f3d turntable frames')
		return false
	end

	local box, box_error = cell_box(info.width, info.height, 56, 28, 8, 18)
	if not box then
		fn.delete(temp_dir, 'rf')
		notify(box_error or 'could not fit the turntable into a cell box')
		return false
	end

	local sample_width = box.columns
	local sample_height = box.rows * 2
	local decoded = {}
	for _, frame_path in ipairs(frame_paths) do
		local pixels, decode_error = decode_pixels(frame_path, sample_width, sample_height, nil)
		if not pixels then
			fn.delete(temp_dir, 'rf')
			notify(decode_error or 'could not decode an f3d turntable frame')
			return false
		end
		decoded[#decoded + 1] = {
			pixels = pixels,
			width = sample_width,
			height = sample_height,
			delay_ms = TURNTABLE_DELAY_MS,
		}
	end
	fn.delete(temp_dir, 'rf')

	local frames, conversion_error = convert_decoded_frames(decoded)
	if conversion_error then
		notify(conversion_error)
		return false
	end
	return play_frames(frames, path)
end

---@param args string[] command arguments
function M.turntable_command(args)
	local path_arg, _, mode = parse_visual_args(args)
	local path = path_arg and normalize_path(path_arg) or target_model_path()
	if not path then
		notify('no model file under the cursor')
		return
	end
	turntable_path(path, mode)
end

M._is_model_path = is_model_path
M._target_model_path = target_model_path

return M
