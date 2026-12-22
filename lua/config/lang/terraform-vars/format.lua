-- /qompassai/Diver/lua/config/lang/terraform-vars/format.lua
-- Qompass AI Diver Terraform-vars Formatter Config
---@module 'config.lang.terraform-vars.format'
--
-- Terraform-vars's slice of the formatter registry: filetype -> pipeline.
-- Merged into formatters.formatters_by_ft by the runner; tool definitions
-- live with each tool's primary language, in that language's
-- formatters/ dir under lua/config/lang/ (one home per tool, never copied).

return {
	['terraform-vars'] = { 'terraform_fmt', 'tofu_fmt' },
}
