-- tests/busted/unit/launcher_fuzzy_spec.lua
-- Busted unit specs for the launcher's fuzzy ranking adaptation
-- (Leg F §5.4.3): the matcher is reused, so these pin the launcher's
-- contract over it -- file order on empty query, tie order is file
-- order, refilter monotonicity, and the query bound. Matcher
-- internals stay covered by tests/completion/*.
-- Run from repo root: scripts/run-specs.sh (lua5.1 busted route).

-- The matcher uses LuaJIT's 'bit' (present in Neovim); plain lua5.1
-- busted has none, so the spec installs an arithmetic shim with the
-- same semantics for the small masks the matcher builds.
package.preload['bit'] = function()
	local function fold(a, b, keep)
		local result, place = 0, 1
		while a > 0 or b > 0 do
			local abit, bbit = a % 2, b % 2
			if keep(abit, bbit) then
				result = result + place
			end
			a = (a - abit) / 2
			b = (b - bbit) / 2
			place = place * 2
		end
		return result
	end
	return {
		bor = function(a, b) return fold(a, b, function(x, y) return x == 1 or y == 1 end) end,
		band = function(a, b) return fold(a, b, function(x, y) return x == 1 and y == 1 end) end,
		lshift = function(a, n) return a * 2 ^ n end,
	}
end

local menu = require('launcher.menu')

local function entries(names)
	local rows = {}
	for i, name in ipairs(names) do
		rows[i] = {
			name = name, cmd = { name:lower() }, config = '/c/' .. name, dir = 'cwd', shell = false,
		}
	end
	return rows
end

local function names_of(results)
	local names = {}
	for i, item in ipairs(results) do
		names[i] = item.text
	end
	return names
end

describe('launcher fuzzy ranking (validation)', function()
	it('empty query returns all entries in file order', function()
		local adapted = menu.pure.adapt(entries({ 'Zulu', 'Alpha', 'Mike' }))
		assert.are.same({ 'Zulu', 'Alpha', 'Mike' }, names_of(menu.pure.filter(adapted, nil, '', '')))
	end)

	it('matches a subsequence and drops non-matches', function()
		local adapted = menu.pure.adapt(entries({ 'Lazygit', 'Btop', 'Lazydocker' }))
		assert.are.same({ 'Lazygit', 'Lazydocker' }, names_of(menu.pure.filter(adapted, nil, '', 'lz')))
	end)

	it('is case-insensitive', function()
		local adapted = menu.pure.adapt(entries({ 'Lazygit', 'Btop' }))
		assert.are.same({ 'Lazygit' }, names_of(menu.pure.filter(adapted, nil, '', 'LAZY')))
	end)

	it('ranks a boundary match above a mid-word match', function()
		local adapted = menu.pure.adapt(entries({ 'Xgit', 'Git' }))
		local results = menu.pure.filter(adapted, nil, '', 'g')
		assert.are.equal('Git', results[1].text)
	end)

	it('ranks a consecutive run above a scattered match', function()
		local adapted = menu.pure.adapt(entries({ 'Gxix', 'Git' }))
		local results = menu.pure.filter(adapted, nil, '', 'gi')
		assert.are.equal('Git', results[1].text)
	end)

	it('no match returns an empty result set', function()
		local adapted = menu.pure.adapt(entries({ 'Btop', 'Htop' }))
		assert.are.equal(0, #menu.pure.filter(adapted, nil, '', 'zzz'))
	end)
end)

describe('launcher fuzzy ranking (adversarial)', function()
	it('tie order is file order -- and flips when file order flips', function()
		-- 'ab' scores identically against 'Xab' and 'Yab' (same
		-- positions, same boundary class); the tie must keep the
		-- incoming order in both directions.
		local first = menu.pure.adapt(entries({ 'Xab', 'Yab' }))
		assert.are.same({ 'Xab', 'Yab' }, names_of(menu.pure.filter(first, nil, '', 'ab')))
		local second = menu.pure.adapt(entries({ 'Yab', 'Xab' }))
		assert.are.same({ 'Yab', 'Xab' }, names_of(menu.pure.filter(second, nil, '', 'ab')))
	end)

	it('refilter on an extended query equals a fresh filter', function()
		local adapted = menu.pure.adapt(entries({ 'Lazygit', 'Lazydocker', 'Btop', 'Lynx' }))
		local step1 = menu.pure.filter(adapted, nil, '', 'l')
		local step2 = menu.pure.filter(adapted, step1, 'l', 'la')
		local step3 = menu.pure.filter(adapted, step2, 'la', 'laz')
		local fresh = menu.pure.filter(adapted, nil, '', 'laz')
		assert.are.same(names_of(fresh), names_of(step3))
	end)

	it('a shrunk query re-filters the full set, not the previous results', function()
		local adapted = menu.pure.adapt(entries({ 'Lazygit', 'Btop' }))
		local narrowed = menu.pure.filter(adapted, nil, '', 'laz')
		local widened = menu.pure.filter(adapted, narrowed, 'laz', 'b')
		assert.are.same({ 'Btop' }, names_of(widened))
	end)

	it('refuses a query over QUERY_BYTES_MAX instead of matching on it', function()
		local adapted = menu.pure.adapt(entries({ 'Btop' }))
		local long_query = string.rep('b', menu.bounds.QUERY_BYTES_MAX + 1)
		local results, err = menu.pure.filter(adapted, nil, '', long_query)
		assert.are.equal(0, #results)
		assert.is_string(err)
	end)

	it('renders the no-match placeholder only when the registry is non-empty', function()
		assert.are.same({ '  (no matches)' }, menu.pure.result_lines({}, 3))
		assert.are.same({ '  No apps yet.' }, menu.pure.result_lines({}, 0))
	end)
end)
