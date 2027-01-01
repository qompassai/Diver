-- /qompassai/Diver/lua/config/core/tree.lua
-- Qompass AI Diver Tree-sitter Config Module
---@module 'config.core.tree'
local M = {}
local api = vim.api
---@type string[]
local parsers = {
	'ada',
	'agda',
	'angular',
	'arduino',
	'asm',
	'astro',
	'awk',
	'bash',
	'bass',
	'beancount',
	'bibtex',
	'bicep',
	'bitbake',
	'blade',
	'blood',
	'bp',
	'c',
	'c_sharp',
	'caddy',
	'cairo',
	'clojure',
	'cmake',
	'comment',
	'commonlisp',
	'cpp',
	'css',
	'csv',
	'cuda',
	'cue',
	'd',
	'dart',
	'desktop',
	'devicetree',
	'diff',
	'dockerfile',
	'dot',
	'doxygen',
	'ecma',
	'editorconfig',
	'eex',
	'elixir',
	'elm',
	'embedded_template',
	'erlang',
	'facility',
	'faust',
	'fennel',
	'fish',
	'foam',
	'fortran',
	'fsh',
	'fsharp',
	'func',
	'gap',
	'gdscript',
	'gdshader',
	'gitattributes',
	'git_config',
	'git_rebase',
	'gitignore',
	'gleam',
	'glsl',
	'go',
	'goctl',
	'godot_resource',
	'gomod',
	'gosum',
	'gotmpl',
	'gowork',
	'gpg',
	'graphql',
	'gstlaunch',
	'hack',
	'haskell',
	'hcl',
	'helm',
	'hlsl',
	'hoon',
	'html',
	'htmldjango',
	'hyprlang',
	'idl',
	'idris',
	'inko',
	'ini',
	'java',
	'javadoc',
	'javascript',
	'jinja',
	'jq',
	'jsdoc',
	'json',
	'json5',
	'julia',
	'just',
	'kcl',
	'kconfig',
	'kotlin',
	'latex',
	'llvm',
	'lua',
	'luadoc',
	'luap',
	'luau',
	'm68k',
	'make',
	'markdown',
	'markdown_inline',
	'matlab',
	'mermaid',
	'meson',
	'mlir',
	'nginx',
	'ninja',
	'nix',
	'objc',
	'objdump',
	'ocaml',
	'ocaml_interface',
	'ocamllex',
	'odin',
	'passwd',
	'pem',
	'perl',
	'php',
	'php_only',
	'phpdoc',
	'po',
	'powershell',
	'printf',
	'properties',
	'proto',
	'puppet',
	'pymanifest',
	'python',
	'query',
	'r',
	'regex',
	'rego',
	'requirements',
	'rescript',
	'robot',
	'robots_txt',
	'roc',
	'rst',
	'ruby',
	'rust',
	'scala',
	'scfg',
	'scheme',
	'scss',
	'smithy',
	'solidity',
	'sql',
	'ssh_config',
	'starlark',
	'supercollider',
	'superhtml',
	'svelte',
	'sway',
	'swift',
	'systemverilog',
	'tablegen',
	'tcl',
	'teal',
	'templ',
	'terraform',
	'textproto',
	'tiger',
	'toml',
	'tsv',
	'turtle',
	'tsx',
	'typescript',
	'tyranoscript',
	'typst',
	'udev',
	'usd',
	'v',
	'vala',
	'vhdl',
	'vim',
	'vimdoc',
	'vue',
	'wgsl',
	'wgsl_bevy',
	'xcompose',
	'xml',
	'yaml',
	'yang',
	'zig',
	'ziggy',
	'ziggy_schema',
	'zsh',
}

