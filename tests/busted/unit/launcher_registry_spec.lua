-- tests/busted/unit/launcher_registry_spec.lua
-- Busted unit specs for launcher.registry: load + validation
-- (Leg F §5.4.1). Validation cases prove the ruled shapes;
-- adversarial cases prove a malformed registry is refused with a
-- first-defect error instead of breaking the menu. The split is the
-- estate's 50/50 line.
-- Run from repo root: scripts/run-specs.sh (lua5.1 busted route).

local cjson = require('cjson')

-- Extend the minimal _G.vim stub (precedent: lang_rattle_spec).
_G.vim.json = {
	decode = function(text) return cjson.decode(text) end,
	encode = function(t) return cjson.encode(t) end,
}
_G.vim.fs = _G.vim.fs or {}
_G.vim.fs.joinpath = function(...) return table.concat({ ... }, '/') end
_G.vim.fs.dirname = function(path) return path:match('^(.*)/[^/]*$') or '/' end
_G.vim.fn.isdirectory = function(path) return path == '/tmp' and 1 or 0 end
_G.vim.fn.filereadable = function(_) return 0 end
_G.vim.fn.mkdir = function(_) return 1 end

local registry = require('launcher.registry')

local PATH = '/tmp/launcher_registry_spec_apps.json'

local function write_file(text)
	local file = assert(io.open(PATH, 'w'))
	file:write(text)
	file:close()
end

local function row(overrides)
	local entry = { name = 'X', cmd = { 'x' }, config = '/cfg/x.conf' }
	for key, value in pairs(overrides or {}) do
		entry[key] = value
	end
	return entry
end

describe('launcher.registry load (validation)', function()
	setup(function()
		registry.set_path(PATH)
	end)

	it('loads a valid file, entries in file order, defaults filled', function()
		write_file('{"version":1,"apps":['
			.. '{"name":"Btop","cmd":["btop"],"config":"/c/btop.conf","dir":"none"},'
			.. '{"name":"Lazygit","cmd":["lazygit"],"config":"/c/lg.yml"}]}')
		local entries, err = registry.load()
		assert.is_nil(err)
		assert.are.equal(2, #entries)
		assert.are.equal('Btop', entries[1].name)
		assert.are.equal('none', entries[1].dir)
		assert.are.equal('cwd', entries[2].dir)
		assert.is_false(entries[2].shell)
	end)

	it('treats a missing file as the empty first-run state, no error', function()
		os.remove(PATH)
		local entries, err = registry.load()
		assert.is_nil(err)
		assert.are.equal(0, #entries)
	end)

	it('creates no file on load (first-run contract)', function()
		os.remove(PATH)
		registry.load()
		assert.is_nil(io.open(PATH, 'r'))
	end)

	it('writes the skeleton only via ensure_skeleton, and it parses', function()
		os.remove(PATH)
		local ok, err = registry.ensure_skeleton()
		assert.is_true(ok, err)
		local entries, load_err = registry.load()
		assert.is_nil(load_err)
		assert.are.equal(0, #entries)
	end)
end)

describe('launcher.registry load (adversarial)', function()
	setup(function()
		registry.set_path(PATH)
		write_file('{"version":1,"apps":[{"name":"Good","cmd":["good"],"config":"/c/g"}]}')
		registry.load()
	end)

	it('keeps last-good on invalid JSON', function()
		write_file('{not json')
		local entries, err = registry.reload()
		assert.is_string(err)
		assert.are.equal(1, #entries)
		assert.are.equal('Good', entries[1].name)
	end)

	it('keeps last-good on a wrong version', function()
		write_file('{"version":2,"apps":[]}')
		local entries, err = registry.reload()
		assert.is_string(err)
		assert.are.equal('Good', entries[1].name)
	end)

	it('refuses a file over REGISTRY_FILE_BYTES_MAX without decoding', function()
		write_file(string.rep(' ', registry.bounds.REGISTRY_FILE_BYTES_MAX + 1))
		local entries, err = registry.reload()
		assert.is_string(err)
		assert.is_true(err:find('REGISTRY_FILE_BYTES_MAX') ~= nil)
		assert.are.equal('Good', entries[1].name)
	end)

	it('reports a directory at the registry path with its own wording', function()
		registry.set_path('/tmp')
		local _, err = registry.load()
		assert.is_string(err)
		assert.is_true(err:find('directory') ~= nil)
		registry.set_path(PATH)
	end)
end)

describe('launcher.registry validate_registry (adversarial)', function()
	local function refuses(apps)
		local ok, err = registry.pure.validate_registry(apps)
		assert.is_nil(ok)
		assert.is_string(err)
	end

	it('accepts an empty list (the skeleton)', function()
		assert.is_true((registry.pure.validate_registry({})))
	end)

	it('refuses a duplicate name', function()
		refuses({ row(), row() })
	end)

	it('refuses an empty name', function()
		refuses({ row({ name = '' }) })
	end)

	it('refuses an empty argv', function()
		refuses({ row({ cmd = {} }) })
	end)

	it('refuses a blank argv word', function()
		refuses({ row({ cmd = { '' } }) })
	end)

	it('refuses an unknown dir', function()
		refuses({ row({ dir = 'project' }) })
	end)

	it('refuses a missing config field', function()
		local entry = row()
		entry.config = nil
		refuses({ entry })
	end)

	it('refuses more apps than REGISTRY_COUNT_MAX', function()
		local apps = {}
		for i = 1, registry.bounds.REGISTRY_COUNT_MAX + 1 do
			apps[i] = row({ name = 'App' .. i })
		end
		refuses(apps)
	end)
end)
