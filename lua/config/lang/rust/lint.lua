-- /qompassai/Diver/lua/config/lang/rust/lint.lua
-- Qompass AI Diver Rust Linter Config
---@module 'config.lang.rust.lint'
--
-- Rust's slice of the linter registry: filetype -> names.
-- Merged into linters.linters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- linters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	rust = { 'clippy' },
}
