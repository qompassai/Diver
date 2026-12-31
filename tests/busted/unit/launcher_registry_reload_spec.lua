-- tests/busted/unit/launcher_registry_reload_spec.lua
-- Busted unit specs for launcher.registry reload-after-edit
-- (Leg F §5.4.2): the edit -> save -> reload loop reflects the new
-- file without a restart, and a broken save keeps the last-good
-- list. The BufWritePost autocmd wiring itself is asserted in
-- launcher_lifecycle_spec (setup level) and driven for real in the
-- p-stack session route.
-- Run from repo root: scripts/run-specs.sh (lua5.1 busted route).

local cjson = require('cjson')

_G.vim.json = {
	decode = function(text) return cjson.decode(text) end,
	encode = function(t) return cjson.encode(t) end,
}
_G.vim.fs = _G.vim.fs or {}
_G.vim.fs.joinpath = function(...) return table.concat({ ... }, '/') end
_G.vim.fs.dirname = function(path) return path:match('^(.*)/[^/]*$') or '/' end
_G.vim.fn.isdirectory = function(_) return 0 end
_G.vim.fn.filereadable = function(_) return 0 end
_G.vim.fn.mkdir = function(_) return 1 end

local registry = require('launcher.registry')

local PATH = '/tmp/launcher_reload_spec_apps.json'
local V1 = '{"version":1,"apps":[{"name":"Alpha","cmd":["alpha"],"config":"/c/a"}]}'
local V2 = '{"version":1,"apps":['
	.. '{"name":"Alpha","cmd":["alpha"],"config":"/c/a"},'
	.. '{"name":"Beta","cmd":["beta"],"config":"/c/b"}]}'

local function write_file(text)
	local file = assert(io.open(PATH, 'w'))
	file:write(text)
	file:close()
end

describe('launcher.registry reload after edit', function()
	setup(function()
		registry.set_path(PATH)
		write_file(V1)
		registry.load()
	end)

	it('reflects an added entry after reload, without restart', function()
		write_file(V2)
		local entries, err = registry.reload()
		assert.is_nil(err)
		assert.are.equal(2, #entries)
		assert.are.equal('Beta', entries[2].name)
	end)

	it('reflects a renamed entry after reload', function()
		write_file(V2:gsub('Beta', 'Gamma'))
		local entries, err = registry.reload()
		assert.is_nil(err)
		assert.are.equal('Gamma', entries[2].name)
	end)

	it('keeps the last-good list when the saved file is broken', function()
		write_file(V2)
		registry.reload()
		write_file('{"version":1,"apps":[{"name":"Dup","cmd":["d"],"config":"/c"},'
			.. '{"name":"Dup","cmd":["d"],"config":"/c"}]}')
		local entries, err = registry.reload()
		assert.is_string(err)
		assert.are.equal(2, #entries)
		assert.are.equal('Beta', entries[2].name)
	end)

	it('recovers on the next good save after a broken one', function()
		write_file('{broken')
		registry.reload()
		write_file(V1)
		local entries, err = registry.reload()
		assert.is_nil(err)
		assert.are.equal(1, #entries)
		assert.are.equal('Alpha', entries[1].name)
	end)
end)
