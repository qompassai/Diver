--[[
#################################################################
# /qompassai/lua/dap/breakpoints.lua
# Qompass AI Debug Adapter Protocol (DAP) Breakpoints Module
# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 Qompass AI
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at:
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
# #################################################################
--]]
local api = vim.api
local non_empty = require('dap.utils').non_empty

---@class dap.bp
---@field buf integer
---@field line integer
---@field condition string?
---@field logMessage string?
---@field hitCondition string?
---@field state dap.Breakpoint?

---@type table<integer, table<integer, dap.bp>> buffer → sign id → bp
local bp_by_sign_by_buf = {}
local ns = 'dap_breakpoints'
local M = {}

---@param bufexpr? string|integer
---@return vim.fn.sign_getplaced.ret.item[]
local function get_breakpoint_signs(bufexpr)
    if bufexpr then
        return vim.fn.sign_getplaced(bufexpr, { group = ns })
    end
    local bufs_with_signs = vim.fn.sign_getplaced()
    local result = {}
    for _, buf_signs in ipairs(bufs_with_signs) do
        buf_signs = vim.fn.sign_getplaced(buf_signs.bufnr, { group = ns })[1]
        if #buf_signs.signs > 0 then
            table.insert(result, buf_signs)
        end
    end
    return result
end
---@param value number?
---@return integer?
local function as_integer(value)
    if type(value) ~= 'number' or value % 1 ~= 0 then
        return nil
    end

    local result = math.floor(value)
    ---@cast result integer
    return result
end
---@param bp dap.bp
---@return string sign name reflecting the breakpoint state
local function get_sign_name(bp)
    if bp.state and bp.state.verified == false then
        return 'DapBreakpointRejected'
    elseif non_empty(bp.condition) then
        return 'DapBreakpointCondition'
    elseif non_empty(bp.logMessage) then
        return 'DapLogPoint'
    else
        return 'DapBreakpoint'
    end
end

-- The Dap* signs are defined at load by lua/dap/dap.lua, but that module
-- is only required once a debug session is configured; the breakpoint
-- commands can run before it ever loads, and sign_place then fails with
-- E155 (unknown sign). Define any missing sign here, with the same
-- definitions dap.lua uses; sign_getdefined keeps this idempotent.
local sign_definitions = {
    DapBreakpoint = { text = 'B', texthl = 'SignColumn', linehl = '', numhl = '' },
    DapBreakpointCondition = { text = 'C', texthl = 'SignColumn', linehl = '', numhl = '' },
    DapBreakpointRejected = { text = 'R', texthl = 'SignColumn', linehl = '', numhl = '' },
    DapLogPoint = { text = 'L', texthl = 'SignColumn', linehl = '', numhl = '' },
    DapStopped = { text = '→', texthl = 'SignColumn', linehl = 'debugPC', numhl = '' },
}

local function ensure_signs()
    for name, definition in pairs(sign_definitions) do
        if vim.tbl_isempty(vim.fn.sign_getdefined(name)) then
            vim.fn.sign_define(name, definition)
        end
    end
end

---@param breakpoint dap.Breakpoint
function M.update(breakpoint)
    assert(breakpoint.id, 'To update a breakpoint it must have an id property')
    ensure_signs()
    for _, bp_by_sign in pairs(bp_by_sign_by_buf) do
        for sign_id, bp in pairs(bp_by_sign) do
            if bp.state and bp.state.id == breakpoint.id then
                local verified_changed = bp.state.verified ~= breakpoint.verified
                bp.state.verified = breakpoint.verified
                bp.state.message = breakpoint.message
                if verified_changed then
                    vim.fn.sign_place(
                        sign_id,
                        ns,
                        get_sign_name(bp),
                        bp.buf,
                        { lnum = bp.line, priority = 21 }
                    )
                end
                return
            end
        end
    end
end

---@param bufnr integer
---@param state dap.Breakpoint
function M.set_state(bufnr, state)
    ensure_signs()
    local lnum = as_integer(state.line)
    if not lnum or lnum < 1 then
        return
    end

    local ok, placements = pcall(vim.fn.sign_getplaced, bufnr, {
        group = ns,
        lnum = lnum,
    })
    if not ok then
        return
    end
    local signs = (placements[1] or {}).signs
    if not signs or next(signs) == nil then
        return
    end
    local breakpoints = bp_by_sign_by_buf[bufnr]
    if not breakpoints then
        return
    end
    for _, sign in pairs(signs) do
        local sign_id = as_integer(sign.id)
        if sign_id then
            local bp = breakpoints[sign_id]
            if bp then
                bp.state = state

                if state.verified == false then
                    vim.fn.sign_place(sign_id, ns, 'DapBreakpointRejected', bufnr, {
                        lnum = lnum,
                        priority = 21,
                    })
                end
            end
        end
    end
