-- #################################################################
-- ~/.config/nvim/lua/formatters/init.lua
-- Native Formatter Runner — Neovim 0.13+ / LuaJIT
-- SPDX-License-Identifier: Apache-2.0
-- #################################################################
---@source https://github.com/qompassai/diver
local api = vim.api
local uv = vim.uv
local fs = vim.fs
local M = {}

---@class FormatterContext
---@field bufnr integer
---@field filename string Original absolute filename; never a write target.
---@field filetype string
---@field root string
---@field cwd string
---@field input string Current pipeline text, encoded as UTF-8 with LF endings.
---@field tempfile? string Private copy for mode='tempfile'.
---@field shiftwidth integer
---@field expandtab boolean

---@class FormatterSpec
---@field cmd string|string[] Ordered executable candidates, not shell commands.
---@field args? string[]|fun(context: FormatterContext): string[]
---@field mode? 'stdin'|'tempfile'
---@field cwd? string|fun(context: FormatterContext): string
---@field env? table
---@field root_markers? string[]
---@field exit_codes? integer[]
---@field output? 'stdout'|'file'
---@field decode? fun(output: string, context: FormatterContext): string
---@field allow_empty? boolean Explicit permission to turn nonempty input into empty output.
---@field automatic? boolean Permit use in default chains and on save.
---@field extension? string Tempfile extension for unnamed buffers.
---@field pre_transform? fun(text: string): string Pure text transform, runs once
--- before this stage's argv/context are built.

---@class FormatterRunOptions
---@field bufnr? integer
---@field names? string[] Explicit sequential formatter names.
---@field async? boolean Default true; false waits within timeout_ms.
---@field timeout_ms? integer Total deadline for all stages, not per stage.
---@field lsp? 'fallback'|'never'|'only'
---@field notify? boolean
---@field automatic? boolean Internal/on-save use; respects automatic=false.

M.options = {
    blackd_url = 'http://127.0.0.1:45484/',
    enabled = true,
    format_on_save = false,
    lsp = 'fallback',
    lsp_preference = { 'stylua_ls', 'biome_ls', 'ruff_ls', 'clangd_ls', 'gop_ls', 'rustana_ls' },
    max_input_bytes = 2 * 1024 * 1024,
    max_lsp_edits = 10000,
    max_output_bytes = 4 * 1024 * 1024,
    max_stderr_bytes = 128 * 1024,
    preserve_eol = true,
    save_timeout_ms = 1500,
    sql_language = 'sql',
    timeout_ms = 3000,
}

---@type table<string, FormatterSpec>
M.definitions = {}
---@type table<string, string>
M.load_errors = {}
---@type table<string, string>
M.module_sources = {
    ['aiken_fmt'] = 'formatters.aiken_fmt',
    ['air'] = 'formatters.air',
    ['alejandra'] = 'formatters.alejandra',
    ['autopep8'] = 'formatters.autopep8',
    ['awkfmt'] = 'formatters.awkfmt',
    ['bean_format'] = 'formatters.bean_format',
    --[[
  ['bibclean'] = 'formatters.bibclean',
  --]]
    ['bibtex_tidy'] = 'formatters.bibtex_tidy',
    ['bicep_format'] = 'formatters.bicep_format',
    ['biome'] = 'formatters.biome',
    ['black'] = 'formatters.black',
    ['blackd'] = 'formatters.blackd',
    ['brittany'] = 'formatters.brittany',
    ['buf_format'] = 'formatters.buf_format',
    ['buildifier'] = 'formatters.buildifier',
    ['cabal_fmt'] = 'formatters.cabal_fmt',
    ['cl_format'] = 'formatters.cl_format',
    ['clang_format'] = 'formatters.clang_format',
    ['cljfmt'] = 'formatters.cljfmt',
    ['cmake_format'] = 'formatters.cmake_format',
    ['cookstyle'] = 'formatters.cookstyle',
    ['crystal_format'] = 'formatters.crystal_format',
    ['csharpier'] = 'formatters.csharpier',
    ['css-beautify'] = 'formatters.css-beautify',
    ['cue_fmt'] = 'formatters.cue_fmt',
    ['dart_format'] = 'formatters.dart_format',
    ['deno_fmt'] = 'formatters.deno_fmt',
    ['dfmt'] = 'formatters.dfmt',
    ['dhall_format'] = 'formatters.dhall_format',
    ['djlint'] = 'formatters.djlint',
    ['docstrfmt'] = 'formatters.docstrfmt',
    ['dprint'] = 'formatters.dprint',
    ['efmt'] = 'formatters.efmt',
    ['elm_format'] = 'formatters.elm_format',
    ['erb_formatter'] = 'formatters.erb_formatter',
    ['erlfmt'] = 'formatters.erlfmt',
    ['fantomas'] = 'formatters.fantomas',
    ['findent'] = 'formatters.findent',
    ['fish_indent'] = 'formatters.fish_indent',
    ['fnlfmt'] = 'formatters.fnlfmt',
    ['forge_fmt'] = 'formatters.forge_fmt',
    ['fourmolu'] = 'formatters.fourmolu',
    ['fprettify'] = 'formatters.fprettify',
    ['gdformat'] = 'formatters.gdformat',
    ['gleam_format'] = 'formatters.gleam_format',
    ['gofmt'] = 'formatters.gofmt',
    ['gofumpt'] = 'formatters.gofumpt',
    ['goimports'] = 'formatters.goimports',
    ['google_java_format'] = 'formatters.google_java_format',
    ['grain_format'] = 'formatters.grain_format',
    ['hclfmt'] = 'formatters.hclfmt',
    ['hledger_fmt'] = 'formatters.hledger_fmt',
    ['htmlbeautify'] = 'formatters.htmlbeautify',
    ['janet_format'] = 'formatters.janet_format',
    ['jq'] = 'formatters.jq',
    ['jsonnetfmt'] = 'formatters.jsonnetfmt',
    ['julia_formatter'] = 'formatters.julia_formatter',
    ['just_fmt'] = 'formatters.just_fmt',
    ['kcl_fmt'] = 'formatters.kcl_fmt',
    ['ktfmt'] = 'formatters.ktfmt',
    ['ktlint'] = 'formatters.ktlint',
    ['kulala_fmt'] = 'formatters.kulala_fmt',
    ['latexindent'] = 'formatters.latexindent',
    ['mago_format'] = 'formatters.mago_format',
    ['mbake'] = 'formatters.mbake',
    ['mdformat'] = 'formatters.mdformat',
    ['mh_style'] = 'formatters.mh_style',
    ['mix_format'] = 'formatters.mix_format',
    ['muon_fmt'] = 'formatters.muon_fmt',
    ['nginxfmt'] = 'formatters.nginxfmt',
    ['nickel_format'] = 'formatters.nickel_format',
    ['nimpretty'] = 'formatters.nimpretty',
    ['nixfmt'] = 'formatters.nixfmt',
    ['nixpkgs_fmt'] = 'formatters.nixpkgs_fmt',
    ['nomad_fmt'] = 'formatters.nomad_fmt',
    ['nufmt'] = 'formatters.nufmt',
    ['ocamlformat'] = 'formatters.ocamlformat',
    ['opa_fmt'] = 'formatters.opa_fmt',
    ['ormolu'] = 'formatters.ormolu',
    ['packer_fmt'] = 'formatters.packer_fmt',
    ['panache'] = 'formatters.panache',
    ['perltidy'] = 'formatters.perltidy',
    ['pg_format'] = 'formatters.pg_format',
    ['phpcbf'] = 'formatters.phpcbf',
    ['phpcsfixer'] = 'formatters.phpcsfixer',
    ['pint'] = 'formatters.pint',
    ['powershell_formatter'] = 'formatters.powershell_formatter',
    ['prettier'] = 'formatters.prettier',
    ['prettierd'] = 'formatters.prettierd',
    ['ptop'] = 'formatters.ptop',
    ['puppet_lint_fix'] = 'formatters.puppet_lint_fix',
    ['purs_tidy'] = 'formatters.purs_tidy',
    ['qmlformat'] = 'formatters.qmlformat',
    ['raco_fmt'] = 'formatters.raco_fmt',
    ['refmt'] = 'formatters.refmt',
    ['rescript_format'] = 'formatters.rescript_format',
    ['robotidy'] = 'formatters.robotidy',
    ['rubocop'] = 'formatters.rubocop',
    ['rubyfmt'] = 'formatters.rubyfmt',
    ['ruff_format'] = 'formatters.ruff_format',
    ['rumdl_fmt'] = 'formatters.rumdl_fmt',
    ['rustfmt'] = 'formatters.rustfmt',
    ['scalafmt'] = 'formatters.scalafmt',
    ['scarb_fmt'] = 'formatters.scarb_fmt',
    ['schemat'] = 'formatters.schemat',
    ['shellcheck_braces'] = 'formatters.shellcheck_braces',
    ['shellharden'] = 'formatters.shellharden',
    ['shfmt'] = 'formatters.shfmt',
    ['snakefmt'] = 'formatters.snakefmt',
    ['sql-formatter'] = 'formatters.sql-formatter',
    ['sqlfluff'] = 'formatters.sqlfluff',
    ['sqruff'] = 'formatters.sqruff',
    ['standardrb'] = 'formatters.standardrb',
    ['styler'] = 'formatters.styler',
    ['stylua'] = 'formatters.stylua',
    ['superhtml'] = 'formatters.superhtml',
    ['swift_format'] = 'formatters.swift_format',
    ['swiftformat'] = 'formatters.swiftformat',
    ['taplo'] = 'formatters.taplo',
    ['templ_fmt'] = 'formatters.templ_fmt',
    ['terraform_fmt'] = 'formatters.terraform_fmt',
    ['tex_fmt'] = 'formatters.tex_fmt',
    ['tofu_fmt'] = 'formatters.tofu_fmt',
    ['tombi'] = 'formatters.tombi',
    ['twig_cs_fixer'] = 'formatters.twig_cs_fixer',
    ['typstfmt'] = 'formatters.typstfmt',
    ['typstyle'] = 'formatters.typstyle',
    ['uncrustify'] = 'formatters.uncrustify',
    ['v_fmt'] = 'formatters.v_fmt',
    ['verible_verilog_format'] = 'formatters.verible_verilog_format',
    ['vsg'] = 'formatters.vsg',
    ['wgslfmt'] = 'formatters.wgslfmt',
    ['xmlformat'] = 'formatters.xmlformat',
    ['xmllint'] = 'formatters.xmllint',
    ['yamlfmt'] = 'formatters.yamlfmt',
    ['yapf'] = 'formatters.yapf',
    ['zig_fmt'] = 'formatters.zig_fmt',
    ['zprint'] = 'formatters.zprint',
}

