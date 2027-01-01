-- /qompassai/Diver/lua/config/lang/php/init.lua
-- Qompass AI Diver PHP Lang Config
---@module 'config.lang.php'
local M = {}
local api = vim.api
local ERROR = vim.log.levels.ERROR
local fn = vim.fn
local formatters = require('config.core.formatters')
local group = api.nvim_create_augroup('PHP', {
	clear = true,
})
local header = require('dev.docs.header')
local INFO = vim.log.levels.INFO
local jobstart = vim.fn.jobstart
local modernize = require('config.lang.modernize')
local notify = vim.notify
local platform = require('utils.platform')

---Publish the current package with Composer. Packagist has no upload
---endpoint: packages are read from VCS tags. The check step runs
---`composer validate`; the bang form (:PhpPublish!) only restates the
---release step (tag + push, then Packagist picks the tag up). No
---credentials pass through this hook.
---@param bang boolean true to show the live release step
local function publish_package(bang)
	local cmd = { 'composer', 'validate' }
	notify('publish: ' .. table.concat(cmd, ' '), INFO)
	jobstart(cmd, {
		cwd = fn.expand('%:p:h'),
		stdout_buffered = true,
		on_stdout = function(_, data, _)
			if data then
				vim.schedule(function()
					notify(table.concat(data, '\n'), INFO)
				end)
			end
		end,
		on_stderr = function(_, data, _)
			if data then
				vim.schedule(function()
					notify(table.concat(data, '\n'), ERROR)
				end)
			end
		end,
		on_exit = function(_, code, _)
			vim.schedule(function()
				notify(('publish check exited with code %d'):format(code), code == 0 and INFO or ERROR)
				if bang then
					notify(
						'php: release = tag the version in VCS and push the tag; '
							.. 'Packagist reads the tag (no upload command exists)',
						INFO
					)
				end
			end)
		end,
	})
end

---Create a buffer-local user command when a PHP buffer opens.
---Lang commands only exist in buffers of their own language: they never
---pollute `:` completion elsewhere.
---@param name string command name
---@param callback function|string command implementation
---@param opts? table nvim_create_user_command options
local function buf_command(name, callback, opts)
	vim.api.nvim_create_autocmd('FileType', {
		pattern = 'php',
		desc = ('Buffer-local command: %s'):format(name),
		callback = function(args)
			vim.api.nvim_buf_create_user_command(args.buf, name, callback, opts or {})
		end,
	})
end

api.nvim_create_autocmd('BufNewFile', {
	group = group,
	pattern = {
		'*.php',
	},
	callback = function()
		if api.nvim_buf_get_lines(0, 0, 1, false)[1] ~= '' then
			return
		end
		local filepath = fn.expand('%:p')
		local shebang = '#!/usr/bin/env php'
		local hdr = header.make_header(filepath, '//')
		local lines = { shebang, '' }
		vim.list_extend(lines, hdr)
		api.nvim_buf_set_lines(0, 0, 0, false, lines)
		vim.cmd('normal! G')
	end,
})

vim.api.nvim_create_autocmd('BufWritePost', {
	group = group,
	pattern = '*.php',
	callback = function(args)
		fn.jobstart({
			'php',
			'-l',
			vim.api.nvim_buf_get_name(args.buf),
		}, {
			stdout_buffered = true,
			stderr_buffered = true,
			on_stdout = function(_, data, _)
				if not data then
					return
				end
				local out = table.concat(data, '')
				if out ~= '' then
					vim.schedule(function()
						vim.notify('php -l: ' .. out, vim.log.levels.INFO)
					end)
				end
			end,
			on_stderr = function(_, data, _)
				if not data then
					return
				end
				local out = table.concat(data, '')
				if out ~= '' then
					vim.schedule(function()
						vim.notify('php -l (err): ' .. out, vim.log.levels.WARN)
					end)
				end
			end,
		})
	end,
})

api.nvim_create_autocmd('LspAttach', {
	callback = function(args)
		local client_id = args.data and args.data.client_id
		if not client_id then
			return
		end
		local client = vim.lsp.get_client_by_id(client_id)
		if not client then
			return
		end
		if client:supports_method('textDocument/foldingRange') then
			local win = vim.api.nvim_get_current_win()
			vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
		end
	end,
})