end

function M.remove(bufnr, lnum)
    local placements = vim.fn.sign_getplaced(bufnr, { group = ns, lnum = lnum })
    local signs = (placements[1] or {}).signs
    if signs and #signs > 0 then
        for _, sign in pairs(signs) do
            vim.fn.sign_unplace(ns, { buffer = bufnr, id = sign.id })
            -- Signs can exist without a registry entry (placed by another
            -- plugin or a restored session); guard the per-buffer table.
            local bp_by_sign = bp_by_sign_by_buf[bufnr]
            if bp_by_sign then
                bp_by_sign[sign.id] = nil
            end
        end
        return true
    else
        return false
    end
end

function M.remove_by_id(id)
    for _, bp_by_sign in pairs(bp_by_sign_by_buf) do
        for sign_id, bp in pairs(bp_by_sign) do
            if bp.state and bp.state.id == id then
                vim.fn.sign_unplace(ns, { buffer = bp.buf, id = sign_id })
                bp_by_sign_by_buf[bp.buf][sign_id] = nil
                return
            end
        end
    end
end

function M.toggle(opts, bufnr, lnum)
    opts = opts or {}
    ensure_signs()
    bufnr = bufnr or api.nvim_get_current_buf()
    lnum = lnum or api.nvim_win_get_cursor(0)[1]
    if lnum < 1 then
        -- A UI-less session can report the cursor on line 0; the only
        -- sane reading is the first line.
        lnum = 1
    end
    if M.remove(bufnr, lnum) and not opts.replace then
        return
    end
    local bp = { ---@type dap.bp
        buf = bufnr,
        line = lnum,
        condition = opts.condition,
        logMessage = opts.log_message,
        hitCondition = opts.hit_condition,
    }
    local sign_name = get_sign_name(bp)
    local sign_id = vim.fn.sign_place(0, ns, sign_name, bufnr, {
        lnum = lnum,
        priority = 21,
    })
    if sign_id ~= -1 then
        if not bp_by_sign_by_buf[bufnr] then
            bp_by_sign_by_buf[bufnr] = {}
        end
        bp_by_sign_by_buf[bufnr][sign_id] = bp
    end
end

function M.set(opts, bufnr, lnum)
    opts = opts or {}
    opts.replace = true
    M.toggle(opts, bufnr, lnum)
end
---@alias dap.BreakpointsByBuffer table<integer, dap.bp[]>
---@param bufexpr? integer|string
---@return dap.BreakpointsByBuffer
function M.get(bufexpr)
    local signs = get_breakpoint_signs(bufexpr)
    if #signs == 0 then
        return {}
    end
    ---@type dap.BreakpointsByBuffer
    local result = {}
    for _, buf_bp_signs in pairs(signs) do
        ---@type dap.bp[]
        local breakpoints = {}
        local bufnr = buf_bp_signs.bufnr
        result[bufnr] = breakpoints
        for _, bp in pairs(buf_bp_signs.signs) do
            local bp_entry = bp_by_sign_by_buf[bufnr][bp.id] or {}
            breakpoints[#breakpoints + 1] = {
                buf = bufnr,
                line = bp.lnum,
                condition = bp_entry.condition,
                hitCondition = bp_entry.hitCondition,
                logMessage = bp_entry.logMessage,
                state = bp_entry.state,
            }
        end
    end

    return result
end
function M.clear()
    vim.fn.sign_unplace(ns)
    bp_by_sign_by_buf = {}
end
do
    local function not_nil(x)
        return x ~= nil
    end
    function M.to_qf_list(breakpoints)
        local qf_list = {}
        for bufnr, buf_bps in pairs(breakpoints) do
            for _, bp in pairs(buf_bps) do
                local state = bp.state or {}
                local bp_line = api.nvim_buf_get_lines(bufnr, bp.line - 1, bp.line, false)
                local text_parts = {
                    table.unpack(bp_line, 1),
                    state.verified == false
                            and (state.message and 'Rejected: ' .. state.message or 'Rejected')
                        or nil,
                    non_empty(bp.logMessage) and 'Log message: ' .. bp.logMessage or nil,
                    non_empty(bp.condition) and 'Condition: ' .. bp.condition or nil,
                    non_empty(bp.hitCondition) and 'Hit condition: ' .. bp.hitCondition or nil,
                }
                local text = table.concat(vim.tbl_filter(not_nil, text_parts), ', ')
                table.insert(qf_list, {
                    bufnr = bufnr,
                    lnum = bp.line,
                    col = 0,
                    text = text,
                })
            end
        end
        return qf_list
    end
end

return M
