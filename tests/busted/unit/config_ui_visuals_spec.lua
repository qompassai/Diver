-- tests/busted/unit/config_ui_visuals_spec.lua
-- Busted unit specs for config.ui.visuals pure helpers (Tiger Style):
-- the cell-box math, sprite-sheet slicing, GIF delay bounding, Sixel
-- wire framing, ImageMagick pixel parsing, and half-block conversion
-- behind Diver's native visual previews. The split is kept at the
-- estate's 50/50 line: validation cases prove the intended shapes;
-- adversarial cases prove bad input fails closed instead of painting
-- garbage into a buffer or onto /dev/tty.
-- Run from repo root: busted --run=unit (or scripts/run-specs.sh).

local visuals = require('config.ui.visuals')
local pure = visuals.pure

describe('config.ui.visuals cell box (validation)', function()
	it('fits a landscape image into the box preserving aspect', function()
		local box = assert(pure.cell_box(320, 200, 42, 16, 8, 18))
		assert.are.equal(42, box.columns)
		assert.are.equal(11, box.rows)
		assert.are.equal(336, box.pixel_width)
		assert.are.equal(198, box.pixel_height)
	end)

	it('fits a portrait image by height instead of width', function()
		local box = assert(pure.cell_box(100, 400, 42, 16, 8, 18))
		assert.are.equal(16, box.rows)
		assert.are.equal(9, box.columns)
	end)

	it('scales a tiny image up to the box instead of returning zero size', function()
		local box = assert(pure.cell_box(1, 1, 42, 16, 8, 18))
		assert.are.equal(36, box.columns)
		assert.are.equal(16, box.rows)
	end)
end)

describe('config.ui.visuals sprite slicing (validation)', function()
	it('slices the first frame at the origin', function()
		local rect = assert(pure.frame_rect(128, 96, 4, 3, 0))
		assert.are.same({ column = 0, row = 0, x = 0, y = 0, width = 32, height = 32 }, rect)
	end)

	it('slices a middle frame by row and column', function()
		local rect = assert(pure.frame_rect(128, 96, 4, 3, 6))
		assert.are.same({ column = 2, row = 1, x = 64, y = 32, width = 32, height = 32 }, rect)
	end)

	it('distributes a non-divisible sheet without dropping edge pixels', function()
		local first = assert(pure.frame_rect(10, 10, 3, 3, 0))
		local last = assert(pure.frame_rect(10, 10, 3, 3, 8))
		assert.are.equal(3, first.width)
		assert.are.equal(6, last.x)
		assert.are.equal(4, last.width)
		assert.are.equal(10, last.x + last.width)
	end)

	it('samples frame indices evenly when a source exceeds the cap', function()
		assert.are.same({ 0, 24, 49, 74, 99 }, pure.frame_sample_indices(100, 5))
		assert.are.same({ 0, 1, 2 }, pure.frame_sample_indices(3, 48))
	end)
end)

describe('config.ui.visuals timing and Sixel framing (validation)', function()
	it('uses the 100 ms default for a missing or zero GIF delay', function()
		assert.are.equal(100, pure.frame_delay_ms(0))
		assert.are.equal(100, pure.frame_delay_ms(nil))
	end)

	it('honours a source delay above the fps cap floor', function()
		assert.are.equal(250, pure.frame_delay_ms(25))
	end)

	it('raises too-fast source delays to the 20 fps cap floor', function()
		assert.are.equal(50, pure.frame_delay_ms(1))
		assert.are.equal(50, pure.frame_delay_ms(2, 20))
	end)

	it('frames a Sixel payload with save, position, payload, restore', function()
		local payload = '\27Pq#0;2;0;0;0~\27\\\n'
		local framed = assert(pure.sixel_frame(payload, 2, 10))
		assert.are.equal('\27\55\27[2;10H\27Pq#0;2;0;0;0~\27\\\27\56', framed)
	end)

	it('extracts the DCS span from encoder terminal-management wrapping', function()
		local wrapped = '\27[?25l\27[?80l\27Pq#0;2;0;0;0~\27\\' .. '\n' .. '\27[?25h'
		local framed = assert(pure.sixel_frame(wrapped, 2, 10))
		assert.are.equal('\27\55\27[2;10H\27Pq#0;2;0;0;0~\27\\\27\56', framed)
	end)

	it('builds an erase sequence covering every row of the region', function()
		local sequence = assert(pure.erase_region_sequence(3, 5, 4, 2))
		assert.are.equal('\27\55\27[3;5H    \27[4;5H    \27\56', sequence)
	end)
end)

