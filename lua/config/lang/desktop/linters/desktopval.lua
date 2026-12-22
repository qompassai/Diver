-- /qompassai/Diver/lua/config/lang/desktop/linters/desktopval.lua
-- Qompass AI Diver desktop-file-validate Linter Spec
---@module 'config.lang.desktop.linters.desktopval'
-- ----------------------------------------
return ---@type vim.lint.Config
{
	append_fname = true,
	args = {
		--'--no-hints',
		'--warn-kde',
	},
	cmd = 'desktop-file-validate',
	env = nil,
	ignore_exitcode = false,
	name = 'desktop-file-validate',
	---@param output string
	---@param bufnr integer
	---@return vim.lint.Diagnostic[]
	parser = function(output, bufnr)
		---@type vim.lint.Diagnostic[]
		local diagnostics = {}
		if output == '' then
			return diagnostics
		end
		local bufname = vim.api.nvim_buf_get_name(bufnr) ---@type string
		local filename = vim.fs.basename(bufname)
		for line in vim.gsplit(output, '\n', { plain = true, trimempty = true }) do
			local path, lnum, msg = line:match('^(.-):(%d+):%s*(.+)$')
			if path and lnum and msg then
				lnum = tonumber(lnum) - 1
				local base = vim.fs.basename(path)
				if base == filename or path == bufname then
					diagnostics[#diagnostics + 1] = {
						col = 0,
						end_col = 1,
						end_lnum = lnum, ---@type number
						lnum = lnum, ---@type number
						message = msg,
						severity = vim.diagnostic.severity.ERROR,
						source = 'desktop-file-validate',
					}
				end
			end
		end

		return diagnostics
	end,
	stdin = false,
	stream = 'stderr',
}
