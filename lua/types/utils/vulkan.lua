#!/usr/bin/env lua
-- /qompassai/Diver/lua/types/utils/vulkan.lua
-- Qompass AI Diver Vulkan Util Types
---@module 'types.utils.vulkan'
---@meta
---@version                  JIT
---@class                    VulkanModule
---@field vulkan_layers_list                               fun(): nil
---@field vulkan_validation_status                         fun(): nil
---@field vulkan_run_with_validation                       fun(cmd: string): nil
---@field nvidia_summary                                   fun(): nil
---@field nvidia_watch                                     fun(interval?: number): nil
---@field dashboard                                        fun(): nil
local M = {}

-- Runtime note (2027-01-01): this file IS loaded at startup (init.lua
-- requires `types`), so top-level definitions here execute. The four
-- helper declarations below are checker-only -- the real implementations
-- are locals in `lua/dev/vulkan.lua`. As bare definitions they installed
-- no-op globals that any `name or fallback` probe would capture (the
-- defect class that hung :TSInstall via the `copcall` stub). The
-- `if false` guard keeps the declarations visible to the type checker
-- while the runtime never executes them.
if false then
---@param title                                            string
---@param lines                                            string[]
---@param ft?                                              string
function create_scratch(title, lines, ft) end

---@param fields                                           string[]
---@return string[]?                                       lines
---@return string?                                         error
function nvidia_smi_query(fields) end

---@param lines?                                           string[]
---@return string[]                                        layers
function parse_layers_from_vulkaninfo(lines) end

---@param cmd                                              string
---@return string[]?                                       lines
---@return string?                                         error
function run_cmd(cmd) end
end

return M
