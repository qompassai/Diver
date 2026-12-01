-- Tests for dev.vulkan.spirv -- artefact resolution, tool argv,
-- staleness, scratch-header identity and the synchronous refusals.
-- Run from the config root:
--   nvim --headless -u NONE -i NONE -l tests/vulkan/vulkan_spirv.lua
-- Hermetic: no spirv tool is executed. The live tool runs (compile
-- set.frag on save, disassemble, reflect, stale plant) are covered
-- by the live primo trial in the lane record, not here.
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

local spirv = require('dev.vulkan.spirv')
assert(type(spirv.disassemble_buffer) == 'function', 'dev.vulkan.spirv must load')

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

local hash = ('ab'):rep(32)

-- Validation ------------------------------------------------------

check(
    'artifact_for_source appends .spv beside the source',
    spirv.artifact_for_source('/shaders/set.frag') == '/shaders/set.frag.spv'
)

local dis_argv = spirv.dis_argv('/shaders/set.frag.spv')
check(
    'dis_argv is spirv-dis over the artefact',
    #dis_argv == 2 and dis_argv[1] == 'spirv-dis' and dis_argv[2] == '/shaders/set.frag.spv'
)

local reflect_argv = spirv.reflect_argv('/shaders/set.frag.spv')
check(
    'reflect_argv is spirv-cross --reflect over the artefact',
    #reflect_argv == 3
        and reflect_argv[1] == 'spirv-cross'
        and reflect_argv[2] == '/shaders/set.frag.spv'
        and reflect_argv[3] == '--reflect'
)

check('is_stale: artefact older than source is stale', spirv.is_stale(200, 100) == true)

check(
    'is_stale: equal or newer artefact is fresh',
    spirv.is_stale(200, 200) == false and spirv.is_stale(200, 201) == false
)

local dis_header = spirv.header_lines('dis', '/shaders/set.frag.spv', hash, 328)
check(
    'dis header names artefact, sha256, size and the cosmetic-highlighting note',
    dis_header[2] == '-- artefact: /shaders/set.frag.spv'
        and dis_header[3] == '-- sha256: ' .. hash
        and dis_header[4] == '-- bytes: 328'
        and dis_header[5]:find('cosmetic', 1, true) ~= nil
)

-- Adversarial -----------------------------------------------------

check('is_stale: one second older is already stale', spirv.is_stale(200, 199) == true)

local reflect_header = spirv.header_lines('reflect', '/shaders/set.frag.spv', hash, 328)
check(
    'reflect header names spirv-cross and carries no disassembly claim',
    reflect_header[1]:find('spirv%-cross') ~= nil and reflect_header[1]:find('disassembly', 1, true) == nil
)

local mutated = spirv.dis_argv('/a.spv')
mutated[1] = 'mutated'
check('argv builders return a fresh table per call', spirv.dis_argv('/a.spv')[1] == 'spirv-dis')

local ok_invalid, err_invalid = spirv.disassemble_buffer(-1)
check(
    'invalid buffer is refused by name',
    ok_invalid == false and type(err_invalid) == 'string' and err_invalid:find('not valid', 1, true) ~= nil
)

local unnamed = vim.api.nvim_create_buf(false, true)
local ok_unnamed, err_unnamed = spirv.reflect_buffer(unnamed)
check(
    'unnamed buffer is refused by name',
    ok_unnamed == false and type(err_unnamed) == 'string' and err_unnamed:find('no file name', 1, true) ~= nil
)
vim.api.nvim_buf_delete(unnamed, { force = true })

local tmp = vim.fn.tempname() .. '.txt'
vim.fn.writefile({ 'not a shader' }, tmp)
vim.cmd.edit(vim.fn.fnameescape(tmp))
local ok_text, err_text = spirv.disassemble_buffer(vim.api.nvim_get_current_buf())
check(
    'non-shader buffer is refused by name',
    ok_text == false and type(err_text) == 'string' and err_text:find('not a shader or SPIR%-V') ~= nil
)
vim.fn.delete(tmp)

print(('vulkan_spirv: %d/%d passed'):format(total - failures, total))
os.exit(failures == 0 and 0 or 1)
