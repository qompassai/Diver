-- Snapshot each listed file (pre/), StyLua-format it from stdin (fmt/), then token-compare.
local root = '/home/phaedrus/.config/nvim/'
local args = {
    'stylua',
    '--syntax',
    'All',
    '--column-width',
    '120',
    '--indent-type',
    'Spaces',
    '--indent-width',
    '4',
    '--line-endings',
    'Unix',
    '--quote-style',
    'AutoPreferSingle',
    '--call-parentheses',
    'Always',
    '--collapse-simple-statement',
    'Never',
    '-',
}
local pairs_out = {}
for rel in io.lines(root .. '.hp_tmp/fmt_list.txt') do
    if rel ~= '' then
        local flat = rel:gsub('/', '__')
        local fh = assert(io.open(root .. rel, 'rb'))
        local src = fh:read('*a')
        fh:close()
        local pre = root .. '.hp_tmp/pre/' .. flat
        local fmt = root .. '.hp_tmp/fmt/' .. flat
        vim.fn.mkdir(root .. '.hp_tmp/pre', 'p')
        vim.fn.mkdir(root .. '.hp_tmp/fmt', 'p')
        local w = assert(io.open(pre, 'wb'))
        w:write(src)
        w:close()
        local res = vim.system(args, { stdin = src, text = false }):wait()
        assert(res.code == 0, rel .. ': stylua failed: ' .. tostring(res.stderr))
        local w2 = assert(io.open(fmt, 'wb'))
        w2:write(res.stdout)
        w2:close()
        pairs_out[#pairs_out + 1] = pre .. '\t' .. fmt
    end
end
vim.fn.writefile(pairs_out, root .. '.hp_tmp/tc_pairs.txt')
dofile(root .. '.hp_tmp/tc.lua')
