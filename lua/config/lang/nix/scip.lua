-- /qompassai/Diver/lua/config/lang/nix/scip.lua
-- Qompass AI Diver Nix SCIP Indexer
---@module 'config.lang.nix.scip'
--
-- The nix SCIP indexer definition, consumed by dev.scip.config.

---Native SCIP indexer definition for the Nix language.
---
---No verified Nix-language SCIP generator is currently available as a
---standard SCIP indexer. The fact that parts of the SCIP ecosystem use Nix
---for packaging/build infrastructure does not imply that they index Nix
---source code.
---
---This entry remains disabled until a compatible external `scip-nix`
---executable is installed or implemented.
---@type ScipIndexer
local indexer = {
	args = {
		'index',
		'.',
	},
	command = 'scip-nix',

	enabled = true,

	filetypes = {
		nix = true,
	},

	markers = {
		'.git',
		'default.nix',
		'flake.lock',
		'flake.nix',
		'shell.nix',
	},
}

return indexer