api.nvim_create_autocmd('User', {
	pattern = 'TSUpdate',
	callback = function()
		require('nvim-treesitter.parsers').tyranoscript = {
			install_info = {
				queries = 'queries',
				-- Pinned void2610 grammar commit.
				revision = '58aeff5620fbb8f1a2f7b9bd8534d8f29db210c6',
				url = 'https://github.com/void2610/tree-sitter-tyranoscript',
			},
		}

		-- 2026-12-31 -- the generated parser for Blood (anomalyco/blood)
		-- lives in its own repository; the commit is pinned the same way
		-- so the installed parser matches the shipped queries (upstream
		-- editors/nvim) until the pin is raised on purpose.
		require('nvim-treesitter.parsers').blood = {
			install_info = {
				revision = '53868306130cb4039580b2d12bf9d57684f93ab8',
				url = 'https://github.com/anomalyco/tree-sitter-blood',
			},
		}
	end,
})

local BUFFER_BYTES_MAX = 2 * 1024 * 1024
local CAPTURES_MAX = 20000
local configured = {}
local options = {}

local function parser_for(bufnr)
	if not api.nvim_buf_is_loaded(bufnr) or vim.bo[bufnr].buftype ~= '' then
		return
	end
	local size = api.nvim_buf_get_offset(bufnr, api.nvim_buf_line_count(bufnr))
	if size < 0 or size > BUFFER_BYTES_MAX then
		return
	end
	return vim.treesitter.get_parser(bufnr, nil, { error = false })
end

local function attach(bufnr)
	local parser = parser_for(bufnr)
	if not parser then
		return
	end
	if options.highlight ~= false then
		local ok, err = pcall(vim.treesitter.start, bufnr)
		if not ok then
			vim.notify('Tree-sitter: ' .. tostring(err), vim.log.levels.WARN)
		end
	end
	if options.folds then
		for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
			if not configured[win] then
				configured[win] = { method = vim.wo[win].foldmethod, expr = vim.wo[win].foldexpr }
			end
			vim.wo[win].foldmethod = 'expr'
			vim.wo[win].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
		end
	end
end

local function register_languages()
	vim.treesitter.language.register('hcl', {
		'atlas-config',
		'atlas-plan',
		'atlas-rule',
		'atlas-schema-clickhouse',
		'atlas-schema-mssql',
		'atlas-schema-mysql',
		'atlas-schema-postgresql',
		'atlas-schema-redshift',
		'atlas-schema-sqlite',
		'atlas-test',
	})
	vim.treesitter.language.register('json', 'jsonc')
	vim.treesitter.language.register('markdown', 'mdx')
	vim.treesitter.language.register('systemverilog', 'verilog')
end

-- Neovim's bundled markdown highlights query sets `conceal_lines` on the
-- fence delimiter and info-string language captures. The highlighter turns
-- that into a point extmark that removes the whole delimiter line from the
-- screen grid, taking the renderer's fence label and borders with it. Read
-- the runtime query, drop exactly those two directives (the plain
-- `conceal` stays: the renderer conceals the delimiter text itself), and
-- install the result. Fails loud when the directives are not found as
-- expected, so a Neovim query change surfaces instead of silently
-- restoring the hidden lines.
local DIRECTIVE = '(#set! conceal_lines "")'

