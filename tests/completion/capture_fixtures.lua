-- Phase 1 fixture capture: same sites/servers as the Phase 0 harness, but
-- dumps the FULL trigger-fetch item list so the Phase 1 gates can replay the
-- banked Phase 0 traces against real items.
-- Run on primo, one server per process:
--   P1_SERVER=lua_ls|rust|wgsl|ts_ls P1_OUT=<path>.json \
--     nvim --headless -u NONE -l tests/completion/capture_fixtures.lua

local uv = vim.uv
local SERVER = assert(vim.env.P1_SERVER, 'P1_SERVER required')
local OUT = assert(vim.env.P1_OUT, 'P1_OUT required')
local HOME = vim.env.HOME

local CWD = vim.fn.getcwd()
local JOBS = {
  ts_ls = {
    cmd = { 'typescript-language-server', '--stdio' },
    root = CWD,
    file = CWD .. '/tests/completion/fixtures/ts_site.ts',
    filetype = 'typescript',
    anchor = 'charAt',
    ready_timeout_s = 120,
  },
  lua_ls = {
    cmd = { 'lua-language-server' },
    root = HOME .. '/.GH/Qompass/Diver',
    file = HOME .. '/.GH/Qompass/Diver/lua/utils/snippets.lua',
    filetype = 'lua',
    anchor = 'nvim_get_current_line',
    ready_timeout_s = 180,
  },
  rust = {
    cmd = { 'rust-analyzer' },
    root = HOME .. '/.GH/Qompass/fathom',
    file = HOME .. '/.GH/Qompass/fathom/crates/fathom-core/src/behaviour.rs',
    filetype = 'rust',
    anchor = 'unwrap_or',
    ready_timeout_s = 300,
  },
  wgsl = {
    cmd = { 'wgsl-analyzer' },
    root = HOME .. '/.GH/Qompass/LightShow/game',
    file = HOME .. '/.GH/Qompass/LightShow/game/assets/shaders/atmosphere.wgsl',
    filetype = 'wgsl',
    anchor = 'bottom_color',
    ready_timeout_s = 120,
  },
}
local job = assert(JOBS[SERVER], 'unknown server ' .. SERVER)

local function now_ms()
  return uv.hrtime() / 1e6
end

vim.cmd('edit ' .. vim.fn.fnameescape(job.file))
local bufnr = vim.api.nvim_get_current_buf()
vim.bo[bufnr].filetype = job.filetype

local client_id = vim.lsp.start({
  name = 'phase1_capture_' .. SERVER,
  cmd = job.cmd,
  root_dir = job.root,
  flags = { debounce_text_changes = 0 },
}, { bufnr = bufnr })
assert(client_id, 'vim.lsp.start failed')
local client = vim.lsp.get_client_by_id(client_id)
vim.wait(60000, function()
  return client.initialized or false
end, 200)

local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
local row, wstart
for i, line in ipairs(lines) do
  local s = line:find(job.anchor, 1, true)
  while s do
    if s > 1 and line:sub(s - 1, s - 1) == '.' then
      row, wstart = i - 1, s - 1
      break
    end
    s = line:find(job.anchor, s + 1, true)
  end
  if row then break end
end
assert(row, 'anchor site not found')
local wend0 = wstart + #job.anchor
local orig_line = lines[row + 1]
local cur_end = wend0

local function set_prefix(prefix)
  vim.api.nvim_buf_set_text(bufnr, row, wstart, row, cur_end, { prefix })
  cur_end = wstart + #prefix
  vim.api.nvim_win_set_cursor(0, { row + 1, cur_end })
  vim.wait(60, function()
        return false
    end, 10)
end

local function request(ctx)
  vim.api.nvim_win_set_cursor(0, { row + 1, cur_end })
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding or 'utf-16')
  params.context = ctx
  local resp = client:request_sync('textDocument/completion', params, 20000, bufnr)
  if not resp or not resp.result then
    return { count = -1, items = {}, incomplete = nil }
  end
  local result = resp.result
  if result.items then
    return { count = #result.items, items = result.items, incomplete = result.isIncomplete == true }
  end
  return { count = #result, items = result, incomplete = false }
end

-- readiness: real requests until the server answers with items
local t0 = now_ms()
local ready = false
while (now_ms() - t0) / 1000 < job.ready_timeout_s do
  local r = request({ triggerKind = 1 })
  if r.count and r.count > 0 then
    ready = true
    break
  end
  vim.wait(4000, function()
        return false
    end, 200)
end
assert(ready, 'server never returned items')

for _ = 1, 2 do
        request({ triggerKind = 1 })
    end
set_prefix('')
for _ = 1, 2 do
        request({ triggerKind = 2, triggerCharacter = '.' })
    end

-- capture: three trigger fetches, keep the largest (Phase 0 stability method)
local best
for _ = 1, 3 do
  set_prefix('')
  local r = request({ triggerKind = 2, triggerCharacter = '.' })
  if r.count > 0 and (not best or r.count > best.count) then
    best = r
  end
end
assert(best, 'no capture')
vim.api.nvim_buf_set_text(bufnr, row, 0, row, -1, { orig_line })

local out = {
  server = SERVER,
  anchor = job.anchor,
  file = job.file,
  site = { line_1based = row + 1, word_col_0based = wstart, line_text = orig_line },
  is_incomplete = best.incomplete,
  items = best.items,
}
local f = assert(io.open(OUT, 'w'))
f:write(vim.fn.json_encode(out))
f:close()
print(('CAPTURE %s done: items=%d incomplete=%s'):format(SERVER, #best.items, tostring(best.incomplete)))
vim.lsp.stop_client(client_id, true)
