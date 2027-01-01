-- /qompassai/Diver/lsp/blood_ls.lua
-- Qompass AI Diver Blood LSP Config
---@source https://github.com/anomalyco/blood
--
-- Adapted from anomalyco/blood editors/nvim (MIT): the server is
-- `blood lsp` over stdio (diagnostics, hover, go-to-definition,
-- document/workspace symbols, folding ranges; read-only today).
-- Root logic checks workspace.blood before package.blood, so workspace
-- members attach at the workspace root, with .git as the last resort.
-- Guard (the opencl_ls pattern): when the `blood` executable is not on
-- PATH the server is not started and no error is raised; one INFO note
-- says why, once per session.

---@param bufnr integer
---@param on_dir fun(root_dir: string)
local function root_dir(bufnr, on_dir)
	if vim.fn.executable('blood') ~= 1 then
		vim.schedule(function()
			vim.notify_once(
				'blood language server was not started: the `blood` executable is not on PATH. '
					.. 'Install the Blood toolchain (https://blood-lang.org) to enable it.',
				vim.log.levels.INFO,
				{ title = 'Blood LSP' }
			)
		end)

		return
	end

	local name = vim.api.nvim_buf_get_name(bufnr)

	if name == '' then
		return
	end

	local root = vim.fs.root(name, 'workspace.blood') or vim.fs.root(name, 'package.blood') or vim.fs.root(name, '.git')

	if root then
		on_dir(root)
	end
end

return ---@type vim.lsp.Config
{
	cmd = {
		'blood',
		'lsp',
	},

	filetypes = {
		'blood',
	},

	root_dir = root_dir,
}
