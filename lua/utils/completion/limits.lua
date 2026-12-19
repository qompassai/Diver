-- /qompassai/Diver/lua/utils/completion/limits.lua
-- Qompass AI Diver Completion Engine Bounds
--
-- Every bound the completion engine honours, named in one place (Tiger
-- Style: bounded work, no hidden behaviour). Phase 1 of the completion
-- engine plan (diver-completion-engine-study-20261204/PLAN.md section 9).
---@module 'utils.completion.limits'

local M = {}

--- Responses cached per buffer, across all attached clients. Beyond the
--- bound the oldest response is evicted (cache.lua).
M.MAX_CACHED_RESPONSES = 8

--- Items kept from one client's response. Beyond the bound the engine
--- trusts server order and truncates instead of sorting locally
--- (sources/lsp.lua).
M.MAX_ITEMS_PER_SOURCE = 20000

--- Milliseconds a cached response may be served before the next request
--- revalidates it against the server (cache.lua). Under the revised
--- refilter rule (phase0/PHASE0-RECORD.md section 4) a response is
--- refiltered locally while it is fresh and its context is unchanged,
--- whatever its isIncomplete flag says; staleness and context changes
--- are what revalidate.
M.STALE_MS = 30000

return M
