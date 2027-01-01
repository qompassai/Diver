-- /qompassai/Diver/lua/config/mappings/blankmap.lua
-- Qompass AI Diver Config Mappings Blankmap
---@module 'config.mappings.blankmap'
-- Blank-buffer departure keys (Owner ruling 2026-12-18): a blank,
-- unnamed, normal buffer is a departure board, not a workspace, so
-- it carries a small set of buffer-local single keys that exist only
-- while the buffer is blank. Each key repeats an act that already
-- lives on the leader surface, in the same mnemonic letter:
--   f  find file            (navmap <leader>nf, config.nav.fzf.files)
--   r  choose recent file   (genmap <Leader>fo, :browse oldfiles)
--   a  AI agents pick+launch (harnessmap <Leader>ah, :AiAgents)
--   w  writing templates    (writemap's New acts, via a picker)
--   p  Phlow front-end      (phorgemap <leader>nd, open_phlow)
-- Deliberately absent: b/g/e/t/q were researched and not ruled;
-- s stays reserved for a session-restore act that does not exist
-- yet; u was superseded by the global <leader>m TUI menu, retired
-- 2026-12-31 in favour of the launcher.
-- The maps are installed through the _core watch/install idiom and
-- are cleared the moment the buffer gains a name, a buftype, or
-- content, so they can never shadow editing keys on real text.
-- SPDX-License-Identifier: Apache-2.0
local api = vim.api
local core = require('config.mappings._core')

local M = {}
local OWNER = 'blankmap'

-- Fetch bound for the blankness check: a departure buffer is a
-- handful of empty lines at most; anything larger is content by
-- definition here, and the check must stay cheap on TextChangedI.
local BLANK_LINES_MAX = 64

M.pure = {}

---The ruled key set, in ruling order. The spec pins this list so an
---unruled key can never drift in unnoticed.
---@type string[]
M.pure.keys = { 'f', 'r', 'a', 'w', 'p' }

---The writing templates the w picker offers: writemap's creation
---acts only (the commands that start a new piece from a template).
---ReviewComment/ReviewSummary operate on an existing review and the
---MailSend* acts send, so none of them is a template.
---@type { label: string, command: string }[]
M.pure.templates = {
	{ label = 'Journal manuscript', command = 'JournalNew' },
	{ label = 'Journal peer review', command = 'JournalReview' },
	{ label = 'Manuscript', command = 'ManuscriptNew' },
	{ label = 'Manuscript outline', command = 'ManuscriptOutline' },
	{ label = 'Peer review', command = 'ReviewNew' },
	{ label = 'Submission checklist', command = 'SubmissionChecklist' },
}

---Blankness over plain state, so the predicate is spec-testable
---without an editor: unnamed, normal buftype, and every line empty.
---@param name string buffer name ('' when unnamed)
---@param buftype string buffer 'buftype' ('' when normal)
---@param lines string[] buffer lines (a bounded prefix is enough
---when the caller also passes the true line count via line_count)
---@param line_count? integer total buffer line count
---@return boolean
function M.pure.is_blank(name, buftype, lines, line_count)
	if name ~= '' or buftype ~= '' then
		return false
	end
	if line_count ~= nil and line_count > #lines then
		return false
	end
	for index = 1, #lines do
		if lines[index] ~= '' then
			return false
		end
	end
	return true
end

---Call a config module function, reporting instead of erroring when
---the module is unavailable (the phorgemap rhs idiom).
---@param module_name string
---@param method string
local function call(module_name, method)
	local ok, module = pcall(require, module_name)
	if ok and type(module) == 'table' and type(module[method]) == 'function' then
		module[method]()
	else
		core.notify(module_name .. '.' .. method .. ' is unavailable')
	end
end

---The w picker: writemap's creation acts as templates, in the
---config's picker idiom (core.select, as ddxmap/lspmap use it).
---JournalNew and JournalReview are themselves picker flows
---(research.picker), so picking one continues into its own
---journal/type/format choices.
---@param bufnr integer
local function pick_writing(bufnr)
	local items = {}
	for _, template in ipairs(M.pure.templates) do
		items[#items + 1] = {
			label = template.label,
			run = core.command(template.command),
		}
	end
	core.select(bufnr, items, 'New writing:')
end

---@param bufnr integer
---@return NativeMapping[]
local function definitions(bufnr)
	return {
		{
			lhs = 'f',
			desc = 'Find file',
			rhs = function()
				call('config.nav.fzf', 'files')
			end,
		},
		{ lhs = 'r', desc = 'Choose recent file', rhs = '<Cmd>browse oldfiles<CR>' },
		{ lhs = 'a', desc = 'AI agents: pick + launch', rhs = core.command('AiAgents') },
		{
			lhs = 'w',
			desc = 'Write: pick a template',
			rhs = function()
				pick_writing(bufnr)
			end,
		},
		{
			lhs = 'p',
			desc = 'Phlow front-end (Phorge)',
			rhs = function()
				call('project.phorge', 'open_phlow')
			end,
		},
	}
end

---@param bufnr integer
local function attach(bufnr)
	local lines = api.nvim_buf_get_lines(bufnr, 0, BLANK_LINES_MAX, false)
	local blank = M.pure.is_blank(
		api.nvim_buf_get_name(bufnr),
		vim.bo[bufnr].buftype,
		lines,
		api.nvim_buf_line_count(bufnr)
	)
	if blank then
		core.install(OWNER, bufnr, definitions(bufnr))
	else
		core.clear(OWNER, bufnr)
	end
end

function M.setup()
	core.watch(OWNER, attach, { 'BufEnter', 'BufWinEnter', 'TextChanged', 'TextChangedI' })
end

function M.teardown()
	core.teardown(OWNER)
end

return M
