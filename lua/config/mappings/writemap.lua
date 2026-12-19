-- /qompassai/Diver/lua/config/mappings/writemap.lua
-- Qompass AI Diver Config Mappings Writemap
---@module 'config.mappings.writemap'
-- Writing keymaps; leader accelerators for the research writing/review commands.
-- SPDX-License-Identifier: Apache-2.0
local core = require('config.mappings._core')

local M = {}
local OWNER = 'writemap'

function M.setup()
	M.teardown()
	core.install(OWNER, 0, {
		{ lhs = '<Leader>wj', rhs = '<Cmd>JournalNew<CR>', desc = 'Write: new journal manuscript' },
		{ lhs = '<Leader>wm', rhs = '<Cmd>ManuscriptNew<CR>', desc = 'Write: new manuscript' },
		{ lhs = '<Leader>wo', rhs = '<Cmd>ManuscriptOutline<CR>', desc = 'Write: manuscript outline' },
		{ lhs = '<Leader>ws', rhs = '<Cmd>SubmissionChecklist<CR>', desc = 'Write: submission checklist' },
		{ lhs = '<Leader>wr', rhs = '<Cmd>JournalReview<CR>', desc = 'Review: pick journal + review' },
		{ lhs = '<Leader>wn', rhs = '<Cmd>ReviewNew<CR>', desc = 'Review: new review' },
		{ lhs = '<Leader>wc', rhs = '<Cmd>ReviewComment<CR>', desc = 'Review: add comment' },
		{ lhs = '<Leader>wy', rhs = '<Cmd>ReviewSummary<CR>', desc = 'Review: summary' },
		{ lhs = '<Leader>wh', rhs = '<Cmd>MailSendHtml<CR>', desc = 'Send: HTML mail' },
		{ lhs = '<Leader>wt', rhs = '<Cmd>MailSendText<CR>', desc = 'Send: text mail' },
	})
end

function M.teardown()
	core.teardown(OWNER)
end

return M
