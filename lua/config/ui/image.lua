-- /qompassai/Diver/lua/config/ui/image.lua
-- Qompass AI Diver Native Image Preview
---@module 'config.ui.image'
-- Uses Neovim's experimental vim.ui.img API directly for the inline
-- preview (PNG only, Kitty graphics protocol). No image.nvim or
-- Tree-sitter HTML integration.
-- For terminals without Kitty graphics (e.g. foot, which speaks Sixel
-- only), :ImagePreviewSixel encodes the image under the cursor with
-- chafa and writes the DCS payload directly to /dev/tty. The older :!
-- route is not used: Neovim captures :! output and replays it as text,
-- which mangles the Sixel stream into literal characters.
--
-- Sixel limits are stated plainly: chafa/ImageMagick quantize the image
-- to a Sixel palette and Sixel has no per-pixel alpha channel. The
-- writer therefore targets a terminal-cell box, not a transparent
-- overlay. On foot the cell size used here is the measured 8x18 px;
-- other terminals can override image.cell_width / image.cell_height.

local api = vim.api
local fn = vim.fn

local M = {}

local defaults = {
	cell_height = 18,
	cell_width = 8,
	enabled = false,
	height = 16,
	margin = 2,
	row = 2,
	width = 42,
	zindex = 60,
}

local config = vim.deepcopy(defaults)
local png_magic = '\137PNG\r\n\26\n'
local visuals = require('config.ui.visuals')

local state = {
	enabled = false,
	generation = 0,
	id = nil,
	sixel = nil,
	source = nil,
}

-- Image formats chafa can rasterize for the Sixel fallback view.
local viewable_extensions = {
	bmp = true,
	gif = true,
	jpeg = true,
	jpg = true,
	png = true,
	webp = true,
}

---@return boolean
local function available()
	return type(vim.ui) == 'table'
		and type(vim.ui.img) == 'table'
		and type(vim.ui.img.set) == 'function'
		and type(vim.ui.img.del) == 'function'
end

---@return string?
local function image_buffer_path()
	local name = api.nvim_buf_get_name(0)
	if name:lower():match('%.png$') then
		return name
	end
	return nil
end

---@return table
local function image_options()
	local columns = vim.o.columns
	local width = math.min(config.width, math.max(1, columns - (config.margin * 2)))

	return {
		col = math.max(1, columns - width - config.margin + 1),
		height = config.height,
		row = config.row,
		width = width,
		zindex = config.zindex,
	}
end

---@param source string
---@return string?
local function local_path(source)
	if source:match('^https?://') then
		return nil
	end

	source = source:gsub('^<', ''):gsub('>$', '')
	if source == '' then
		return nil
	end

	if source:match('^~') then
		source = fn.expand(source)
	elseif not source:match('^/') and not source:match('^%a:[/\\]') then
		local buffer_name = api.nvim_buf_get_name(0)
		if buffer_name ~= '' then
			source = vim.fs.joinpath(fn.fnamemodify(buffer_name, ':h'), source)
		end
	end

	return vim.fs.normalize(source)
end

---@param message string
local function notify(message)
	vim.notify(message, vim.log.levels.WARN, { title = 'Native image preview' })
end

---@param value any
---@return boolean
local function positive_integer(value)
	return type(value) == 'number' and value == math.floor(value) and value > 0
end

