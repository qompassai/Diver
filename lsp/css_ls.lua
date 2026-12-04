-- /qompassai/Diver/lsp/css_ls.lua
-- Qompass AI VSCode Css LSP Config
---@type vim.lsp.Config
return {
	cmd = { ---@type string[]
		'vscode-css-language-server',
		'--stdio',
	},
	filetypes = { ---@type string[]
		'css',
		'scss',
		'less',
	},
	root_markers = { ---@type string[]
		'.git',
		'package.json',
	},
	init_options = { ---@type table
		provideFormatter = true,
	},
	settings = { ---@type table
		css = {
			validate = true,
		},
		scss = {
			validate = true,
		},
		less = {
			validate = true,
		},
		cssVariables = { ---@type string[]
			lookupFiles = {
				'**/*.css',
				'**/*.scss',
				'**/*.sass',
				'**/*.less',
			},
		},
	},
}
