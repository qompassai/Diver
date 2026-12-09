-- Post-startup LuaLS probe. For each listed file: edit it, wait for a lua_ls client,
-- wait for lua_ls to actually deliver diagnostics for that URI (push notification or
-- pull response, empty included), settle while it republishes, then record the count.
local root = '/home/phaedrus/.config/nvim/'
local list_path = root .. '.hp_tmp/list.txt'
local out_path = root .. '.hp_tmp/luals_out.txt'
local out = {}
local received = {} -- uri -> number of deliveries
local last_len = {} -- uri -> item count in the latest delivery (or 'unchanged')

local function wrap(method, uri_of, len_of)
    local orig = vim.lsp.handlers[method]
    vim.lsp.handlers[method] = function(err, result, ctx, config)
        local uri = uri_of(result, ctx)
        if uri then
            received[uri] = (received[uri] or 0) + 1
            last_len[uri] = len_of(result)
        end
        return orig(err, result, ctx, config)
    end
end
wrap('textDocument/publishDiagnostics', function(result)
    return result and result.uri
end, function(result)
    return result and result.diagnostics and #result.diagnostics or 'nil'
end)
wrap('textDocument/diagnostic', function(_, ctx)
    return ctx and ctx.params and ctx.params.textDocument and ctx.params.textDocument.uri
end, function(result)
    if result and result.kind == 'unchanged' then
        return 'unchanged'
    end
    return result and result.items and #result.items or 'nil'
end)

for rel in io.lines(list_path) do
    if rel ~= '' then
        vim.cmd('edit ' .. vim.fn.fnameescape(root .. rel))
        local bufnr = vim.api.nvim_get_current_buf()
        local uri = vim.uri_from_bufnr(bufnr)
        local attached = vim.wait(60000, function()
            return #vim.lsp.get_clients({ bufnr = bufnr, name = 'lua_ls' }) > 0
        end, 100)
        local got = vim.wait(15000, function()
            return (received[uri] or 0) > 0
        end, 100)
        vim.wait(1500)
        -- Settle: keep waiting while lua_ls is still redelivering (bounded 30 s).
        for _ = 1, 10 do
            local before = received[uri] or 0
            vim.wait(3000, function()
                return (received[uri] or 0) > before
            end, 100)
            if (received[uri] or 0) == before then
                break
            end
        end
        -- Positive completion: insert an in-memory canary (never written) and require a
        -- delivery that contains it; LuaLS publishes the whole per-file set, so every
        -- other diagnostic in that set is the file's real result.
        local first = vim.api.nvim_buf_get_lines(bufnr, 0, 1, false)[1] or ''
        local at = first:sub(1, 2) == '#!' and 1 or 0
        vim.api.nvim_buf_set_lines(bufnr, at, at, false, { 'local _ = hp_canary_undefined_global' })
        local function has_canary()
            for _, d in ipairs(vim.diagnostic.get(bufnr)) do
                if d.message:find('hp_canary_undefined_global', 1, true) then
                    return true
                end
            end
            return false
        end
        local canary = vim.wait(120000, has_canary, 100)
        vim.wait(1500)
        local diags = {}
        local canary_count = 0
        for _, d in ipairs(vim.diagnostic.get(bufnr)) do
            if d.message:find('hp_canary_undefined_global', 1, true) or d.lnum == at then
                canary_count = canary_count + 1
            else
                -- Map back to original line numbers (canary shifted lines below it).
                d.lnum = d.lnum > at and d.lnum - 1 or d.lnum
                diags[#diags + 1] = d
            end
        end
        vim.bo[bufnr].modified = false -- canary is never written
        table.insert(
            out,
            string.format(
                '%s attached=%s pre_delivered=%s canary_seen=%s canary_diags=%d count=%d',
                rel,
                tostring(attached),
                tostring(got),
                tostring(canary),
                canary_count,
                #diags
            )
        )
        for _, d in ipairs(diags) do
            table.insert(
                out,
                string.format(
                    '    %d:%d sev=%d [%s] %s %s',
                    d.lnum + 1,
                    d.col + 1,
                    d.severity,
                    tostring(d.source),
                    tostring(d.code),
                    (d.message:gsub('\n', ' '))
                )
            )
        end
    end
end
vim.fn.writefile(out, out_path)
vim.cmd('qa!')
