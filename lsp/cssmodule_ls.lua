-- /qompassai/Diver/lsp/cssmodule_ls.lua
-- Qompass AI Diver CSS Module LSP Spec
---@type vim.lsp.Config
return {
	cmd = { ---@type string[]
		'cssmodules-language-server',
	},
	filetypes = { ---@type string[]
		'javascript',
		'javascriptreact',
		'typescript',
		'typescriptreact',
	},
	root_markers = { ---@type string[]
		'package.json',
	}, ---@param client vim.lsp.Client
	init_options = { ---@type string[]
		camelCase = 'dashes',
	},
	on_attach = function(client, bufnr) ---@param bufnr integer
		client.server_capabilities.definitionProvider = false ---@type boolean
		vim.api.nvim_create_autocmd('BufWritePre', {
			buffer = bufnr,
			callback = function()
				vim.lsp.buf.document_highlight()
			end,
		})
	end,
}
