-- /qompassai/Diver/lsp/perlp_ls.lua
-- Qompass AI PerlP LSP Spec
return ---@type vim.lsp.Config
{
	cmd = {
		'pls',
	},
	filetypes = {
		'perl',
	},
	root_markers = {
		'.git',
		'Makefile',
		'Build.PL',
		'cpanfile',
		'dist.ini',
	},
	init_options = {},
	settings = {
		pls = {
			perltidy = {
				perltidyrc = os.getenv('HOME') .. '/.perltidyrc',
			},
			perlcritic = {
				enabled = true,
				perlcriticrc = os.getenv('HOME') .. '/.perlcriticrc',
			},
			syntax = {
				enabled = true,
				perl = '/usr/bin/perl',
				args = {
					'arg1',
					'arg2',
				},
			},
			inc = {
				'${workspaceFolder}/lib',
			},
			cwd = '${workspaceFolder}',
		},
	},
}
