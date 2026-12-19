-- /qompassai/Diver/lua/project/phorge/axes.lua
-- Qompass AI Diver Phorge Wizard Axes
---@module 'project.phorge.axes'
-- The wizard's axes over the catalogue: platform × output ×
-- language (or file type, for Writing) × framework. The mapping
-- from a cell to its platform and output is EXPLICIT — one table
-- keyed by cell directory name, plus the rmcp framework rule —
-- so the Owner can read and edit it in one place. The legacy
-- panel kind is derived from the axes (KIND_FOR_AXES), never the
-- other way around; catalogue.template_cells stamps each cell
-- with its platform/output through for_cell().
-- SPDX-License-Identifier: Apache-2.0
local metadata = require('project.phorge.metadata')
local M = {}

-- ── 2. Constants (alphabetical) ───────────────────────────────────
---Cell directory name -> { platform, output }. A cell name with
---no entry (and a non-rmcp framework) derives nil axes: the
---cell stays out of the wizard, exactly as unmapped cells stayed
---out of the old panel. embedded-task cells are deliberately
---unmapped in v1 (no wizard platform covers embedded targets).
local AXES_BY_CELL = {
	['android-app'] = { 'mobile', 'application' },
	['bindings'] = { 'desktop', 'library' },
	['cli-tool'] = { 'desktop', 'script' },
	['desktop-app'] = { 'desktop', 'application' },
	['dual-app'] = { 'desktop', 'application' },
	['game-loop'] = { 'desktop', 'application' },
	['game-scene'] = { 'desktop', 'application' },
	['game-shell'] = { 'desktop', 'application' },
	['tui-app'] = { 'desktop', 'script' },
	['web-3d-app'] = { 'web', 'application' },
	['web-app'] = { 'web', 'application' },
	['web-service'] = { 'web', 'service' },
}

---(platform, output) -> legacy panel kind. Writing outputs are
---their own kinds and are handled by the panel's writing path,
---not this table.
local KIND_FOR_AXES = {
	['desktop/application'] = 'desktop',
	['desktop/library'] = 'library',
	['desktop/mcp'] = 'MCP server',
	['desktop/script'] = 'script',
	['mobile/application'] = 'mobile',
	['web/application'] = 'web app',
	['web/service'] = 'web app',
}

-- ── 4. Exported functions (alphabetical) ──────────────────────────
---Cells matching one (platform, output, language, framework).
---@param cells table[] PhorgeCell[]
---@param platform string
---@param output string
---@param language string
---@param framework string
---@return table[] matches
function M.cells_for(cells, platform, output, language, framework)
	local out = {}
	for _, cell in ipairs(cells) do
		local cell_platform, cell_output = M.for_cell(cell)
		if
			cell_platform == platform
			and cell_output == output
			and cell.language == language
			and cell.framework == framework
		then
			out[#out + 1] = cell
		end
	end
	return out
end

---The axes of one cell: the rmcp framework rule first (an MCP
---server runs host-side, under Desktop), then the explicit
---table. Stamped fields on the cell win when present.
---@param cell table PhorgeCell
---@return string|nil platform, string|nil output
function M.for_cell(cell)
	if cell.platform ~= nil or cell.output ~= nil then
		return cell.platform, cell.output
	end
	if cell.framework == 'rmcp' then
		return 'desktop', 'mcp'
	end
	local axes = AXES_BY_CELL[cell.cell]
	if axes == nil then
		return nil, nil
	end
	return axes[1], axes[2]
end

---Frameworks holding at least one cell for
---(platform, output, language), sorted.
---@param cells table[]
---@param platform string
---@param output string
---@param language string
---@return string[] frameworks
function M.frameworks_for(cells, platform, output, language)
	local seen, out = {}, {}
	for _, cell in ipairs(cells) do
		local cell_platform, cell_output = M.for_cell(cell)
		if
			cell_platform == platform
			and cell_output == output
			and cell.language == language
			and not seen[cell.framework]
		then
			seen[cell.framework] = true
			out[#out + 1] = cell.framework
		end
	end
	table.sort(out)
	return out
end

---The legacy panel kind for one (platform, output), nil when
---the pair has no kind (writing pairs included).
---@param platform string
---@param output string
---@return string|nil kind
function M.kind_for(platform, output)
	return KIND_FOR_AXES[platform .. '/' .. output]
end

---Languages holding at least one cell for (platform, output),
---sorted.
---@param cells table[]
---@param platform string
---@param output string
---@return string[] languages
function M.languages_for(cells, platform, output)
	local seen, out = {}, {}
	for _, cell in ipairs(cells) do
		local cell_platform, cell_output = M.for_cell(cell)
		if cell_platform == platform and cell_output == output and not seen[cell.language] then
			seen[cell.language] = true
			out[#out + 1] = cell.language
		end
	end
	table.sort(out)
	return out
end

---Output rows for one platform: every standard output for the
---platform, each flagged available when at least one cell backs
---it (writing outputs are always available — the writing
---pipeline is built in, not cell-backed).
---@param cells table[]
---@param platform string
---@return table[] rows { id = string, available = boolean }
function M.outputs_for(cells, platform)
	local present = {}
	for _, cell in ipairs(cells) do
		local cell_platform, cell_output = M.for_cell(cell)
		if cell_platform == platform and cell_output ~= nil then
			present[cell_output] = true
		end
	end
	local out = {}
	for _, id in ipairs(metadata.OUTPUTS_BY_PLATFORM[platform] or {}) do
		out[#out + 1] = { available = platform == 'writing' or present[id] == true, id = id }
	end
	return out
end

---Platform rows in step order, each flagged available when at
---least one cell backs it (writing always available).
---@param cells table[]
---@return table[] rows { id = string, available = boolean }
function M.platforms_for(cells)
	local present = {}
	for _, cell in ipairs(cells) do
		local cell_platform = M.for_cell(cell)
		if cell_platform ~= nil then
			present[cell_platform] = true
		end
	end
	local out = {}
	for _, platform in ipairs(metadata.PLATFORMS) do
		out[#out + 1] = {
			available = platform.id == 'writing' or present[platform.id] == true,
			id = platform.id,
		}
	end
	return out
end

---The platform a legacy kind belongs to (favorites and the
---kind-compat choose path sync the wizard axes from a kind).
---@param kind string|nil
---@return string|nil platform
function M.platform_for_kind(kind)
	if kind == 'desktop' or kind == 'script' or kind == 'library' or kind == 'MCP server' then
		return 'desktop'
	end
	if kind == 'web app' then
		return 'web'
	end
	if kind == 'research manuscript' or kind == 'grant submission' then
		return 'writing'
	end
	return nil
end

return M