api.nvim_create_autocmd('LspAttach', {
	group = group,
	callback = function(args)
		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if client and (client.name == 'intelephense' or client.name == 'phpactor') then
			vim.bo[args.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'
		end
	end,
})

formatters.register_stage({
	name = 'php_lsp_format_current',
	priority = 426,
	patterns = {
		'*.php',
		'*.phtml',
	},
	desc = 'Format PHP sources with the attached LSP client before save',
	run = function()
		vim.lsp.buf.format()
	end,
})

formatters.register_stage({
	name = 'php_fixall',
	priority = 427,
	patterns = {
		'*.php',
		'*.phtml',
	},
	desc = 'Apply source.fixAll code actions to PHP sources before save',
	run = function()
		vim.lsp.buf.code_action({
			context = {
				diagnostics = {},
				only = {
					'source.fixAll',
				},
			},
			apply = true,
		})
	end,
})

formatters.register_stage({
	name = 'php_lsp_format_sync',
	priority = 428,
	patterns = { '*.php' },
	desc = 'Synchronous LSP format pass for PHP sources before save',
	run = function(bufnr)
		vim.lsp.buf.format({
			bufnr = bufnr,
			async = false,
		})
	end,
})

formatters.register_stage({
	name = 'php_organize_imports',
	priority = 429,
	patterns = {
		'*.php',
		'*.phtml',
	},
	desc = 'Organize imports in PHP sources before save',
	run = function(bufnr)
		local diagnostics = vim.diagnostic.get(bufnr)
		vim.lsp.buf.code_action({
			context = {
				diagnostics = diagnostics,
				only = {
					'source.organizeImports',
					'source.fixAll',
				},
				triggerKind = vim.lsp.protocol.CodeActionTriggerKind.Source,
			},
			apply = true,
			filter = function(_, client_id)
				local client = vim.lsp.get_client_by_id(client_id)
				return client ~= nil and (client.name == 'intelephense' or client.name == 'phpactor')
			end,
		})
	end,
})

buf_command('PhpCodeAction', function()
	local diagnostics = vim.diagnostic.get(0)
	vim.lsp.buf.code_action({
		context = {
			diagnostics = diagnostics,
			only = {
				'quickfix',
				'refactor',
				'source.organizeImports',
				'source.fixAll',
			},
		},
		filter = function(_, client_id)
			local client = vim.lsp.get_client_by_id(client_id)
			return client ~= nil and (client.name == 'intelephense' or client.name == 'phpactor')
		end,
		apply = true,
	})
end, { desc = 'PHP code actions (quickfix/refactor/imports)' })

buf_command('PhpPublish', function(args)
	publish_package(args.bang)
end, { bang = true, desc = 'composer validate; :PhpPublish! restates the Packagist tag flow' })

buf_command('PhpQuickfix', function()
	local diagnostics = vim.diagnostic.get(0)
	vim.lsp.buf.code_action({
		context = {
			diagnostics = diagnostics,
			only = { 'quickfix' },
			triggerKind = vim.lsp.protocol.CodeActionTriggerKind.Invoked,
		},
		apply = true,
	})
end, { desc = 'Apply PHP quickfix code actions' })

buf_command('PhpRangeAction', function()
	local bufnr = 0
	local diagnostics = vim.diagnostic.get(bufnr)
	local start_pos = vim.api.nvim_buf_get_mark(bufnr, '<')
	local end_pos = vim.api.nvim_buf_get_mark(bufnr, '>')
	vim.lsp.buf.code_action({
		context = {
			diagnostics = diagnostics,
			only = {
				'quickfix',
				'refactor.extract',
			},
		},
		range = {
			start = {
				start_pos[1],
				start_pos[2],
			},
			['end'] = {
				end_pos[1],
				end_pos[2],
			},
		},
		filter = function(_, client_id)
			local client = vim.lsp.get_client_by_id(client_id)
			return client ~= nil and (client.name == 'intelephense' or client.name == 'phpactor')
		end,
		apply = false,
	})
end, {
	desc = 'PHP range code actions',
	range = true,
})

buf_command('PhpStan', function()
	if fn.executable('phpstan') == 1 then
		vim.cmd('!phpstan analyse')
	else
		notify('phpstan not found in PATH', vim.log.levels.ERROR)
	end
end, {
	desc = 'Run PHPStan analysis',
})

buf_command('PhpTest', function()
	if fn.executable('phpunit') == 0 then
		notify('phpunit not found in PATH', vim.log.levels.ERROR)
		return
	end
	fn.jobstart({
		'phpunit',
		fn.expand('%:p'),
	}, {
		detach = true,
	})
end, { desc = 'Run PHPUnit for current file' })

---Resolve the Laravel Pint executable for the current buffer's project.
---
---Plain-language version: Pint ships with the project, not the system:
---`composer require laravel/pint --dev` puts it at `vendor/bin/pint`
---under the project root (found by walking up from the current file to
---pint.json / composer.json / .git), and that copy always wins. A bare
---`pint` on PATH is trusted only when its `--version` output proves it
---is Laravel Pint (`Pint <semver>`, exit 0 -- verified against the
---official pint.phar v1.33.0): on this machine /usr/bin/pint is an
---unrelated Go tool (the Prometheus rule linter), and it must never be
---run as the PHP code-style fixer.
---@return string? executable resolved Pint executable
---@return string root project root the run belongs to
---@return boolean path_rejected a PATH pint exists but is not Laravel Pint
local function pint_executable()
	local filename = fn.expand('%:p')
	local start = filename ~= '' and vim.fs.dirname(filename) or fn.getcwd()
	local root = vim.fs.root(start, { 'pint.json', 'composer.json', '.git' }) or start
	local vendor = vim.fs.joinpath(root, 'vendor', 'bin', 'pint')
	-- On Windows the composer shim is pint.bat; the bare path never
	-- matches there. find() returns whichever form exists.
	local vendor_found = platform.find({ vendor .. '.bat', vendor })
	if vendor_found ~= nil then
		return vendor_found, root, false
	end
	if fn.executable('pint') == 1 then
		local candidate = fn.exepath('pint')
		local out = fn.system({ candidate, '--version' })
		local first = vim.trim(out or ''):match('^[^\n]*') or ''
		if
			vim.v.shell_error == 0
			and (first:match('^Laravel Pint %d+%.%d+%.%d+') or first:match('^Pint %d+%.%d+%.%d+'))
		then
			return candidate, root, false
		end
		return nil, root, true
	end
	return nil, root, false
end

---Run Laravel Pint over the current project, at the project root so
---Pint discovers the project's pint.json there. Fix mode rewrites
---files to the project's profile (or Pint's built-in Laravel preset
---when no pint.json exists); the bang form (:Pint!) is check-only
---(`--test`): nothing is rewritten, and Pint's non-zero exit means
---code style errors were found.
---@param test boolean true for check-only mode
local function run_pint(test)
	local executable, root, path_rejected = pint_executable()
	if not executable then
		if path_rejected then
			notify('pint in PATH is not Laravel Pint; install laravel/pint in the project to use :Pint', ERROR)
		else
			notify('pint not found in PATH', ERROR)
		end
		return
	end
	local cmd = platform.script_argv(executable, test and { '--test' } or {})
	notify('pint: ' .. table.concat(cmd, ' '), INFO)
	jobstart(cmd, {
		cwd = root,
		env = { NO_COLOR = '1' },
		stdout_buffered = true,
		stderr_buffered = true,
		on_stdout = function(_, data, _)
			if data then
				vim.schedule(function()
					local out = table.concat(data, '\n')
					if vim.trim(out) ~= '' then
						notify(out, INFO)
					end
				end)
			end
		end,
		on_stderr = function(_, data, _)
			if data then
				vim.schedule(function()
					local out = table.concat(data, '\n')
					if vim.trim(out) ~= '' then
						notify(out, ERROR)
					end
				end)
			end
		end,
		on_exit = function(_, code, _)
			vim.schedule(function()
				if test then
					if code == 0 then
						notify('pint --test: no code style errors found', INFO)
					else
						notify(('pint --test: code style errors found (exit %d)'):format(code), ERROR)
					end
				else
					notify(('pint exited with code %d'):format(code), code == 0 and INFO or ERROR)
					if code == 0 then
						vim.cmd('checktime')
					end
				end
			end)
		end,
	})
end

buf_command('Pint', function(args)
	run_pint(args.bang)
end, {
	bang = true,
	desc = 'Run Laravel Pint on the project; :Pint! checks only (--test)',
})

local REPLACEMENTS = {
	{ '\\$HTTP_GET_VARS\\b', '$_GET' },
	{ '\\$HTTP_POST_VARS\\b', '$_POST' },
	{ '\\bmoney_format\\s*\\(', 'NumberFormatter::format(' },
}

---Modernize deprecated php syntax in the current buffer.
function M.modernize()
	modernize.buffer('php', REPLACEMENTS, 'php')
end

function M.php_dap()
	local dap = require('config.core.dap')
	dap.adapters.php = {
		type = 'executable',
		command = 'node',
		args = {
			os.getenv('HOME') .. '/.local/share/vscode-php-debug/out/phpDebug.js',
		},
	}
	dap.configurations.php = {
		{
			type = 'php',
			request = 'launch',
			name = 'Listen for Xdebug',
			port = 9003,
			pathMappings = {
				['/var/www/html'] = '${workspaceFolder}',
			},
		},
	}
end

return M
