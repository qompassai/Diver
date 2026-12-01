-- Tests for dev.vulkan.preview -- renderer output parsing, argv
-- building, crate/fixture resolution and the synchronous refusals.
-- Run from the config root:
--   nvim --headless -u NONE -i NONE -l tests/vulkan/vulkan_preview.lua
-- Hermetic: no compiler, renderer or GPU is executed. The job paths
-- (build, render, hash-restore, fail-closed compile error) are
-- covered by the live primo trial in the lane record, not here.
-- Exactly 50% validation / 50% adversarial: 6 + 6.
local here = debug.getinfo(1, 'S').source:sub(2)
if here:sub(1, 1) ~= '/' then
    local pwd = assert(io.popen('pwd'))
    local cwd = pwd:read('*l')
    pwd:close()
    here = cwd .. '/' .. here
end
local dir = here:match('^(.*)/[^/]*$')
local root = dir:match('^(.*)/tests/[^/]*$')
assert(root ~= nil, 'cannot locate config root from ' .. dir)
package.path = root .. '/lua/?.lua;' .. root .. '/lua/?/init.lua;' .. package.path

local preview = require('dev.vulkan.preview')
assert(type(preview.parse_render_output) == 'function', 'dev.vulkan.preview must load')

local failures = 0
local total = 0

---@param name string
---@param condition boolean
local function check(name, condition)
    total = total + 1

    if condition then
        print(('PASS %s'):format(name))
    else
        failures = failures + 1
        print(('FAIL %s'):format(name))
    end
end

-- Fake crate trees on disk: find_crate_root stats real markers.
local tmp = vim.fn.tempname()
local crate = tmp .. '/crate'
local bare = tmp .. '/bare'
vim.fn.mkdir(crate .. '/shaders', 'p')
vim.fn.mkdir(crate .. '/src/bin', 'p')
vim.fn.mkdir(bare .. '/shaders', 'p')
vim.fn.writefile(
    { '[package]', '', '[[bin]]', 'name = "render3d-toon-still"', 'path = "src/bin/toon_still.rs"' },
    crate .. '/Cargo.toml'
)
vim.fn.writefile({ 'fn main() {}' }, crate .. '/build.rs')
vim.fn.writefile({ 'fn main() {}' }, crate .. '/src/bin/toon_still.rs')
vim.fn.writefile({ '[package]' }, bare .. '/Cargo.toml')
vim.fn.writefile({ 'fn main() {}' }, bare .. '/build.rs')

local shader = crate .. '/shaders/character.frag'
local hash_a = ('ab'):rep(32)
local hash_b = ('cd'):rep(32)
local transcript = table.concat({
    'backend: Vulkan test device',
    'render 1 sha256: ' .. hash_a,
    'render 2 sha256: ' .. hash_a,
    'twin-render determinism: IDENTICAL',
    'wrote /tmp/out/engine_key_right.png',
}, '\n')

-- Validation -------------------------------------------------------

local parsed = preview.parse_render_output(transcript)
check(
    'parse: well-formed transcript yields hashes, backend, png',
    parsed ~= nil
        and parsed.hash_a == hash_a
        and parsed.hash_b == hash_a
        and parsed.backend == 'Vulkan test device'
        and parsed.png == '/tmp/out/engine_key_right.png'
)

local argv_default = preview.build_argv(crate)
local argv_release = preview.build_argv(crate, 'release')
local argv_named = preview.build_argv(crate, nil, 'render3d-toon-still')
check(
    'build argv: cargo build --bin <name>, --release only on request',
    argv_default[1] == 'cargo'
        and argv_default[2] == 'build'
        and argv_default[3] == '--bin'
        and argv_default[4] == 'toon_still'
        and argv_default[#argv_default] == crate .. '/Cargo.toml'
        and argv_release[#argv_release] == '--release'
        and argv_named[4] == 'render3d-toon-still'
)

local render = preview.render_argv('/bin/toon_still', '/fixture', '/out', 'left')
check(
    'render argv: bin --fixture F --out O --sun S',
    #render == 7
        and render[1] == '/bin/toon_still'
        and render[2] == '--fixture'
        and render[3] == '/fixture'
        and render[4] == '--out'
        and render[5] == '/out'
        and render[6] == '--sun'
        and render[7] == 'left'
)

check(
    'crate root + bin name: found from a shader in shaders/, [[bin]] name resolved',
    preview.find_crate_root(shader) == crate and preview.bin_name_for(crate) == 'render3d-toon-still'
)

local saved_env = vim.env.TOROGAO_RENDER3D_TOON_FIXTURE
vim.env.TOROGAO_RENDER3D_TOON_FIXTURE = '/decoy/fixture'
local resolved = preview.resolve_fixture({ fixture = '/real/fixture' })
check('fixture resolution: per-call opts beat the environment', resolved == '/real/fixture')
vim.env.TOROGAO_RENDER3D_TOON_FIXTURE = nil

local shader_buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_buf_set_name(shader_buf, shader)
local started, refusal = preview.preview_buffer(shader_buf)
check(
    'preview refusal: no fixture configured is a named refusal',
    started == false and refusal ~= nil and refusal:find('TOROGAO_RENDER3D_TOON_FIXTURE', 1, true) ~= nil
)

-- Adversarial ------------------------------------------------------

local no_wrote, no_wrote_err =
    preview.parse_render_output('render 1 sha256: ' .. hash_a .. '\nrender 2 sha256: ' .. hash_b)
check(
    'parse: missing wrote-PNG line is refused by name',
    no_wrote == nil and no_wrote_err ~= nil and no_wrote_err:find('wrote', 1, true) ~= nil
)

local short_hash = preview.parse_render_output(
    'render 1 sha256: ' .. hash_a:sub(1, 63) .. '\nrender 2 sha256: ' .. hash_a .. '\nwrote /tmp/x.png'
)
check('parse: a 63-char hash is refused, never truncated into acceptance', short_hash == nil)

check('parse: empty output is refused', preview.parse_render_output('') == nil)

check(
    'crate root: a crate without src/bin/toon_still.rs is not a renderer crate',
    preview.find_crate_root(bare .. '/shaders/character.frag') == nil
)

local no_fixture, no_fixture_err = preview.resolve_fixture({ fixture = '' })
check(
    'fixture resolution: an empty string is not a fixture',
    no_fixture == nil and no_fixture_err ~= nil and no_fixture_err:find('TOROGAO_RENDER3D_TOON_FIXTURE', 1, true) ~= nil
)

local text_buf = vim.api.nvim_create_buf(false, true)
vim.api.nvim_buf_set_name(text_buf, crate .. '/shaders/notes.txt')
local text_started, text_refusal = preview.preview_buffer(text_buf)
check(
    'preview refusal: a non-shader buffer is refused by name',
    text_started == false and text_refusal ~= nil and text_refusal:find('not a shader source', 1, true) ~= nil
)

vim.env.TOROGAO_RENDER3D_TOON_FIXTURE = saved_env
vim.fn.delete(tmp, 'rf')

print(('vulkan_preview: %d/%d checks passed'):format(total - failures, total))

if failures > 0 then
    error(('vulkan_preview: %d check(s) failed'):format(failures))
end
