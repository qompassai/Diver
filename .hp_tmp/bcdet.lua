-- Is stripped string.dump deterministic for the same source? Run 20 loads of one file.
local root = '/home/phaedrus/.config/nvim/'
local fh = assert(io.open(root .. '.hp_tmp/pre/tests__ai__ai_inference_speculative.lua', 'rb'))
local src = fh:read('*a')
fh:close()
local seen = {}
local distinct = 0
for _ = 1, 20 do
    local d = string.dump(assert(loadstring(src)), true)
    if not seen[d] then
        seen[d] = true
        distinct = distinct + 1
    end
end
vim.fn.writefile({ 'same-source distinct dumps over 20 loads: ' .. distinct }, root .. '.hp_tmp/bcdet_out.txt')
vim.cmd('qa!')