local function patch_markdown_highlights()
	local files = vim.treesitter.query.get_files('markdown', 'highlights')
	assert(#files > 0 and #files <= 8, 'markdown highlights query not found on runtimepath')
	local kept, stripped = {}, 0
	for _, file in ipairs(files) do
		for _, line in ipairs(vim.fn.readfile(file)) do
			-- A directive sits alone on its line, but the enclosing
			-- patterns' closing parens share that line; remove only the
			-- directive text and keep the parens.
			local at = line:find(DIRECTIVE, 1, true)
			if at then
				local rest = line:sub(1, at - 1) .. line:sub(at + #DIRECTIVE)
				assert(rest:match('^[%s%)]*$'), 'unexpected content beside a conceal_lines directive')
				stripped = stripped + 1
				line = rest
			end
			kept[#kept + 1] = line
		end
	end
	if stripped ~= 2 then
		error(
			('config.core.tree: expected 2 conceal_lines directives in the markdown highlights query, found %d'):format(
				stripped
			)
		)
	end
	local text = table.concat(kept, '\n')
	assert(not text:find('conceal_lines', 1, true), 'conceal_lines survived the markdown query patch')
	vim.treesitter.query.set('markdown', 'highlights', text)
end

---Use installed query captures without depending on a textobjects plugin.
---@param capture string For example 'function.outer', 'class.outer', or 'fold'.
---@param forward? boolean Defaults to next; false means previous.
---@param ending? boolean Jump to the last included byte instead of the start.
---@param query_name? string Defaults to 'textobjects'.
---@return boolean? jumped True when the cursor moved to a match.
---@return string? err Plain-language reason when nothing matched; only set when jumped is nil.
function M.jump(capture, forward, ending, query_name)
	assert(type(capture) == 'string' and #capture <= 128)
	local bufnr = api.nvim_get_current_buf()
	local parser = parser_for(bufnr)
	if not parser then
		return nil, 'No installed parser, or buffer exceeds 2 MiB'
	end
	local query = vim.treesitter.query.get(parser:lang(), query_name or 'textobjects')
	if not query then
		return nil, 'No installed ' .. (query_name or 'textobjects') .. ' query'
	end
	local trees = parser:parse()
	if not trees or not trees[1] then
		return nil, 'Parser returned no tree'
	end
	local cursor, best, visited = api.nvim_win_get_cursor(0), nil, 0
	local function before(a, b)
		return a[1] < b[1] or a[1] == b[1] and a[2] < b[2]
	end
	for id, node in query:iter_captures(trees[1]:root(), bufnr) do
		visited = visited + 1
		if visited > CAPTURES_MAX then
			return nil, 'Capture budget exceeded'
		end
		if query.captures[id] == capture:gsub('^@', '') then
			local sr, sc, er, ec = node:range()
			local target = { sr + 1, sc }
			if ending then
				if ec == 0 and er > sr then
					local line = api.nvim_buf_get_lines(bufnr, er - 1, er, false)[1] or ''
					target = { er, math.max(0, #line - 1) }
				else
					target = { er + 1, math.max(0, ec - 1) }
				end
			end
			if
				forward ~= false and before(cursor, target) and (not best or before(target, best))
				or forward == false and before(target, cursor) and (not best or before(best, target))
			then
				best = target
			end
		end
	end
	if not best then
		return nil, 'No matching capture in that direction'
	end
	vim.cmd("normal! m'")
	api.nvim_win_set_cursor(0, best)
	return true
end

function M.setup(opts)
	assert(opts == nil or type(opts) == 'table')
	M.teardown()
	options = vim.deepcopy(opts or {})
	register_languages()
	patch_markdown_highlights()
	local group = api.nvim_create_augroup('DiverNativeTree', { clear = true })
	api.nvim_create_autocmd({ 'BufWinEnter', 'FileType' }, {
		group = group,
		callback = function(args)
			attach(args.buf)
		end,
	})
	for _, buf in ipairs(api.nvim_list_bufs()) do
		attach(buf)
	end
end

function M.teardown()
	for win, saved in pairs(configured) do
		if api.nvim_win_is_valid(win) and vim.wo[win].foldexpr == 'v:lua.vim.treesitter.foldexpr()' then
			vim.wo[win].foldmethod, vim.wo[win].foldexpr = saved.method, saved.expr
		end
	end
	configured = {}
	local group = vim.fn.exists('#DiverNativeTree') == 1
	if group then
		api.nvim_del_augroup_by_name('DiverNativeTree')
	end
end

-- Compatibility entry points. Parsers/queries must be installed on runtimepath.
-- Native filetype indentation is retained; Neovim has no generic TS indent installer.
M.parsers = parsers
function M.textobjects()
	return M.jump
end
M.treesitter = M.setup
M.patch_markdown_highlights = patch_markdown_highlights
return M