describe('config.ui.visuals pixel decoding (validation)', function()
	local sample = table.concat({
		'# ImageMagick pixel enumeration: 2,2,255,srgba',
		'0,0: (255,0,0,255)  #FF0000FF  srgba(255,0,0,1)',
		'1,0: (0,255,0,255)  #00FF00FF  srgba(0,255,0,1)',
		'0,1: (0,0,255,255)  #0000FFFF  srgba(0,0,255,1)',
		'1,1: (255,255,255,0)  #FFFFFF00  srgba(255,255,255,0)',
	}, '\n')

	it('parses RGBA pixel enumeration in row-major order', function()
		local pixels = assert(pure.parse_pixel_enumeration(sample, 2, 2))
		assert.are.equal(4, #pixels)
		assert.are.same({ r = 255, g = 0, b = 0, a = 255 }, pixels[1])
		assert.are.same({ r = 255, g = 255, b = 255, a = 0 }, pixels[4])
	end)

	it('defaults alpha to opaque for RGB enumeration lines', function()
		local pixels = assert(pure.parse_pixel_enumeration('0,0: (10,20,30)  #0A141E  srgb(10,20,30)', 1, 1))
		assert.are.same({ r = 10, g = 20, b = 30, a = 255 }, pixels[1])
	end)

	it('converts pixels to one half-block row with fg/bg colours', function()
		local pixels = assert(pure.parse_pixel_enumeration(sample, 2, 2))
		local frame = assert(pure.halfblock_frame(pixels, 2, 2))
		assert.are.equal(1, #frame.lines)
		assert.are.equal('\226\150\128\226\150\128', frame.lines[1])
		assert.are.same({ fg = '#FF0000', bg = '#0000FF' }, frame.colors[1][1])
		assert.are.same({ fg = '#00FF00', bg = '#000000' }, frame.colors[1][2])
	end)
end)

describe('config.ui.visuals (adversarial)', function()
	it('refuses a cell box with non-positive image dimensions', function()
		local box, err = pure.cell_box(0, 100, 42, 16, 8, 18)
		assert.is_nil(box)
		assert.are.equal('image dimensions must be positive numbers', err)
	end)

	it('refuses a sprite frame outside the grid', function()
		local rect, err = pure.frame_rect(128, 96, 4, 3, 12)
		assert.is_nil(rect)
		assert.are.equal('frame index is outside the sprite grid', err)
	end)

	it('refuses a negative sprite frame index', function()
		local rect, err = pure.frame_rect(128, 96, 4, 3, -1)
		assert.is_nil(rect)
		assert.is_truthy(err)
	end)

	it('refuses to frame a payload that is not a Sixel sequence', function()
		local framed, err = pure.sixel_frame('not a sixel payload', 1, 1)
		assert.is_nil(framed)
		assert.are.equal('payload is not a complete DCS Sixel sequence', err)
	end)

	it('refuses a Sixel payload with no DCS terminator', function()
		local framed, err = pure.sixel_frame('\27Pq#0;2;0;0;0~', 1, 1)
		assert.is_nil(framed)
		assert.are.equal('payload is not a complete DCS Sixel sequence', err)
	end)

	it('refuses an erase region with zero width', function()
		local sequence, err = pure.erase_region_sequence(1, 1, 0, 4)
		assert.is_nil(sequence)
		assert.are.equal('sixel erase region must use positive integer geometry', err)
	end)

	it('refuses an incomplete pixel enumeration', function()
		local pixels, err = pure.parse_pixel_enumeration('0,0: (1,2,3)  #010203  srgb(1,2,3)', 2, 2)
		assert.is_nil(pixels)
		assert.are.equal('pixel enumeration is incomplete', err)
	end)

	it('refuses a half-block conversion from an incomplete pixel array', function()
		local frame, err = pure.halfblock_frame({ { r = 0, g = 0, b = 0, a = 255 } }, 2, 2)
		assert.is_nil(frame)
		assert.are.equal('pixel array is incomplete', err)
	end)

	it('paints a fully transparent pair black on black, never as stale colour', function()
		local pixels = {
			{ r = 200, g = 100, b = 50, a = 0 },
			{ r = 200, g = 100, b = 50, a = 0 },
		}
		local frame = assert(pure.halfblock_frame(pixels, 1, 2))
		assert.are.same({ fg = '#000000', bg = '#000000' }, frame.colors[1][1])
	end)
end)
