-- Byte-compare each live file in fmt_list.txt with its proven .hp_tmp/fmt/ output.
local root = '/home/phaedrus/.config/nvim/'
local function read(p)
    local fh = assert(io.open(p, 'rb'))
    local s = fh:read('*a')
    fh:close()
    return s
end
local out, same, differ = {}, 0, 0
for rel in io.lines(root .. '.hp_tmp/fmt_list.txt') do
    if rel ~= '' then
        local ok = read(root .. rel) == read(root .. '.hp_tmp/fmt/' .. rel:gsub('/', '__'))
        if ok then
            same = same + 1
        else
            differ = differ + 1
            out[#out + 1] = 'DIFFER ' .. rel
        end
    end
end
out[#out + 1] = ('live==proven: %d same, %d differ'):format(same, differ)
vim.fn.writefile(out, root .. '.hp_tmp/cmp_out.txt')
vim.cmd('qa!')
