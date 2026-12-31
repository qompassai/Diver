-- /qompassai/Diver/lua/config/lang/ts/init.lua
-- Qompass AI Diver Typescript Lang Config
--- TypeScript language config — settings for editing TypeScript/JavaScript.
---
--- Plain-language version: when you open a TypeScript or JavaScript file, this module applies the project's
--- TypeScript settings. It runs on TS/JS filetypes.
---@module 'config.lang.ts'
-----------------------------------------------------
local M = {}
-- A2A SDK: <LocalLeader>aa* maps (card/send/stream/get/cancel/install)
-- are wired for this filetype by ai.a2a.sdks.setup().
---Build the TypeScript language configuration table.
---@param _opts? table unused option overrides
---@return table cfg the TypeScript config table
function M.ts_cfg(_opts)
	return {}
end

---The MCP TypeScript SDK facet (packages, snippets, DAP shapes) for
---TypeScript projects. The facet itself lives in
---config.lang.ts.mcp_sdk; this is only its entry point from the
---suite init, loaded on demand, never at require time.
---@return table facet the config.lang.ts.mcp_sdk module
function M.mcp_sdk()
	return require('config.lang.ts.mcp_sdk')
end

return M
