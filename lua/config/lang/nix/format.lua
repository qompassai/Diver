-- /qompassai/Diver/lua/config/lang/nix/format.lua
-- Qompass AI Diver Nix Formatter Config
---@module 'config.lang.nix.format'
--
-- Nix's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['nix'] = { 'alejandra', 'nixfmt', 'nixpkgs_fmt' },
}