-- Outer entries are sequential stages. A nested list chooses the first available
-- alternative; it does NOT run every competing formatter. Missing future modules
-- are inactive. Go intentionally runs goimports and then gofumpt/gofmt.
---@type table<string, (string|string[])[]>
M.formatters_by_ft = {
    ['aiken'] = { 'aiken_fmt' },
    ['astro'] = { 'prettierd', 'prettier' },
    ['awk'] = { 'awkfmt' },
    ['bash'] = { 'shfmt', 'shellcheck_braces' },
    ['beancount'] = { 'bean_format' },
    ['bib'] = { 'bibtex_tidy' },
    ['bicep'] = { 'bicep_format' },
    ['bzl'] = { 'buildifier' },
    ['bzlmod'] = { 'buildifier' },
    ['c'] = { 'clang_format', 'uncrustify' },
    ['cabal'] = { 'cabal_fmt' },
    ['cairo'] = { 'scarb_fmt' },
    ['clojure'] = { 'cljfmt', 'zprint' },
    ['cmake'] = { 'cmake_format' },
    ['commonlisp'] = { 'cl_format' },
    ['cpp'] = { 'clang_format', 'uncrustify' },
    ['crystal'] = { 'crystal_format' },
    ['cs'] = { 'csharpier' },
    ['cuda'] = { 'clang_format' },
    ['cue'] = { 'cue_fmt' },
    ['d'] = { 'dfmt' },
    ['dart'] = { 'dart_format' },
    ['dhall'] = { 'dhall_format' },
    ['dlang'] = { 'dfmt' },
    ['dockerfile'] = { 'dprint' },
    ['eelixir'] = { 'mix_format' },
    ['elixir'] = { 'mix_format' },
    ['elm'] = { 'elm_format' },
    ['erlang'] = { 'erlfmt', 'efmt' },
    ['eruby'] = { 'erb_formatter', 'htmlbeautify' },
    ['fennel'] = { 'fnlfmt' },
    ['fish'] = { 'fish_indent' },
    ['fortran'] = { 'fprettify', 'findent' },
    ['fsharp'] = { 'fantomas' },
    ['gdscript'] = { 'gdformat' },
    ['gleam'] = { 'gleam_format' },
    ['glsl'] = { 'clang_format' },
    ['go'] = { 'goimports', { 'gofumpt', 'gofmt' } },
    ['grain'] = { 'grain_format' },
    ['graphql'] = { 'prettierd', 'prettier' },
    ['haskell'] = { 'fourmolu', 'ormolu', 'brittany' },
    ['hcl'] = { 'hclfmt', 'packer_fmt' },
    ['heex'] = { 'mix_format' },
    ['hledger'] = { 'hledger_fmt' },
    ['hlsl'] = { 'clang_format' },
    ['html'] = { 'prettierd', 'prettier', 'superhtml' },
    ['htmlangular'] = { 'prettierd', 'prettier' },
    ['htmldjango'] = { 'djlint' },
    ['htmljinja'] = { 'djlint' },
    ['http'] = { 'kulala_fmt' },
    ['janet'] = { 'janet_format' },
    ['java'] = { 'google_java_format', 'clang_format' },
    ['javascript'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
    ['javascriptreact'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
    ['jinja'] = { 'djlint' },
    ['json'] = { 'biome', 'prettierd', 'prettier', 'jq' },
    ['json5'] = { 'prettierd', 'prettier' },
    ['jsonc'] = { 'biome', 'prettierd', 'prettier' },
    ['jsonnet'] = { 'jsonnetfmt' },
    ['julia'] = { 'julia_formatter' },
    ['just'] = { 'just_fmt' },
    ['kcl'] = { 'kcl_fmt' },
    ['kotlin'] = { 'ktfmt', 'ktlint' },
    ['latex'] = { 'latexindent', 'tex_fmt' },
    ['ledger'] = { 'hledger_fmt' },
    ['less'] = { 'prettierd', 'prettier' },
    ['liquid'] = { 'prettier' },
    ['lua'] = { 'stylua' },
    ['luau'] = { 'stylua' },
    ['make'] = { 'mbake' },
    ['markdown'] = { 'rumdl_fmt', 'prettierd', 'prettier', 'mdformat', 'panache' },
    ['matlab'] = { 'mh_style' },
    ['mdx'] = { 'prettierd', 'prettier' },
    ['meson'] = { 'muon_fmt' },
    ['nginx'] = { 'nginxfmt' },
    ['nomad'] = { 'nomad_fmt' },
    ['nickel'] = { 'nickel_format' },
    ['nim'] = { 'nimpretty' },
    ['nix'] = { 'alejandra', 'nixfmt', 'nixpkgs_fmt' },
    ['nushell'] = { 'nufmt' },
    ['objc'] = { 'clang_format' },
    ['objcpp'] = { 'clang_format' },
    ['ocaml'] = { 'ocamlformat' },
    ['ocamlinterface'] = { 'ocamlformat' },
    ['opencl'] = { 'clang_format' },
    ['pascal'] = { 'ptop' },
    ['perl'] = { 'perltidy' },
    ['php'] = { 'phpcsfixer', 'mago_format', 'pint', 'phpcbf' },
    ['plaintex'] = { 'latexindent', 'tex_fmt' },
    ['proto'] = { 'buf_format', 'clang_format' },
    ['ps1'] = { 'powershell_formatter' },
    ['puppet'] = { 'puppet_lint_fix' },
    ['purescript'] = { 'purs_tidy' },
    ['python'] = { 'ruff_format', 'blackd', 'black', 'yapf', 'autopep8' },
    ['qml'] = { 'qmlformat' },
    ['r'] = { 'air', 'styler' },
    ['racket'] = { 'raco_fmt' },
    ['reason'] = { 'refmt' },
    ['rego'] = { 'opa_fmt' },
    ['rescript'] = { 'rescript_format' },
    ['robot'] = { 'robotidy' },
    ['rst'] = { 'docstrfmt' },
    ['ruby'] = { 'cookstyle', 'rubocop', 'standardrb', 'rubyfmt' },
    ['rust'] = { 'rustfmt' },
    ['sbt'] = { 'scalafmt' },
    ['scala'] = { 'scalafmt' },
    ['scheme'] = { 'schemat' },
    ['scss'] = { 'prettierd', 'prettier' },
    ['sh'] = { 'shfmt', 'shellcheck_braces' },
    ['snakemake'] = { 'snakefmt' },
    ['solidity'] = { 'forge_fmt', 'prettier' },
    ['sql'] = { 'sql-formatter', 'sqlfluff', 'sqruff', 'pg_format' },
    ['starlark'] = { 'buildifier' },
    ['svelte'] = { 'prettierd', 'prettier' },
    ['svg'] = { 'prettierd', 'prettier', 'xmlformat' },
    ['swift'] = { 'swift_format', 'swiftformat' },
    ['systemverilog'] = { 'verible_verilog_format' },
    ['templ'] = { 'templ_fmt' },
    ['terraform'] = { 'terraform_fmt', 'tofu_fmt' },
    ['terraform-vars'] = { 'terraform_fmt', 'tofu_fmt' },
    ['tex'] = { 'latexindent', 'tex_fmt' },
    ['toml'] = { 'taplo', 'tombi' },
    ['twig'] = { 'twig_cs_fixer', 'prettier' },
    ['typescript'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
    ['typescriptreact'] = { 'biome', 'prettierd', 'prettier', 'deno_fmt' },
    ['typst'] = { 'typstyle', 'typstfmt' },
    ['v'] = { 'v_fmt' },
    ['verilog'] = { 'verible_verilog_format' },
    ['vhdl'] = { 'vsg' },
    ['vue'] = { 'prettierd', 'prettier' },
    ['wgsl'] = { 'wgslfmt' },
    ['xml'] = { 'xmlformat', 'xmllint' },
    ['yaml'] = { 'yamlfmt', 'prettierd', 'prettier' },
    ['zig'] = { 'zig_fmt' },
}

M.manual_formatters = {
    shellharden = true,
}

local function current(bufnr)
    if not bufnr or bufnr == 0 then
        return api.nvim_get_current_buf()
    end
    return bufnr
end

local function executable(candidates)
    if type(candidates) == 'string' then
        candidates = { candidates }
    end
    for _, candidate in ipairs(candidates or {}) do
        if type(candidate) == 'string' and vim.fn.executable(candidate) == 1 then
            return vim.fn.exepath(candidate)
        end
    end
end

local function message(value)
    return tostring(value):gsub('[%z\1-\31\127]', ' '):sub(1, 4096)
end

local function name_valid(name)
    return type(name) == 'string' and name:match('^[%w_-]+$') ~= nil
end

local function notify(text, level)
    vim.notify(text, level or vim.log.levels.INFO, { title = 'Native formatters' })
end

local function positive(value)
    return type(value) == 'number' and value > 0 and value == math.floor(value)
end

local function readable(path)
    local stat = uv.fs_stat(path)
    return stat and stat.type == 'file'
end

---@param name string
---@param definition FormatterSpec
function M.register(name, definition)
    assert(name_valid(name), 'Invalid formatter name')
    assert(type(definition) == 'table' and definition.cmd, 'Formatter requires cmd')
    local commands = type(definition.cmd) == 'string' and { definition.cmd } or definition.cmd
    assert(
        type(commands) == 'table' and vim.islist(commands) and #commands > 0,
        'cmd must be a string or nonempty candidate list'
    )
    for _, command in ipairs(commands) do
        assert(type(command) == 'string' and command ~= '' and not command:find('%z'), 'Invalid formatter executable')
    end
    assert(
        rawget(definition, 'parser') == nil and rawget(definition, 'ignore_exitcode') == nil,
        'Legacy linter/fixer spec: use FormatterSpec and explicit exit_codes'
    )
    assert(
        rawget(definition, 'stdin') == nil and rawget(definition, 'append_fname') == nil,
        'Use mode and explicit argv paths instead of legacy stdin/append_fname'
    )
    assert(definition.mode == nil or definition.mode == 'stdin' or definition.mode == 'tempfile', 'Invalid mode')
    assert(definition.output == nil or definition.output == 'stdout' or definition.output == 'file', 'Invalid output')
    assert(definition.output ~= 'file' or definition.mode == 'tempfile', 'File output requires a private tempfile')
    M.definitions[name] = definition
    M.load_errors[name] = nil
end

local loaded = {}
---@param name string
---@return FormatterSpec?
function M.get_definition(name)
    if not name_valid(name) then
        return nil
    end
    local source = M.module_sources[name] or ('formatters.' .. name)
    if not loaded[name] then
        local path = source:gsub('%.', '/')
        local exists = package.preload[source] ~= nil
            or package.loaded[source] ~= nil
            or #api.nvim_get_runtime_file('lua/' .. path .. '.lua', false) > 0
            or #api.nvim_get_runtime_file('lua/' .. path .. '/init.lua', false) > 0
        if exists then
            loaded[name] = true
            local ok, definition = pcall(require, source)
            if ok then
                ok, definition = pcall(M.register, name, definition)
            end
            if not ok then
                M.load_errors[name] = message(definition)
                return nil
            end
        end
    end
    if M.load_errors[name] then
        return nil
    end
    return M.definitions[name]
end

local function available(name, automatic)
    local definition = M.get_definition(name)
    if not definition then
        return nil
    end
    if automatic and (definition.automatic == false or M.manual_formatters[name]) then
        return nil
    end
    local cmd = executable(definition.cmd)
    if cmd then
        return { name = name, definition = definition, cmd = cmd }
    end
end

local function context_for(bufnr, definition, input)
    local filename = api.nvim_buf_get_name(bufnr)
    local cwd = vim.fn.getcwd()
    local markers = definition.root_markers or { '.git', 'package.json', 'composer.json', 'go.mod', 'pyproject.toml' }
    local root = filename ~= '' and fs.root(filename, markers) or nil
    root = root or (filename ~= '' and fs.dirname(filename)) or cwd
    local width = vim.bo[bufnr].shiftwidth
    local context = {
        bufnr = bufnr,
        filename = filename,
        filetype = vim.bo[bufnr].filetype,
        root = root,
        cwd = root,
        input = input,
        shiftwidth = width == 0 and vim.bo[bufnr].tabstop or width,
        expandtab = vim.bo[bufnr].expandtab,
    }
    local specified = definition.cwd
    if type(specified) == 'function' then
        context.cwd = specified(context)
    elseif type(specified) == 'string' then
        context.cwd = specified
    end
    assert(type(context.cwd) == 'string' and vim.fn.isdirectory(context.cwd) == 1, 'Formatter cwd is not a directory')
    return context
end

local function select_steps(bufnr, names, automatic)
    local steps = {}
    if names then
        assert(type(names) == 'table' and #names > 0, 'Explicit formatter list must not be empty')
        for _, name in ipairs(names) do
            local step = available(name, automatic)
            assert(step, M.load_errors[name] or ('Formatter unavailable: ' .. tostring(name)))
            steps[#steps + 1] = step
        end
    else
        for _, entry in ipairs(M.formatters_by_ft[vim.bo[bufnr].filetype] or {}) do
            ---@type string[] entry is a name or a fallback chain of names
            local chain = type(entry) == 'table' and entry or { entry }
            for _, name in ipairs(chain) do
                local step = available(name, true)
                if step then
                    steps[#steps + 1] = step
                    break
                end
            end
        end
    end
    return steps
end

local function snapshot(bufnr)
    assert(api.nvim_buf_is_valid(bufnr) and api.nvim_buf_is_loaded(bufnr), 'Buffer is not loaded')
    local bo = vim.bo[bufnr]
    assert(
        bo.buftype == '' and bo.modifiable and not bo.readonly and not bo.binary,
        'Buffer is not eligible for formatting'
    )
    assert(
        api.nvim_buf_get_offset(bufnr, api.nvim_buf_line_count(bufnr)) <= M.options.max_input_bytes,
        'Buffer exceeds formatter input limit'
    )
    local lines = api.nvim_buf_get_lines(bufnr, 0, -1, false)
    for _, line in ipairs(lines) do
        assert(not line:find('[%z\n]'), 'Binary/NUL buffer cannot be formatted')
    end
    local text = table.concat(lines, '\n') .. (bo.endofline and '\n' or '')
    assert(#text <= M.options.max_input_bytes, 'Buffer exceeds formatter input limit')
    return {
        bomb = bo.bomb,
        encoding = bo.fileencoding,
        eol = bo.endofline,
        fileformat = bo.fileformat,
        filename = api.nvim_buf_get_name(bufnr),
        filetype = bo.filetype,
        lines = lines,
        text = text,
        tick = api.nvim_buf_get_changedtick(bufnr),
    }
end

local jobs = {}
local sequence = 0
local function cleanup_temp(job)
    if job.tempfile then
        uv.fs_unlink(job.tempfile)
        job.tempfile = nil
    end
    if job.tempdir then
        uv.fs_rmdir(job.tempdir)
        job.tempdir = nil
    end
end

local function finish(job, status, detail)
    if job.done then
        return
    end
    job.done, job.status, job.error = true, status, detail
    if job.timer and not job.timer:is_closing() then
        job.timer:stop()
        job.timer:close()
    end
    if jobs[job.bufnr] == job then
        jobs[job.bufnr] = nil
    end
    if not job.proc then
        cleanup_temp(job)
    end
    if job.opts.notify ~= false and detail and status ~= 'cancelled' then
        notify(message(detail), status == 'stale' and vim.log.levels.WARN or vim.log.levels.ERROR)
    end
    if job.callback then
        local ok, error_text = pcall(job.callback, job)
        if not ok then
            notify(message(error_text), vim.log.levels.ERROR)
        end
    end
end

local function cancel(job, reason)
    if not job or job.done then
        return
    end
    if job.proc then
        pcall(job.proc.kill, job.proc, 9)
    end
    if job.client and job.request_id then
        pcall(job.client.cancel_request, job.client, job.request_id)
    end
    finish(
        job,
        reason == 'timeout' and 'timeout' or 'cancelled',
        reason == 'timeout' and 'Formatting deadline exceeded' or nil
    )
end

local function fresh(job)
    local b, s = job.bufnr, job.snapshot
    return api.nvim_buf_is_valid(b)
        and api.nvim_buf_is_loaded(b)
        and api.nvim_buf_get_changedtick(b) == s.tick
        and api.nvim_buf_get_name(b) == s.filename
        and vim.bo[b].filetype == s.filetype
        and vim.bo[b].endofline == s.eol
        and vim.bo[b].fileformat == s.fileformat
        and vim.bo[b].fileencoding == s.encoding
        and vim.bo[b].bomb == s.bomb
        and vim.bo[b].modifiable
        and not vim.bo[b].readonly
end

function M.stop(bufnr)
    cancel(jobs[current(bufnr)], 'cancelled')
end

local function output_lines(text)
    assert(type(text) == 'string' and not text:find('%z'), 'Formatter produced invalid/binary text')
    text = text:gsub('\r\n', '\n')
    assert(not text:find('\r'), 'Formatter produced unsupported bare CR text')
    assert(#text <= M.options.max_output_bytes, 'Formatter output exceeds limit')
    local eol = text:sub(-1) == '\n'
    if eol then
        text = text:sub(1, -2)
    end
    return vim.split(text, '\n', { plain = true }), eol
end

local function apply(job)
    if job.done then
        return
    end
    if not fresh(job) then
        finish(job, 'stale', 'Buffer changed while formatting; result discarded')
        return
    end
    local ok, detail = pcall(function()
        local lines, eol = output_lines(job.text)
        local old = job.snapshot.lines
        local first = 1
        while first <= math.min(#old, #lines) and old[first] == lines[first] do
            first = first + 1
        end
        local last_old, last_new = #old, #lines
        while last_old >= first and last_new >= first and old[last_old] == lines[last_new] do
            last_old, last_new = last_old - 1, last_new - 1
        end
        if first <= last_old or first <= last_new then
            local views = {}
            for _, win in ipairs(vim.fn.win_findbuf(job.bufnr)) do
                views[win] = api.nvim_win_call(win, vim.fn.winsaveview)
            end
            local replacement = {}
            for index = first, last_new do
                replacement[#replacement + 1] = lines[index]
            end
            api.nvim_buf_set_lines(job.bufnr, first - 1, last_old, false, replacement)
            job.changed = true
            for win, view in pairs(views) do
                if api.nvim_win_is_valid(win) and api.nvim_win_get_buf(win) == job.bufnr then
                    api.nvim_win_call(win, function()
                        vim.fn.winrestview(view)
                    end)
                end
            end
        end
        if not M.options.preserve_eol and vim.bo[job.bufnr].endofline ~= eol then
            vim.bo[job.bufnr].endofline = eol
            job.changed = true
        end
    end)
    finish(job, ok and 'ok' or 'error', not ok and message(detail) or nil)
end

local function read_temp(path)
    local stat = uv.fs_lstat(path)
    assert(
        stat and stat.type == 'file' and stat.size <= M.options.max_output_bytes,
        'Invalid/oversized formatter tempfile'
    )
    local fd = assert(uv.fs_open(path, 'r', 0))
    local text, err = uv.fs_read(fd, stat.size, 0)
    uv.fs_close(fd)
    assert(text, err)
    return text
end

local function write_temp(job, context, definition)
    job.tempdir = assert(uv.fs_mkdtemp(vim.fn.tempname() .. '-format-XXXXXX'))
    local basename = context.filename ~= '' and fs.basename(context.filename)
        or ('buffer.' .. (definition.extension or context.filetype or 'txt'))
    job.tempfile = fs.joinpath(job.tempdir, basename)
    context.tempfile = job.tempfile
    local fd = assert(uv.fs_open(job.tempfile, 'wx', 384))
    local offset = 0
    while offset < #context.input do
        local count, err = uv.fs_write(fd, context.input:sub(offset + 1), offset)
        if not count or count == 0 then
            uv.fs_close(fd)
            error(err or 'Cannot write formatter tempfile')
        end
        offset = offset + count
    end
    assert(uv.fs_close(fd))
end

local run_step
run_step = function(job, index)
    if job.done then
        return
    end
    if not fresh(job) then
        finish(job, 'stale', 'Buffer changed while formatting; result discarded')
        return
    end
    local step = job.steps[index]
    if not step then
        apply(job)
        return
    end
    local definition = step.definition
    local ok, setup = pcall(function()
        if definition.pre_transform then
            local transformed = definition.pre_transform(job.text)
            assert(type(transformed) == 'string', 'pre_transform must return a string')
            job.text = transformed
        end

        local context = context_for(job.bufnr, definition, job.text)
        if definition.mode == 'tempfile' then
            write_temp(job, context, definition)
        end
        local args = type(definition.args) == 'function' and definition.args(context) or definition.args or {}
        assert(type(args) == 'table' and vim.islist(args), 'Formatter args must be a list')
        local argv = { step.cmd }
        for _, arg in ipairs(args) do
            assert(type(arg) == 'string' and not arg:find('%z'), 'Formatter argv requires NUL-free strings')
            argv[#argv + 1] = arg
        end
        return { context = context, argv = argv }
    end)
    if not ok then
        cleanup_temp(job)
        finish(job, 'error', message(setup))
        return
    end
    job.active = step.name
    local stdout, stderr = {}, {}
    local stdout_size, stderr_size = 0, 0
    local capture_error
    local function capture(which, err, data)
        if err then
            capture_error = tostring(err)
        end
        if data and not capture_error then
            if which == 'stdout' then
                stdout_size = stdout_size + #data
                if stdout_size <= M.options.max_output_bytes then
                    stdout[#stdout + 1] = data
                else
                    capture_error = 'Formatter stdout limit exceeded'
                end
            else
                stderr_size = stderr_size + #data
                if stderr_size <= M.options.max_stderr_bytes then
                    stderr[#stderr + 1] = data
                else
                    capture_error = 'Formatter stderr limit exceeded'
                end
            end
        end
        if capture_error and job.proc then
            pcall(job.proc.kill, job.proc, 9)
        end
    end
    local spawned, process = pcall(vim.system, setup.argv, {
        cwd = setup.context.cwd,
        env = definition.env,
        stdin = definition.mode ~= 'tempfile' and job.text or nil,
        stdout = function(err, data)
            capture('stdout', err, data)
        end,
        stderr = function(err, data)
            capture('stderr', err, data)
        end,
    }, function(result)
        vim.schedule(function()
            job.proc = nil
            if job.done then
                cleanup_temp(job)
                return
            end
            local accepted = vim.tbl_contains(definition.exit_codes or { 0 }, result.code)
            local success, transformed = pcall(function()
                assert(not capture_error, capture_error)
                assert(
                    result.signal == 0 and accepted,
                    step.name .. ' exited ' .. result.code .. ': ' .. message(table.concat(stderr))
                )
                local text = definition.output == 'file' and read_temp(job.tempfile) or table.concat(stdout)
                if definition.decode then
                    text = definition.decode(text, setup.context)
                end
                assert(type(text) == 'string', 'Formatter must return text')
                assert(text ~= '' or job.text == '' or definition.allow_empty, 'Empty formatter output rejected')
                output_lines(text)
                return text:gsub('\r\n', '\n')
            end)
            cleanup_temp(job)
            if not success then
                finish(job, 'error', message(transformed))
                return
            end
            job.text = transformed
            run_step(job, index + 1)
        end)
    end)
    if not spawned then
        cleanup_temp(job)
        finish(job, 'error', message(process))
    else
        job.proc = process
    end
end

local function lsp_client(bufnr)
    local clients = vim.lsp.get_clients({ bufnr = bufnr, method = 'textDocument/formatting' })
    local rank = {}
    for index, name in ipairs(M.options.lsp_preference) do
        rank[name] = index
    end
    table.sort(clients, function(a, b)
        local ar, br = rank[a.name] or 10000, rank[b.name] or 10000
        return ar == br and a.id < b.id or ar < br
    end)
    return clients[1]
end

local function run_lsp(job)
    local client = lsp_client(job.bufnr)
    if not client then
        finish(job, 'unavailable', 'No external formatter or formatting-capable LSP client is available')
        return
    end
    job.client, job.active = client, 'LSP:' .. client.name
    local width = vim.bo[job.bufnr].shiftwidth
    local params = {
        textDocument = {
            uri = vim.uri_from_bufnr(job.bufnr),
        },
        options = {
            tabSize = width == 0 and vim.bo[job.bufnr].tabstop or width,
            insertSpaces = vim.bo[job.bufnr].expandtab,
        },
    }
    local requested, request_id = client:request('textDocument/formatting', params, function(err, edits)
        if job.done then
            return
        end
        if not fresh(job) then
            finish(job, 'stale', 'Buffer changed while LSP formatting; result discarded')
            return
        end
        if err then
            finish(job, 'error', 'LSP formatting failed: ' .. message(err.message or err))
            return
        end
        if edits == nil or edits == vim.NIL then
            finish(job, 'ok')
            return
        end
        local scratch
        local ok, result = pcall(function()
            assert(
                type(edits) == 'table' and vim.islist(edits) and #edits <= M.options.max_lsp_edits,
                'Invalid/oversized LSP edit list'
            )
            local size = 0
            for _, edit in ipairs(edits) do
                assert(
                    type(edit) == 'table' and type(edit.newText) == 'string' and not edit.newText:find('%z'),
                    'Invalid LSP text edit'
                )
                local range = edit.range
                assert(
                    type(range) == 'table' and type(range.start) == 'table' and type(range['end']) == 'table',
                    'LSP edit requires range'
                )
                for _, point in ipairs({ range.start, range['end'] }) do
                    assert(
                        type(point.line) == 'number'
                            and point.line >= 0
                            and point.line == math.floor(point.line)
                            and point.line <= #job.snapshot.lines
                            and type(point.character) == 'number'
                            and point.character >= 0
                            and point.character == math.floor(point.character),
                        'Invalid LSP edit position'
                    )
                end
                assert(
                    range['end'].line > range.start.line
                        or (range['end'].line == range.start.line and range['end'].character >= range.start.character),
                    'Reversed LSP edit range'
                )
                size = size + #edit.newText
                assert(size <= M.options.max_output_bytes, 'LSP edit output limit exceeded')
            end
            scratch = api.nvim_create_buf(false, true)
            api.nvim_buf_set_lines(scratch, 0, -1, false, job.snapshot.lines)
            vim.bo[scratch].endofline = job.snapshot.eol
            vim.lsp.util.apply_text_edits(edits, scratch, client.offset_encoding or 'utf-16')
            local text = table.concat(api.nvim_buf_get_lines(scratch, 0, -1, false), '\n')
                .. (vim.bo[scratch].endofline and '\n' or '')
            output_lines(text)
            return text
        end)
        if scratch and api.nvim_buf_is_valid(scratch) then
            api.nvim_buf_delete(scratch, { force = true })
        end
        if not ok then
            finish(job, 'error', message(result))
            return
        end
        job.text = result
        apply(job)
    end, job.bufnr)
    if requested then
        job.request_id = request_id
    else
        finish(job, 'error', 'LSP formatting request could not be sent')
    end
end

---@param opts? FormatterRunOptions
---@param callback? fun(result: table)
---@return table
function M.format(opts, callback)
    opts = vim.deepcopy(opts or {})
    local bufnr = current(opts.bufnr or 0)
    local timeout = opts.timeout_ms or M.options.timeout_ms
    assert(positive(timeout), 'timeout_ms must be a positive integer')
    M.stop(bufnr)
    sequence = sequence + 1
    local job = {
        bufnr = bufnr,
        callback = callback,
        changed = false,
        done = false,
        id = sequence,
        opts = opts,
        status = 'running',
    }
    if not M.options.enabled or vim.b[bufnr].format_disabled then
        finish(job, 'disabled')
        return job
    end
    local ok, prepared = pcall(function()
        local state = snapshot(bufnr)
        local mode = opts.lsp or M.options.lsp
        assert(mode == 'fallback' or mode == 'never' or mode == 'only', 'Invalid LSP mode')
        assert(not (opts.names and mode == 'only'), 'Explicit formatter names conflict with lsp=only')
        local steps = mode == 'only' and {} or select_steps(bufnr, opts.names, opts.automatic == true)
        return {
            mode = mode,
            snapshot = state,
            steps = steps,
        }
    end)
    if not ok then
        finish(job, 'error', message(prepared))
        return job
    end
    job.snapshot, job.steps, job.text = prepared.snapshot, prepared.steps, prepared.snapshot.text
    jobs[bufnr] = job
    job.timer = vim.defer_fn(function()
        cancel(job, 'timeout')
    end, timeout)
    if #job.steps > 0 then
        run_step(job, 1)
    elseif prepared.mode ~= 'never' and not opts.names then
        run_lsp(job)
    else
        finish(job, 'unavailable', 'No configured formatter is available')
    end
    if opts.async == false and not job.done then
        local completed = vim.wait(timeout + 50, function()
            return job.done
        end, 5)
        if not completed then
            cancel(job, 'timeout')
        end
    end
    return job
end

function M.info(bufnr, all)
    bufnr = current(bufnr or 0)
    local names = {}
    if all then
        for name in pairs(M.module_sources) do
            names[name] = true
        end
        for name in pairs(M.definitions) do
            names[name] = true
        end
    else
        for _, entry in ipairs(M.formatters_by_ft[vim.bo[bufnr].filetype] or {}) do
            ---@type string[] entry is a name or a fallback chain of names
            local chain = type(entry) == 'table' and entry or { entry }
            for _, name in ipairs(chain) do
                names[name] = true
            end
        end
    end
    local lines = { 'Filetype: ' .. vim.bo[bufnr].filetype }
    for _, name in ipairs(vim.fn.sort(vim.tbl_keys(names))) do
        local definition = M.get_definition(name)
        local state
        if M.load_errors[name] then
            state = 'invalid: ' .. M.load_errors[name]
        elseif not definition then
            state = 'planned; module not installed'
        elseif executable(definition.cmd) then
            state = 'available'
        else
            state = 'executable missing'
        end
        lines[#lines + 1] = name .. ': ' .. state
    end
    local client = lsp_client(bufnr)
    lines[#lines + 1] = 'LSP fallback: ' .. (client and client.name or 'none')
    return table.concat(lines, '\n')
end

function M.run(bufnr, opts, names)
    opts = vim.tbl_extend('force', opts or {}, {
        bufnr = bufnr or 0,
    })
    if names then
        opts.names = names
    end
    return M.format(opts)
end

function M.validate()
    local errors = {}
    for ft, stages in pairs(M.formatters_by_ft) do
        if type(stages) ~= 'table' then
            errors[#errors + 1] = ft .. ': expected a pipeline'
        else
            for _, stage in ipairs(stages) do
                for _, name in ipairs(type(stage) == 'table' and stage or { stage }) do
                    if not name_valid(name) then
                        errors[#errors + 1] = ft .. ': invalid formatter name'
                    end
                end
            end
        end
    end
    for name, problem in pairs(M.load_errors) do
        errors[#errors + 1] = name .. ': ' .. problem
    end
    return errors
end

local function completions(lead)
    local names = {}
    for name in pairs(M.module_sources) do
        if name:sub(1, #lead) == lead then
            names[#names + 1] = name
        end
    end
    for name in pairs(M.definitions) do
        if not M.module_sources[name] and name:sub(1, #lead) == lead then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names
end

-- #################################################################
-- Save pipeline stages: single BufWritePre ownership.
--
-- Every buffer mutation that must happen before a write registers here as
-- a stage. One BufWritePre autocmd (created by M.setup) runs them in
-- deterministic priority order. This replaces the previous sprawl of
-- per-language BufWritePre autocmds plus the LSP client's own save hook.
--
-- Precedence (lower priority runs first):
--   100-199  buffer text transforms (e.g. the Lua API modernizer)
--   400-499  per-language save stages migrated from config/lang. Within each
--            language file, priorities are sequential in the original
--            BufWritePre declaration order, so a file that declared format,
--            then fix-all, then organize-imports keeps exactly that order.
--   900      preferred-client LSP format (config.core.lsp; gated by
--            g:lsp_format_on_save, default true)
--   1000     native external formatter pipeline (gated by
--            formatters.options.format_on_save, default false)
--
-- Flag story: vim.b.format_disabled is the hard kill switch — the runner
-- checks it first and skips every stage, including the LSP ones. The
-- lsp_format_on_save flag gates only the 900 stage and format_on_save only
-- the 1000 stage; per-language stages (100-499) run unconditionally,
-- exactly as their autocmds did before this unification.
-- #################################################################

---@class FormatStageContext
---@field bufnr integer Buffer being saved.
---@field name string Stage name, for logging.

---@class FormatStageSpec
---@field name string Unique stage name; registering twice is an error.
---@field priority integer Lower runs first; ties break by name.
---@field patterns? string[] Autocmd-style filename globs. A pattern without
---'/' matches against the buffer's filename tail, like autocmd patterns.
---@field filetypes? string[] Buffer 'filetype' values the stage applies to.
---@field desc? string Human-readable description.
---@field run fun(bufnr: integer, ctx: FormatStageContext): boolean? Stage
---body. Return false for an expected failure the stage already reported;
---raised errors are caught by the runner, notified once, and never break
---the save or the stages after them.

---Upper bound on registered stages; keeps the per-save scan bounded.
local SAVE_STAGE_MAX = 64

---@type table<string, FormatStageSpec>
local save_stages = {}

---Validate a stage spec. Programmer errors raise loudly: this runs at
---config load, where a silent mis-registration would be worse than a
---startup error.
---@param spec FormatStageSpec
---@return FormatStageSpec validated spec
local function check_stage_spec(spec)
    assert(type(spec) == 'table', 'stage spec must be a table')
    assert(type(spec.name) == 'string' and spec.name ~= '', 'stage name must be a non-empty string')
    assert(not save_stages[spec.name], 'format stage already registered: ' .. spec.name)
    assert(type(spec.priority) == 'number', 'stage priority must be a number')
    assert(type(spec.run) == 'function', 'stage run must be a function')
    for _, key in ipairs({ 'patterns', 'filetypes' }) do
        local value = spec[key]
        if value ~= nil then
            assert(type(value) == 'table', 'stage ' .. key .. ' must be a string array')
            for index, entry in ipairs(value) do
                assert(type(entry) == 'string', 'stage ' .. key .. '[' .. index .. '] must be a string')
            end
        end
    end
    assert(#vim.tbl_keys(save_stages) < SAVE_STAGE_MAX, 'too many format stages registered')
    return spec
end

-- #################################################################
-- Save-ownership runtime tripwire.
--
-- Single-owner doctrine: after the pipeline unification, the ONLY
-- legitimate BufWritePre autocmd is the pipeline's own (group
-- 'native_formatters', created by M.setup). Any other live BufWritePre at
-- the moment a stage registers means a lang file — or something else —
-- went back to owning save-time behavior directly, so register_stage
-- trips loudly. Deliberately a notification, not an error: bricking
-- config load on a heuristic would be worse than the double-format it
-- guards against. The test-time scan (further below) is the hard
-- enforcement point: only it can name the offending file and line, since
-- the autocmd API exposes no source location.
--
-- Known exceptions live in M.ownership_runtime_allowlist with a one-line
-- rationale each, mirroring the linter field allowlist precedent:
--   * 'native_formatters' — the pipeline itself.
--   * groupless + descless — lazy.nvim's LazyFile one-shot loader trigger
--     (lua/config/lazy.lua): self-deletes on first fire, never mutates.
--   * 'npm_groovy_lint_format' — KNOWN EXCEPTION, do not "fix": the
--     conditional Groovy formatter in lua/linters/npm_groovy_lint.lua,
--     gated by its own runtime.format_on_save; outside the scan paths.
-- #################################################################

---@class OwnershipRuntimeEntry
---@field group_name? string Match this nvim_get_autocmds group_name.
---@field no_group? boolean Match only autocmds with no group.
---@field desc? string Match this autocmd desc.
---@field no_desc? boolean Match only autocmds with no desc.
---@field rationale string One line: why this BufWritePre is legitimate.

---@type OwnershipRuntimeEntry[]
M.ownership_runtime_allowlist = {
    {
        group_name = 'native_formatters',
        rationale = 'The pipeline itself: the single BufWritePre owner ' .. 'created by M.setup.',
    },
    {
        no_group = true,
        no_desc = true,
        rationale = 'lazy.nvim LazyFile one-shot loader trigger '
            .. '(lua/config/lazy.lua): self-deletes on first fire, '
            .. 'performs no buffer mutation.',
    },
    {
        group_name = 'npm_groovy_lint_format',
        rationale = 'KNOWN EXCEPTION (do not fix): conditional Groovy '
            .. 'formatter in lua/linters/npm_groovy_lint.lua, gated by '
            .. 'its own runtime.format_on_save.',
    },
    {
        desc = 'vim.lsp: textDocument/willSave',
        rationale = 'Neovim core LSP willSave forwarding autocmd '
            .. '(group nvim.lsp.b_<bufnr>_save): protocol plumbing, '
            .. 'not a rogue formatter. Desc is buffer-stable; group '
            .. 'name varies by buffer.',
    },
    {
        group_name = 'BiomeWriteActions',
        rationale = 'Biome LSP on_attach in lsp/biome_ls.lua: buffer-local '
            .. 'BufWritePre for code actions (quickfix, source.fixAll, '
            .. 'source.organizeImports) and formatting. Legitimate LSP '
            .. 'feature, not a rogue formatter.',
    },
    {
        group_name = 'rust.vim.PreWrite',
        rationale = 'Rust save hook (pattern *.rs): transient Neovim LSP '
            .. 'PreWrite integration for Rust files. Observed during '
            .. 'FileType setup; not a rogue third-party formatter.',
    },
    {
        group_name = 'nvim.editorconfig',
        rationale = 'Neovim core editorconfig save hooks '
            .. '(trim_trailing_whitespace / insert_final_newline from the '
            .. 'project .editorconfig): buffer-local BufWritePre owned by '
            .. 'the runtime, not a rogue formatter.',
    },
}

---Group id of the pipeline's BufWritePre, captured in M.setup. Compared
---by id as well as by name so the tripwire also works before setup runs.
---Upper bound on distinct offenders reported per session.
local OWNERSHIP_OFFENDERS_MAX = 16

---Distinct offenders reported this session; the map stays tiny by design.
---@type integer
local ownership_offenders_count = 0

---@type table<string, boolean> Offender keys already reported, loudly once.
local ownership_offenders_reported = {}

---@type integer?
local save_pipeline_group_id = nil

---Whether one allowlist entry matches a live autocmd. An absent key means
---"don't care"; no_group/no_desc explicitly require the field to be nil.
---@param entry OwnershipRuntimeEntry
---@param autocmd table nvim_get_autocmds entry.
---@return boolean
local function runtime_allowlisted(entry, autocmd)
    assert(type(entry) == 'table', 'allowlist entry must be a table')
    assert(type(autocmd) == 'table', 'autocmd entry must be a table')
    local group_ok
    if entry.group_name ~= nil then
        group_ok = autocmd.group_name == entry.group_name
    elseif entry.no_group == true then
        group_ok = autocmd.group_name == nil
    else
        group_ok = true
    end
    local desc_ok
    if entry.desc ~= nil then
        desc_ok = autocmd.desc == entry.desc
    elseif entry.no_desc == true then
        desc_ok = autocmd.desc == nil
    else
        desc_ok = true
    end
    return group_ok and desc_ok
end

---Loud-but-nonfatal tripwire over live BufWritePre autocmds. Runs inside
---register_stage so even lazily-registered lang stages are covered; a
---setup-only check would miss lang files loaded after setup. Each unknown
---owner is reported once at ERROR level, naming group, desc and pattern —
---a file:line attribution is impossible here, which is why the static
---scan below remains the enforcement point.
---@return nil
local function trip_save_ownership()
    local ok, autocmds = pcall(api.nvim_get_autocmds, {
        event = 'BufWritePre',
    })
    if not ok or type(autocmds) ~= 'table' then
        return
    end
    for _, autocmd in ipairs(autocmds) do
        if type(autocmd) == 'table' and autocmd.group ~= save_pipeline_group_id then
            local allowlisted = false
            for _, entry in ipairs(M.ownership_runtime_allowlist) do
                if runtime_allowlisted(entry, autocmd) then
                    allowlisted = true
                    break
                end
            end
            if not allowlisted then
                local key = tostring(autocmd.group_name) .. '\0' .. tostring(autocmd.desc)
                if not ownership_offenders_reported[key] then
                    if ownership_offenders_count >= OWNERSHIP_OFFENDERS_MAX then
                        return
                    end
                    ownership_offenders_reported[key] = true
                    ownership_offenders_count = ownership_offenders_count + 1
                    vim.notify(
                        (
                            'formatters: rogue save-time BufWritePre outside the pipeline '
                            .. '(group=%s, desc=%s, pattern=%s). Lang files must register '
                            .. 'pipeline stages via formatters.register_stage(); a legitimate '
                            .. 'owner belongs on M.ownership_runtime_allowlist.'
                        ):format(
                            tostring(autocmd.group_name),
                            tostring(autocmd.desc),
                            tostring(autocmd.pattern)
                        ),
                        vim.log.levels.ERROR
                    )
                end
            end
        end
    end
end

---Fetch a registered stage spec by name (a copy). Intended for tests and
---for operators inspecting the pipeline; nil when not registered.
---@param name string
---@return FormatStageSpec? spec
function M.get_stage(name)
    assert(type(name) == 'string' and name ~= '', 'stage name must be a non-empty string')
    local stage = save_stages[name]
    if stage == nil then
        return nil
    end
    return {
        name = stage.name,
        priority = stage.priority,
        patterns = stage.patterns and vim.deepcopy(stage.patterns) or nil,
        filetypes = stage.filetypes and vim.deepcopy(stage.filetypes) or nil,
        desc = stage.desc,
        run = stage.run,
    }
end

---Register a save pipeline stage. Duplicate names are rejected loudly so a
---copy-paste collision can never silently shadow a stage.
---@param spec FormatStageSpec
---@return nil
function M.register_stage(spec)
    local stage = check_stage_spec(spec)
    -- A stage registering while a legacy direct BufWritePre still lives
    -- means something bypassed the pipeline; trip loudly (nonfatal).
    trip_save_ownership()
    save_stages[stage.name] = {
        name = stage.name,
        priority = stage.priority,
        patterns = stage.patterns and vim.deepcopy(stage.patterns) or nil,
        filetypes = stage.filetypes and vim.deepcopy(stage.filetypes) or nil,
        desc = stage.desc,
        run = stage.run,
    }
end

---Remove a stage by name. Intended for tests; returns true when removed.
---@param name string
---@return boolean removed
function M.unregister_stage(name)
    assert(type(name) == 'string' and name ~= '', 'stage name must be a non-empty string')
    if save_stages[name] == nil then
        return false
    end
    save_stages[name] = nil
    return true
end

---Convert an autocmd-style glob to a Vim regex. We roll our own instead of
---vim.fn.glob2regpat because glob2regpat drops a leading `*` (e.g. `*.lua`
---becomes `\.lua$` with no `^` anchor), which would silently break the
---common `*.ext` stage patterns.
---@param pattern string
---@return string
local function glob_to_regex(pattern)
    local parts = {}
    for i = 1, #pattern do
        local c = pattern:sub(i, i)
        if c == '*' then
            parts[#parts + 1] = '.*'
        elseif c == '?' then
            parts[#parts + 1] = '.'
        elseif c:find('[%^%$%(%)%%%.%[%]%+%-%?]', 1) then
            -- Escape Vim regex specials with a backslash (not Lua's %).
            parts[#parts + 1] = '\\' .. c
        else
            parts[#parts + 1] = c
        end
    end
    return '^' .. table.concat(parts) .. '$'
end

---Match one autocmd-style glob against a buffer name.
---@param pattern string
---@param bufname string
---@return boolean
local function stage_pattern_matches(pattern, bufname)
    local target = bufname
    if not pattern:find('/', 1, true) then
        target = vim.fn.fnamemodify(bufname, ':t')
    end
    return vim.fn.match(target, glob_to_regex(pattern)) == 0
end

---Whether a stage applies to a buffer. A stage with neither patterns nor
---filetypes applies everywhere (used by the LSP and native pipeline stages).
---@param stage FormatStageSpec
---@param bufnr integer
---@return boolean
local function stage_applies(stage, bufnr)
    if stage.patterns == nil and stage.filetypes == nil then
        return true
    end
    if stage.filetypes ~= nil then
        local filetype = api.nvim_get_option_value('filetype', { buf = bufnr })
        for _, wanted in ipairs(stage.filetypes) do
            if filetype == wanted then
                return true
            end
        end
    end
    if stage.patterns ~= nil then
        local bufname = api.nvim_buf_get_name(bufnr)
        for _, pattern in ipairs(stage.patterns) do
            if stage_pattern_matches(pattern, bufname) then
                return true
            end
        end
    end
    return false
end

---Run every stage that applies to bufnr in (priority, name) order. A stage
---that raises never breaks the save: the error is notified once and the
---pipeline continues. Returns the count of stages that ran cleanly.
---@param bufnr integer
---@return integer stages_run
function M.run_save_stages(bufnr)
    assert(api.nvim_buf_is_valid(bufnr), 'run_save_stages: invalid buffer')
    if vim.b[bufnr].format_disabled then
        return 0
    end
    local ordered = {}
    for _, stage in pairs(save_stages) do
        if stage_applies(stage, bufnr) then
            ordered[#ordered + 1] = stage
        end
    end
    -- Deterministic order: pairs() iteration order never leaks through.
    table.sort(ordered, function(left, right)
        if left.priority ~= right.priority then
            return left.priority < right.priority
        end
        return left.name < right.name
    end)
    local completed = 0
    for _, stage in ipairs(ordered) do
        local ok, failed = pcall(stage.run, bufnr, { bufnr = bufnr, name = stage.name })
        if not ok then
            notify(('Save stage %q failed: %s'):format(stage.name, message(failed)), vim.log.levels.WARN)
        elseif failed ~= false then
            completed = completed + 1
        end
    end
    return completed
end

-- #################################################################
-- Save-ownership test-time guard: static scan for rogue save hooks.
--
-- Enforcement point for the single-owner doctrine. check_save_ownership
-- scans lua/config/lang/*.lua and after/ftplugin/*.lua for LIVE
-- (non-comment) BufWritePre autocmd creations and returns each as a
-- {file, line, snippet} violation; assert_save_ownership raises loudly
-- naming every file and line. The normal test suite runs it against the
-- real tree, where it must find zero violations.
--
-- "Formatting" for this guard means any live BufWritePre creation in a
-- scanned file — direct (api.nvim_create_autocmd), aliased
-- (local autocmd = vim.api.nvim_create_autocmd), event-in-variable
-- (local SAVE = 'BufWritePre'), table event lists, or legacy
-- vim.cmd('autocmd BufWritePre ...'). Post-unification NO lang file may
-- own a save-time autocmd at all, formatting or not: a legitimate
-- non-formatting BufWritePre (none remain today) goes on
-- M.ownership_allowlist with a one-line rationale each, mirroring the
-- linter field allowlist precedent. BufNewFile header insertion and other
-- non-save events are out of scope by construction.
--
-- Tooling note: the brief asked for ast-grep (`sg`), but it is not
-- installed on this machine (/usr/bin/sg is shadow-utils' newgrp) and
-- this task carries no download authorization, so the scan is a small
-- comment/string-aware Lua lexer instead: zero external dependencies,
-- runs in the same headless nvim as the tests. Known heuristic limits —
-- 'Buf'..'WritePre' concatenation and other non-literal event
-- expressions are not detected statically; the runtime tripwire above
-- covers those because it sees live autocmds, not source text.
--
-- KNOWN EXCEPTION (documented, do not fix):
-- lua/linters/npm_groovy_lint.lua:1050 owns a conditional formatting
-- BufWritePre gated by its own runtime.format_on_save. It lives outside
-- the scan paths by design and is allowlisted at runtime; the guard must
-- never flag it, and nobody should "migrate" it into the pipeline.
-- #################################################################

---@class OwnershipViolation
---@field file string Absolute path of the offending file.
---@field line integer 1-based line number of the offending call.
---@field snippet string The offending source line, trimmed.

---@class OwnershipAllowlistEntry
---@field file string Path suffix matched against the violation path
---(repo-relative like 'lua/config/lang/foo.lua', or absolute for fixtures).
---@field line integer 1-based line number the entry covers.
---@field rationale string One line: why this BufWritePre is not a formatter.

---@type OwnershipAllowlistEntry[]
---Explicit allowlist, mirroring the linter field allowlist precedent. A
---non-formatting BufWritePre that must remain in a scanned file goes here
---with a one-line rationale. Empty today: post-unification no lang file
---owns any save-time autocmd.
M.ownership_allowlist = {}

---Replace every span with spaces, preserving positions and newlines.
---@param code string
---@param spans StringSpan[]
---@return string
local function blank_spans(code, spans)
    local parts = {}
    local pos = 1
    for _, span in ipairs(spans) do
        parts[#parts + 1] = code:sub(pos, span.start - 1)
        parts[#parts + 1] = (' '):rep(span.finish - span.start + 1)
        pos = span.finish + 1
    end
    parts[#parts + 1] = code:sub(pos)
    return table.concat(parts)
end

---Text of the first call argument starting at paren_pos, or nil when the
---call is unbalanced. String-aware: commas inside strings, tables, or
---nested calls never end the argument.
---@param code string Comment-free source.
---@param paren_pos integer? Position of the call's opening '('.
---@return string? arg
local function first_arg(code, paren_pos)
    assert(paren_pos ~= nil, 'first_arg needs the opening paren position')
    local depth = 0
    local arg_start = paren_pos + 1
    local i, n = paren_pos, #code
    while i <= n do
        local c = code:sub(i, i)
        if c == "'" or c == '"' then
            local j = i + 1
            while j <= n do
                local d = code:sub(j, j)
                if d == '\\' then
                    j = j + 2
                elseif d == c or d == '\n' then
                    break
                else
                    j = j + 1
                end
            end
            i = (j <= n and code:sub(j, j) == c) and (j + 1) or j
        elseif c == '[' then
            local eq = code:match('^%[(=*)%[', i)
            if eq ~= nil then
                local closer = ']' .. eq .. ']'
                local stop = code:find(closer, i + 2 + #eq, true)
                i = stop and (stop + #closer) or (n + 1)
            else
                depth = depth + 1
                i = i + 1
            end
        elseif c == '(' or c == '{' then
            depth = depth + 1
            i = i + 1
        elseif c == ')' then
            if depth == 1 then
                return code:sub(arg_start, i - 1)
            end
            depth = depth - 1
            i = i + 1
        elseif c == '}' or c == ']' then
            depth = depth - 1
            i = i + 1
        elseif c == ',' and depth == 1 then
            return code:sub(arg_start, i - 1)
        else
            i = i + 1
        end
    end
    return nil
end

---@class StringSpan
---@field start integer First character of the literal, inclusive.
---@field finish integer Last character of the literal, inclusive.

---Spans of every string literal (short and long) in comment-free code.
---@param code string
---@return StringSpan[]
local function string_spans(code)
    local spans = {}
    local i, n = 1, #code
    while i <= n do
        local c = code:sub(i, i)
        if c == "'" or c == '"' then
            local j = i + 1
            while j <= n do
                local d = code:sub(j, j)
                if d == '\\' then
                    j = j + 2
                elseif d == c or d == '\n' then
                    break
                else
                    j = j + 1
                end
            end
            local str_end = (j <= n and code:sub(j, j) == c) and j or (j - 1)
            spans[#spans + 1] = { start = i, finish = str_end }
            i = str_end + 1
        elseif c == '[' then
            local eq = code:match('^%[(=*)%[', i)
            if eq ~= nil then
                local closer = ']' .. eq .. ']'
                local stop = code:find(closer, i + 2 + #eq, true)
                stop = stop and (stop + #closer - 1) or n
                spans[#spans + 1] = { start = i, finish = stop }
                i = stop + 1
            else
                i = i + 1
            end
        else
            i = i + 1
        end
    end
    return spans
end

---Blank every comment, keeping newlines and every string verbatim, so
---later analysis sees real code with original line numbers intact.
---@param source string
---@return string code
local function strip_comments(source)
    local out = {}
    local i, n = 1, #source
    while i <= n do
        local c = source:sub(i, i)
        if c == '-' and source:sub(i + 1, i + 1) == '-' then
            local eq = source:match('^%-%-%[(=*)%[', i)
            if eq ~= nil then
                local closer = ']' .. eq .. ']'
                local stop = source:find(closer, i + 4 + #eq, true)
                stop = stop and (stop + #closer - 1) or n
                out[#out + 1] = source:sub(i, stop):gsub('[^\n]', ' ')
                i = stop + 1
            else
                local nl = source:find('\n', i + 2, true)
                local stop = nl and (nl - 1) or n
                out[#out + 1] = (' '):rep(stop - i + 1)
                i = stop + 1
            end
        elseif c == "'" or c == '"' then
            local j = i + 1
            while j <= n do
                local d = source:sub(j, j)
                if d == '\\' then
                    j = j + 2
                elseif d == c or d == '\n' then
                    break
                else
                    j = j + 1
                end
            end
            local str_end = (j <= n and source:sub(j, j) == c) and j or (j - 1)
            out[#out + 1] = source:sub(i, str_end)
            i = str_end + 1
        elseif c == '[' then
            local eq = source:match('^%[(=*)%[', i)
            if eq ~= nil then
                local closer = ']' .. eq .. ']'
                local stop = source:find(closer, i + 2 + #eq, true)
                stop = stop and (stop + #closer - 1) or n
                out[#out + 1] = source:sub(i, stop)
                i = stop + 1
            else
                out[#out + 1] = c
                i = i + 1
            end
        else
            out[#out + 1] = c
            i = i + 1
        end
    end
    return table.concat(out)
end

---Whether a vim.cmd first argument issues an autocmd for BufWritePre. A
---documented heuristic: the string must name BufWritePre and read as an
---autocmd command (the 'au' abbreviation counts).
---@param arg1 string First argument text.
---@return boolean
local function cmd_arg_is_save(arg1)
    for _, span in ipairs(string_spans(arg1)) do
        local text = arg1:sub(span.start, span.finish)
        if text:find('BufWritePre', 1, true) then
            local lower = text:lower()
            if lower:find('autocmd', 1, true) or lower:find('%f[%a]au%f[%A]') then
                return true
            end
        end
    end
    return false
end

---Local names bound to nvim_create_autocmd
---(local autocmd = vim.api.nvim_create_autocmd), the classic disguise.
---@param code string Comment-free source.
---@param spans StringSpan[]
---@return table<string, boolean> aliases
local function create_autocmd_aliases(code, spans)
    local aliases = {}
    local bare = blank_spans(code, spans)
    local pos = 1
    while true do
        local s, e, name = bare:find('([%w_]+)%s*=%s*[%w_%.%:]*nvim_create_autocmd%f[^%w_]', pos)
        if s == nil then
            break
        end
        local prev = s > 1 and bare:sub(s - 1, s - 1) or ' '
        -- A '.' or ':' before the name means a field assignment, and
        -- '='/'~'/</> mean a comparison, not a binding.
        if not prev:find('[%w_%.:%=~<>]') then
            aliases[name] = true
        end
        pos = e + 1
    end
    return aliases
end

---Whether a first (event) argument names BufWritePre: as a string literal
---(bare or inside a table list) or via an event variable.
---@param arg1 string First argument text.
---@param vars table<string, boolean> Event variables from save_event_vars.
---@return boolean
local function event_arg_is_save(arg1, vars)
    local spans = string_spans(arg1)
    for _, span in ipairs(spans) do
        if arg1:sub(span.start, span.finish):find('BufWritePre', 1, true) then
            return true
        end
    end
    local bare_arg = blank_spans(arg1, spans)
    for var in pairs(vars) do
        if bare_arg:find('%f[%w_]' .. var .. '%f[^%w_]') then
            return true
        end
    end
    return false
end

---Identifiers assigned the literal 'BufWritePre' (local or not), so an
---event passed by variable is still recognized. Comparisons (==, ~=) are
---excluded by requiring a bare '=' before the literal.
---@param code string Comment-free source.
---@param spans StringSpan[]
---@return table<string, boolean> vars
local function save_event_vars(code, spans)
    local vars = {}
    local bare = blank_spans(code, spans)
    for _, span in ipairs(spans) do
        local text = code:sub(span.start, span.finish)
        local inner = text:match('^"(.-)"$') or text:match("^'(.-)'$") or text:match('^%[=*%[(.-)%]=*%]$')
        if inner == 'BufWritePre' then
            local before = bare:sub(1, span.start - 1)
            local name_start, _, name = before:find('([%w_]+)%s*=%s*$')
            if name ~= nil then
                local prev = name_start > 1 and before:sub(name_start - 1, name_start - 1) or ' '
                if not prev:find('[=~<>%w_]') then
                    vars[name] = true
                end
            end
        end
    end
    return vars
end

---Scan one file for live BufWritePre creations. Comments never match
---(stripped first); strings are blanked for call discovery but their
---values still count as event names.
---@param path string Absolute file path.
---@return OwnershipViolation[] violations
local function scan_file(path)
    local fh = io.open(path, 'r')
    if fh == nil then
        return {}
    end
    local source = fh:read('*a')
    fh:close()
    if source == nil or source == '' then
        return {}
    end
    local code = strip_comments(source)
    local spans = string_spans(code)
    local bare = blank_spans(code, spans)
    local vars = save_event_vars(code, spans)
    local aliases = create_autocmd_aliases(code, spans)
    local newlines = {}
    for nl in code:gmatch('()\n') do
        newlines[#newlines + 1] = nl
    end
    local lines = {}
    for line in (source .. '\n'):gmatch('(.-)\n') do
        lines[#lines + 1] = line
    end
    local violations = {}
    ---@param call_start integer
    local function add_violation(call_start)
        local line = 1
        for _, nl in ipairs(newlines) do
            if nl < call_start then
                line = line + 1
            else
                break
            end
        end
        local snippet = (lines[line] or ''):match('^%s*(.-)%s*$')
        if #snippet > 117 then
            snippet = snippet:sub(1, 117) .. '...'
        end
        violations[#violations + 1] = {
            file = path,
            line = line,
            snippet = snippet,
        }
    end
    -- Direct and member calls: [vim.]api.nvim_create_autocmd(...). The
    -- char before the name must not extend the identifier (rejects e.g.
    -- my_nvim_create_autocmd); '.' and ':' mark member calls.
    local pos = 1
    while true do
        local s, e = bare:find('nvim_create_autocmd%s*%(', pos)
        if s == nil then
            break
        end
        local before = s > 1 and bare:sub(s - 1, s - 1) or ' '
        if not before:find('[%w_]') then
            local arg1 = first_arg(code, e)
            if arg1 ~= nil and event_arg_is_save(arg1, vars) then
                add_violation(s)
            end
        end
        pos = e + 1
    end
    -- Aliased calls: local autocmd = vim.api.nvim_create_autocmd.
    for alias in pairs(aliases) do
        local apos = 1
        while true do
            local s, e = bare:find('%f[%w_]' .. alias .. '%s*%(', apos)
            if s == nil then
                break
            end
            local before = s > 1 and bare:sub(s - 1, s - 1) or ' '
            -- x.autocmd() is a different function, not the alias.
            if before ~= '.' and before ~= ':' then
                local arg1 = first_arg(code, e)
                if arg1 ~= nil and event_arg_is_save(arg1, vars) then
                    add_violation(s)
                end
            end
            apos = e + 1
        end
    end
    -- Legacy command form: vim.cmd('autocmd BufWritePre ...').
    local cpos = 1
    while true do
        local s, e = bare:find('%.cmd%s*%(', cpos)
        if s == nil then
            break
        end
        local arg1 = first_arg(code, e)
        if arg1 ~= nil and cmd_arg_is_save(arg1) then
            add_violation(s)
        end
        cpos = e + 1
    end
    return violations
end

---Whether a violation is covered by the allowlist. Entries match on a
---path suffix plus the exact line, so repo-relative entries work against
---absolute violation paths and fixtures can use absolute entries.
---@param violation OwnershipViolation
---@param allowlist OwnershipAllowlistEntry[]
---@return boolean
local function violation_allowlisted(violation, allowlist)
    assert(type(violation) == 'table', 'violation must be a table')
    for _, entry in ipairs(allowlist) do
        if violation.line == entry.line and violation.file:sub(-#entry.file) == entry.file then
            return true
        end
    end
    return false
end

---Run the guard and raise loudly naming every offending file and line.
---Intended for tests; the runtime path uses the tripwire instead, because
---naming a file is impossible from a live autocmd.
---@param opts? OwnershipCheckOptions
---@return nil
function M.assert_save_ownership(opts)
    local violations = M.check_save_ownership(opts)
    if #violations == 0 then
        return
    end
    local lines = {
        (
            'Save-ownership guard: %d rogue BufWritePre hook(s) outside the '
            .. 'format pipeline. Lang files must register stages via '
            .. 'formatters.register_stage(); a legitimate non-formatting '
            .. 'BufWritePre belongs on M.ownership_allowlist with a rationale.'
        ):format(#violations),
    }
    for _, violation in ipairs(violations) do
        lines[#lines + 1] = ('  %s:%d: %s'):format(violation.file, violation.line, violation.snippet)
    end
    error(table.concat(lines, '\n'))
end

---@class OwnershipCheckOptions
---@field roots? string[] Directories to scan; defaults to the repo's
---lang and ftplugin directories. Missing roots are an error, never
---silently skipped — a typo'd root must not neuter the guard.
---@field allowlist? OwnershipAllowlistEntry[] Overrides
---M.ownership_allowlist for this run.

---Scan the lang tree for rogue save-time BufWritePre hooks. Returns every
---violation sorted by file and line; empty means the tree is clean.
---@param opts? OwnershipCheckOptions
---@return OwnershipViolation[] violations
function M.check_save_ownership(opts)
    opts = opts or {}
    local root = M.ownership_repo_root()
    local roots = opts.roots
    if roots == nil then
        roots = { root .. '/lua/config/lang', root .. '/after/ftplugin' }
    end
    assert(type(roots) == 'table', 'ownership check roots must be a string array')
    local allowlist = opts.allowlist or M.ownership_allowlist
    assert(type(allowlist) == 'table', 'ownership allowlist must be an array')
    local violations = {}
    for _, dir in ipairs(roots) do
        assert(type(dir) == 'string', 'ownership check root must be a string')
        assert(uv.fs_stat(dir) ~= nil, 'ownership guard: scan root missing: ' .. dir)
        for name, kind in fs.dir(dir) do
            if kind == 'file' and name:sub(-4) == '.lua' then
                local path = dir .. '/' .. name
                for _, violation in ipairs(scan_file(path)) do
                    if not violation_allowlisted(violation, allowlist) then
                        violations[#violations + 1] = violation
                    end
                end
            end
        end
    end
    table.sort(violations, function(left, right)
        if left.file ~= right.file then
            return left.file < right.file
        end
        return left.line < right.line
    end)
    return violations
end

---Repository root, derived from this module's own source path so the
---guard works regardless of the caller's working directory.
---@return string root
function M.ownership_repo_root()
    local source = debug.getinfo(M.check_save_ownership, 'S').source
    assert(source:sub(1, 1) == '@', 'ownership guard: unexpected module source')
    local root = source:sub(2):match('^(.*)/lua/formatters/init%.lua$')
    assert(root ~= nil, 'ownership guard: cannot derive repo root')
    return root
end

-- The native external formatter pipeline as the final save stage, keeping
-- its historical gate (M.options.format_on_save, default false). M.format
-- honors vim.b.format_disabled itself, and the runner skips everything first.
M.register_stage({
    name = 'native_pipeline',
    priority = 1000,
    desc = 'Native external formatters on save',
    run = function(bufnr)
        if not (M.options.enabled and M.options.format_on_save) then
            return true
        end
        M.format({
            bufnr = bufnr,
            async = false,
            automatic = true,
            timeout_ms = M.options.save_timeout_ms,
            notify = false,
        }, function(result)
            if result.error and result.status ~= 'unavailable' then
                vim.schedule(function()
                    notify('Saved without formatting: ' .. message(result.error), vim.log.levels.WARN)
                end)
            end
        end)
        return true
    end,
})

function M.setup(opts)
    for _, job in pairs(jobs) do
        cancel(job, 'cancelled')
    end
    if opts then
        for key, value in pairs(opts) do
            assert(M.options[key] ~= nil, 'Unknown formatter setup option: ' .. key)
            M.options[key] = vim.deepcopy(value)
        end
    end
    for _, key in ipairs({
        'max_input_bytes',
        'max_lsp_edits',
        'max_output_bytes',
        'max_stderr_bytes',
        'save_timeout_ms',
        'timeout_ms',
    }) do
        assert(positive(M.options[key]), 'Invalid formatter option: ' .. key)
    end
    local group = api.nvim_create_augroup('native_formatters', {
        clear = true,
    })
    -- The tripwire compares live BufWritePre owners against this id.
    save_pipeline_group_id = group
    api.nvim_create_autocmd({
        'BufUnload',
        'BufWipeout',
    }, {
        callback = function(event)
            M.stop(event.buf)
        end,
        desc = 'Cancel pending formatting',
        group = group,
    })
    api.nvim_create_autocmd('BufWritePre', {
        callback = function(event)
            M.run_save_stages(event.buf)
        end,
        desc = 'Single owner: run the ordered save-format stage pipeline',
        group = group,
    })
    api.nvim_create_autocmd('VimLeavePre', {
        callback = function()
            for _, job in pairs(jobs) do
                cancel(job, 'cancelled')
            end
        end,
        desc = 'Stop native formatter processes',
        group = group,
    })
    api.nvim_create_user_command('Format', function(command)
        M.format({ async = not command.bang, names = #command.fargs > 0 and command.fargs or nil })
    end, {
        bang = true,
        complete = completions,
        desc = 'Format buffer; bang waits synchronously',
        force = true,
        nargs = '*',
    })
    api.nvim_create_user_command('FormatDisable', function()
        vim.b.format_disabled = true
        M.stop(0)
    end, { desc = 'Disable formatting for this buffer', force = true })
    api.nvim_create_user_command('FormatEnable', function()
        vim.b.format_disabled = false
    end, { desc = 'Enable formatting for this buffer', force = true })
    api.nvim_create_user_command('FormatInfo', function(command)
        notify(M.info(0, command.bang))
    end, { bang = true, desc = 'Show formatter availability; bang lists the full catalog', force = true })
    api.nvim_create_user_command('FormatLsp', function()
        M.format({ lsp = 'only' })
    end, {
        desc = 'Format with one native LSP client',
        force = true,
    })
    api.nvim_create_user_command('FormatStop', function()
        M.stop(0)
    end, { desc = 'Cancel formatting', force = true })
    api.nvim_create_user_command('FormatValidate', function()
        local errors = M.validate()
        notify(
            #errors == 0 and 'Formatter registry is valid' or table.concat(errors, '\n'),
            #errors == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
        )
    end, {
        desc = 'Validate formatter registry',
        force = true,
    })
    return M
end

local function nearest(context, names)
    local start = context.filename ~= '' and context.filename or context.cwd
    local root = fs.root(start, names)
    if root then
        for _, name in ipairs(names) do
            local path = fs.joinpath(root, name)
            if readable(path) then
                return path
            end
        end
    end
end

M.register('css-beautify', {
    cmd = 'css-beautify',
    mode = 'stdin',
    exit_codes = { 0 },
    args = function(context)
        return {
            '--stdin',
            '--indent-size',
            tostring(context.shiftwidth),
            '--end-with-newline',
        }
    end,
})
M.register('sql-formatter', {
    cmd = 'sql-formatter',
    mode = 'stdin',
    exit_codes = { 0 },
    args = function(context)
        local config = nearest(context, {
            '.sql-formatter.json',
        })
        if config then
            return { '--config', config }
        end
        return { '--language', M.options.sql_language }
    end,
})

return M
