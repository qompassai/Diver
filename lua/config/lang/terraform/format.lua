-- /qompassai/Diver/lua/config/lang/terraform/format.lua
-- Qompass AI Diver Terraform Formatter Config
---@module 'config.lang.terraform.format'
--
-- Terraform's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['terraform'] = { 'terraform_fmt', 'tofu_fmt' },
}