---@param path string
---@return string? blob
---@return string? error_message
local function read_png(path)
	if path:lower():match('%.png$') == nil then
		return nil, 'vim.ui.img currently supports PNG only: ' .. path
	end
	if fn.filereadable(path) ~= 1 then
		return nil, 'image is not readable: ' .. path
	end

	local ok, blob = pcall(fn.readblob, path)
	if not ok or type(blob) ~= 'string' then
		return nil, 'could not read image: ' .. path
	end
	if blob:sub(1, #png_magic) ~= png_magic then
		return nil, 'file is not a PNG image: ' .. path
	end

	return blob, nil
end

-- The direct-tty write cannot simply open /dev/tty. Since Neovim
-- 0.10 the Lua/user-command side runs in an embedded server process
-- that has no controlling terminal (opening /dev/tty there fails with
-- ENXIO, proven on this machine), while the terminal itself belongs to
-- the parent TUI process. Resolve the real pty device instead: try
-- /dev/tty first (in-process TUI builds), then this process's own
-- stdio targets, then the parent TUI process's stdio targets, keeping
-- only targets that are character tty devices under /dev/pts or
-- /dev/ttyN. The resolved path is cached after the first success.
local tty_path_cache = nil

---@param path string
---@return boolean
local function try_write(path, bytes)
	local handle = io.open(path, 'ab')
	if handle == nil then
		return false
	end
	handle:write(bytes)
	handle:flush()
	handle:close()
	return true
end

---@param pid integer
---@param fd integer
---@return string?
local function proc_fd_target(pid, fd)
	local uv = vim.uv or vim.loop
	if uv == nil or type(uv.fs_readlink) ~= 'function' then
		return nil
	end
	local ok, target = pcall(uv.fs_readlink, string.format('/proc/%d/fd/%d', pid, fd))
	if ok and type(target) == 'string' and (target:match('^/dev/pts/%d+$') or target:match('^/dev/tty%d+$')) then
		return target
	end
	return nil
end

---@return integer?
local function parent_pid()
	local stat = fn.readblob('/proc/self/stat')
	if type(stat) ~= 'string' then
		return nil
	end
	-- comm may contain spaces and parentheses; ppid is the field after
	-- the state letter that follows the closing parenthesis.
	local after_comm = stat:match('%)%s+%S+%s+(%d+)')
	return after_comm and tonumber(after_comm) or nil
end

---@param bytes string
---@return boolean
local function write_tty(bytes)
	if tty_path_cache ~= nil and try_write(tty_path_cache, bytes) then
		return true
	end
	tty_path_cache = nil

	if try_write('/dev/tty', bytes) then
		tty_path_cache = '/dev/tty'
		return true
	end

	local uv = vim.uv or vim.loop
	local own_pid = uv and uv.os_getpid() or nil
	local ppid = parent_pid()
	for _, pid in ipairs({ own_pid, ppid }) do
		if pid ~= nil then
			for _, fd in ipairs({ 1, 2 }) do
				local target = proc_fd_target(pid, fd)
				if target ~= nil and try_write(target, bytes) then
					tty_path_cache = target
					return true
				end
			end
		end
	end
	return false
end

local function clear_sixel()
	local region = state.sixel
	state.sixel = nil
	if region == nil then
		return
	end

	local sequence = visuals.pure.erase_region_sequence(region.row, region.col, region.width, region.height)
	if sequence ~= nil then
		write_tty(sequence)
	end
end

local function clear_current()
	state.generation = state.generation + 1
	clear_sixel()

	local id = state.id
	state.id = nil
	state.source = nil

	if id ~= nil and available() then
		pcall(vim.ui.img.del, id)
	end
end

---@param path string
---@param silent boolean?
---@return boolean
local function display(path, silent)
	if not state.enabled then
		return false
	end
	if not available() then
		if not silent then
			notify('vim.ui.img is unavailable; use a Neovim build with native image support and Kitty graphics support')
		end
		return false
	end

	local blob, read_error = read_png(path)
	if not blob then
		if not silent then
			notify(read_error or 'unable to load image')
		end
		return false
	end

	if state.source == path and state.id ~= nil then
		return true
	end

	clear_current()
	local ok, id = pcall(vim.ui.img.set, blob, image_options())
	if not ok or type(id) ~= 'number' then
		if not silent then
			notify('vim.ui.img.set failed: ' .. tostring(id))
		end
		return false
	end

	state.id = id
	state.source = path
	return true
end

---@return string?
local function markdown_image_path()
	local filetype = vim.bo.filetype
	if filetype ~= 'markdown' and filetype ~= 'markdown.mdx' then
		return nil
	end

	local line = api.nvim_get_current_line()
	local target = line:match('!%[[^%]]*%]%((.-)%)')
	if not target then
		return nil
	end

	target = vim.trim(target)
	target = target:match('^<([^>]+)>') or target:match('^([^%s]+)')
	if not target or not target:lower():match('%.png$') then
		return nil
	end

	return local_path(target)
end

---@return string? path to an image under the cursor, any chafa-readable format
local function markdown_viewable_path()
	local filetype = vim.bo.filetype
	if filetype ~= 'markdown' and filetype ~= 'markdown.mdx' then
		return nil
	end

	local line = api.nvim_get_current_line()
	local target = line:match('!%[[^%]]*%]%((.-)%)')
	if not target then
		return nil
	end

	target = vim.trim(target)
	target = target:match('^<([^>]+)>') or target:match('^([^%s]+)')
	if not target then
		return nil
	end
	local extension = target:lower():match('%.([a-z0-9]+)$')
	if not extension or not viewable_extensions[extension] then
		return nil
	end

	return local_path(target)
end

---@param path string
---@return table? dimensions {width,height}
local function image_dimensions(path)
	local output = fn.system({ 'identify', '-format', '%w %h', '--', path })
	if vim.v.shell_error ~= 0 then
		return nil
	end
	local width, height = vim.trim(output):match('^(%d+)%s+(%d+)')
	if width == nil or height == nil then
		return nil
	end
	return { width = tonumber(width), height = tonumber(height) }
end

---@param path string resolved image path
---@param silent boolean?
---@return boolean
local function display_sixel_path(path, silent)
	if fn.executable('chafa') ~= 1 then
		if not silent then
			notify('chafa is not installed; the Sixel view needs it')
		end
		return false
	end
	if fn.executable('identify') ~= 1 then
		if not silent then
			notify('ImageMagick identify is not installed; the Sixel view needs it to size the cell box')
		end
		return false
	end
	if fn.filereadable(path) ~= 1 then
		if not silent then
			notify('image is not readable: ' .. path)
		end
		return false
	end

	local options = image_options()
	local dimensions = image_dimensions(path)
	local box = nil
	if dimensions ~= nil then
		box = visuals.pure.cell_box(
			dimensions.width,
			dimensions.height,
			options.width,
			options.height,
			config.cell_width,
			config.cell_height
		)
	end
	box = box or { columns = options.width, rows = options.height }

	local temp_path = fn.tempname() .. '.sixel'
	local command = table.concat({
		'chafa',
		'--format',
		'sixels',
		'--colors',
		'full',
		'--font-ratio',
		string.format('%d/%d', config.cell_width, config.cell_height),
		'--size',
		string.format('%dx%d', box.columns, box.rows),
		'--scale',
		'max',
		'--polite',
		'on',
		'--',
		fn.shellescape(path),
		'>',
		fn.shellescape(temp_path),
	}, ' ')
	fn.system(command)
	if vim.v.shell_error ~= 0 or fn.filereadable(temp_path) ~= 1 then
		fn.delete(temp_path)
		if not silent then
			notify('chafa could not encode the image as Sixel: ' .. path)
		end
		return false
	end

	local ok, payload = pcall(fn.readblob, temp_path)
	fn.delete(temp_path)
	if not ok or type(payload) ~= 'string' then
		if not silent then
			notify('could not read the encoded Sixel payload for: ' .. path)
		end
		return false
	end

	local framed, frame_error = visuals.pure.sixel_frame(payload, options.row, options.col)
	if framed == nil then
		if not silent then
			notify(frame_error or 'could not frame the Sixel payload')
		end
		return false
	end

	clear_sixel()
	if not write_tty(framed) then
		if not silent then
			notify('could not resolve a writable terminal device for the direct Sixel write')
		end
		return false
	end

	state.sixel = {
		col = options.col,
		height = box.rows,
		path = path,
		row = options.row,
		width = box.columns,
	}
	return true
end

---@return string? path to the image to show in the Sixel fallback view
local function target_viewable_path()
	local name = api.nvim_buf_get_name(0)
	local extension = name:lower():match('%.([a-z0-9]+)$')
	if extension and viewable_extensions[extension] and fn.filereadable(name) == 1 then
		return name
	end
	return markdown_viewable_path()
end

---@param options table?
local function validate(options)
	if options == nil then
		return
	end
	assert(type(options) == 'table', 'image options must be a table')

	if options.enabled ~= nil then
		assert(type(options.enabled) == 'boolean', 'image.enabled must be a boolean')
	end
	for _, key in ipairs({ 'cell_height', 'cell_width', 'height', 'margin', 'row', 'width', 'zindex' }) do
		if options[key] ~= nil then
			assert(positive_integer(options[key]), 'image.' .. key .. ' must be a positive integer')
		end
	end
end

function M.clear()
	clear_current()
end

function M.refresh()
	if not state.enabled then
		return
	end

	local path = image_buffer_path() or markdown_image_path()
	if path then
		display(path, true)
	else
		clear_current()
	end
end

---@param path string?
function M.render(path)
	if path ~= nil then
		local resolved = local_path(path)
		if not resolved then
			notify('remote image URLs are not supported by the native preview')
			return
		end
		display(resolved)
		return
	end

	M.refresh()
end

function M.setup(options)
	validate(options)
	config = vim.tbl_deep_extend('force', vim.deepcopy(defaults), options or {})
	state.enabled = config.enabled

	api.nvim_create_user_command('ImagePreviewClear', M.clear, {
		desc = 'Clear native PNG image preview',
		force = true,
	})
	api.nvim_create_user_command('ImagePreviewRefresh', M.refresh, {
		desc = 'Refresh native PNG image preview',
		force = true,
	})
	api.nvim_create_user_command('ImagePreviewSixel', M.view_sixel, {
		desc = 'View image under cursor as Sixel via chafa (for terminals without Kitty graphics)',
		force = true,
	})
	api.nvim_create_user_command('ImagePreviewToggle', M.toggle, {
		desc = 'Toggle native PNG image preview',
		force = true,
	})
	api.nvim_create_user_command('ImagePreviewAnimate', function(command)
		visuals.animate_command(command.fargs)
	end, {
		complete = 'file',
		desc = 'Animate a GIF or sprite sheet as native truecolour half-block cells',
		force = true,
		nargs = '*',
	})
	api.nvim_create_user_command('ImagePreviewAnimateStop', function()
		visuals.stop_animation()
	end, {
		desc = 'Stop the native cell animation preview',
		force = true,
	})
	api.nvim_create_user_command('ImagePreviewAnimateToggle', function()
		visuals.toggle_animation()
	end, {
		desc = 'Pause or resume the native cell animation preview',
		force = true,
	})
	api.nvim_create_user_command('ImagePreviewTurntable', function(command)
		visuals.turntable_command(command.fargs)
	end, {
		complete = 'file',
		desc = 'Render a model offscreen with f3d and preview its turntable in native cells',
		force = true,
		nargs = '*',
	})

	if fn.maparg('<leader>iv', 'n') == '' then
		vim.keymap.set('n', '<leader>iv', M.view_sixel, {
			desc = 'View image under cursor as Sixel via chafa',
			silent = true,
		})
	end

	local group = api.nvim_create_augroup('NativeImagePreview', { clear = true })
	api.nvim_create_autocmd({ 'BufEnter', 'CursorMoved', 'VimResized', 'WinEnter' }, {
		group = group,
		callback = M.refresh,
		desc = 'Refresh native PNG image preview',
	})
	api.nvim_create_autocmd({ 'BufLeave', 'BufWipeout', 'WinLeave' }, {
		group = group,
		callback = M.clear,
		desc = 'Clear native PNG image preview',
	})
	api.nvim_create_autocmd({ 'BufLeave', 'BufWipeout', 'CursorMoved', 'TabLeave', 'VimLeavePre', 'WinLeave', 'WinScrolled' }, {
		group = group,
		callback = clear_sixel,
		desc = 'Erase direct-tty Sixel preview when the view changes or is left',
	})

	if state.enabled then
		M.refresh()
	end
end

function M.toggle()
	state.enabled = not state.enabled
	if state.enabled then
		M.refresh()
	else
		clear_current()
	end
end

---Render the image under the cursor (markdown image or image buffer)
---as Sixel graphics by encoding it with chafa to a temporary file and
---writing the payload directly to /dev/tty at the configured cell
---position. This is the fallback for terminals without Kitty graphics
---support (e.g. foot, which speaks Sixel only) where the native
---vim.ui.img preview cannot run. Animated GIFs render as their first
---frame here; use :ImagePreviewAnimate for motion.
function M.view_sixel()
	local path = target_viewable_path()
	if not path then
		notify('no viewable image under the cursor')
		return
	end
	display_sixel_path(path, false)
end

M._display_sixel_path = display_sixel_path
M._target_viewable_path = target_viewable_path

return M
