-- /qompassai/Diver/lsp/o_ls.lua
-- Qompass AI Diver Odin LSP Config
---@source https://github.com/DanielGavin/ols
--
-- OLS is the Odin language server (DanielGavin/ols); it ships in one
-- release with odinfmt, the toolchain's own formatter. The estate
-- install of record is the matched pair at /opt/ols/bin (ols
-- dev-2026-12, matching Odin dev-2026-12 at /opt/odin/bin); an `ols`
-- on PATH wins when one exists.
-- Root logic: the directory holding the project's ols.json (or
-- ols.jsonc) is the root OLS reads its configuration and collections
-- from; .git is the fallback for unconfigured projects, and a loose
-- file roots at its own directory (single-file support).
-- Guard (the opencl_ls / blood_ls pattern): when no `ols` executable
-- is found -- neither on PATH nor at /opt/ols/bin/ols -- the server
-- is not started and no error is raised; one INFO note says why,
-- once per session.

---@return string|nil
local function find_ols()
	if vim.fn.executable('ols') == 1 then
		return 'ols'
	end

	if vim.fn.executable('/opt/ols/bin/ols') == 1 then
		return '/opt/ols/bin/ols'
	end

	return nil
end

---@param bufnr integer
---@param on_dir fun(root_dir: string)
local function root_dir(bufnr, on_dir)
	if find_ols() == nil then
		vim.schedule(function()
			vim.notify_once(
				'ols language server was not started: no `ols` executable was found on PATH '
					.. 'or at /opt/ols/bin/ols. Install the Odin toolchain (https://odin-lang.org) '
					.. 'with ols (https://github.com/DanielGavin/ols) to enable it.',
				vim.log.levels.INFO,
				{ title = 'Odin LSP' }
			)
		end)

		return
	end

	local name = vim.api.nvim_buf_get_name(bufnr)

	if name == '' then
		return
	end

	local root = vim.fs.root(name, 'ols.json') or vim.fs.root(name, 'ols.jsonc') or vim.fs.root(name, '.git')

	if root then
		on_dir(root)
	else
		on_dir(vim.fs.dirname(name))
	end
end

return ---@type vim.lsp.Config
{
	cmd = {
		find_ols() or 'ols',
	},

	filetypes = {
		'odin',
	},

	root_dir = root_dir,
}
