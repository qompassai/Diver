-- /qompassai/Diver/lua/config/lang/rust/scip.lua
-- Qompass AI Diver Rust SCIP Indexer
---@module 'config.lang.rust.scip'
--
-- The rust SCIP indexer definition, consumed by dev.scip.config.

---Arguments passed to rust-analyzer.
---
---rust-analyzer provides SCIP generation directly through:
---
---    rust-analyzer scip .
---
---The final `.` indexes the Rust workspace rooted at the cwd selected by the
---native SCIP framework.
---@type string[]
local args = {
	'scip',
	'.',
}

---@type ScipIndexer
local indexer = {
	args = args,

	command = 'rust-analyzer',

	filetypes = {
		rust = true,
	},

	markers = {
		'.git',
		'Cargo.lock',
		'Cargo.toml',
		'rust-toolchain',
		'rust-toolchain.toml',
	},
}

return indexer
