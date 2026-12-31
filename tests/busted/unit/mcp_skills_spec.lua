-- tests/busted/unit/mcp_skills_spec.lua
-- Busted unit specs for ai.recon.skills (Tiger Style).
-- Validation + adversarial halves. Deterministic, no network.
-- Pins the loader's CURRENT behaviour as read in lua/ai/recon/skills.lua.
-- The helper vim stub has no vim.fs, so this spec installs a vim.fs.find
-- stub (real filesystem walk over the spec's own temp trees, honouring
-- the `limit` option) and otherwise uses real files on disk, because
-- read_skill_file reads through io.open.

local real_find = function(name, opts)
	opts = opts or {}
	local dir = opts.path or '.'
	assert(type(dir) == 'string' and dir:match('^[%w%._/%-]+$'), 'spec find stub: unsafe dir')
	local handle = io.popen("find '" .. dir .. "' -type f -name '" .. name .. "' 2>/dev/null", 'r')
	local out = {}
	if handle then
		for line in handle:lines() do
			out[#out + 1] = line
		end
		handle:close()
	end
	table.sort(out)
	if type(opts.limit) == 'number' then
		while #out > opts.limit do
			out[#out] = nil
		end
	end
	return out
end
_G.vim.fs = { find = real_find }

local skills = require('ai.recon.skills')

local counter = 0
local function tmpdir(tag)
	counter = counter + 1
	local dir = string.format('/tmp/diver_skills_spec_%s_%d', tag, counter)
	os.execute("rm -rf '" .. dir .. "'")
	os.execute("mkdir -p '" .. dir .. "'")
	return dir
end

local function write_file(path, content)
	local parent = path:match('^(.*)/[^/]*$')
	if parent then
		os.execute("mkdir -p '" .. parent .. "'")
	end
	local f = assert(io.open(path, 'w'))
	f:write(content)
	f:close()
end

local function skill_md(front_lines, body)
	return '---\n' .. table.concat(front_lines, '\n') .. '\n---\n' .. body
end

local function add_skill(root, sub, front_lines, body)
	write_file(root .. '/' .. sub .. '/SKILL.md', skill_md(front_lines, body))
end

describe('ai.recon.skills', function()
	describe('validation', function()
		it('loads a valid skill with all frontmatter fields', function()
			local dir = tmpdir('full')
			add_skill(dir, 'port-scan', {
				'name: port-scan',
				'description: Scan ports',
				'category: enumeration',
				'tags: [passive, osint]',
				'version: 1.2',
				'compatibility: nmap',
				'related_skills:',
				'  - host-disco',
				'  - banner-grab',
			}, 'Step 1: scan.\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			local s = skills.get('port-scan')
			assert.is_not_nil(s)
			assert.are.equal('Scan ports', s.description)
			assert.are.equal('enumeration', s.category)
			assert.are.same({ 'passive', 'osint' }, s.tags)
			assert.are.equal('1.2', s.version)
			assert.are.equal('nmap', s.compatibility)
			assert.are.same({ 'host-disco', 'banner-grab' }, s.related)
			assert.is_true(s.model_invocable)
			assert.are.equal('Step 1: scan.\n', s.body)
			assert.are.equal(dir .. '/port-scan', s.dir)
		end)

		it('applies defaults for absent optional fields', function()
			local dir = tmpdir('defaults')
			add_skill(dir, 'bare', { 'name: bare' }, 'Body.\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			local s = skills.get('bare')
			assert.are.equal('', s.description)
			assert.are.equal('recon', s.category)
			assert.are.same({}, s.tags)
			assert.are.same({}, s.related)
			assert.is_nil(s.version)
			assert.is_nil(s.compatibility)
			assert.is_true(s.model_invocable)
		end)

		it('accepts lowercase alphanumeric names with single hyphens', function()
			local dir = tmpdir('names')
			for _, n in ipairs({ 'a', 'abc123', 'a-b-c', 'a1-b2', 'x9' }) do
				add_skill(dir, n, { 'name: ' .. n }, 'B\n')
			end
			local loaded, errors = skills.scan(dir)
			assert.are.equal(5, loaded)
			assert.are.same({}, errors)
		end)

		it('scans an absent directory to zero skills and no errors', function()
			local loaded, errors = skills.scan('/tmp/diver_skills_spec_absent_no_such_dir')
			assert.are.equal(0, loaded)
			assert.are.same({}, errors)
			assert.are.same({}, skills.list())
			assert.are.same({}, skills.tool_defs())
			assert.is_nil(skills.get('anything'))
		end)

		it('scans an empty directory to zero skills and no errors', function()
			local dir = tmpdir('empty')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.same({}, errors)
			assert.are.same({}, skills.list())
		end)

		it('lists skills sorted by name regardless of file order', function()
			local dir = tmpdir('sorted')
			add_skill(dir, 'zeta', { 'name: zeta' }, 'Z\n')
			add_skill(dir, 'alpha', { 'name: alpha' }, 'A\n')
			add_skill(dir, 'mid', { 'name: mid' }, 'M\n')
			skills.scan(dir)
			local names = {}
			for _, s in ipairs(skills.list()) do
				names[#names + 1] = s.name
			end
			assert.are.same({ 'alpha', 'mid', 'zeta' }, names)
		end)

		it('excludes disable-model-invocation skills from tool_defs but keeps them listed', function()
			local dir = tmpdir('noinvoke')
			add_skill(dir, 'ref-doc', { 'name: ref-doc', 'disable-model-invocation: true' }, 'Ref\n')
			add_skill(dir, 'live-one', { 'name: live-one' }, 'Live\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(2, loaded)
			assert.are.same({}, errors)
			assert.is_not_nil(skills.get('ref-doc'))
			assert.is_false(skills.get('ref-doc').model_invocable)
			local defs = skills.tool_defs()
			assert.are.equal(1, #defs)
			assert.are.equal('recon.live-one', defs[1].name)
		end)

		it('builds the tool def shape with target required and args optional', function()
			local dir = tmpdir('tooldef')
			add_skill(dir, 'port-scan', { 'name: port-scan', 'description: Scan ports' }, 'Do the scan.\n')
			skills.scan(dir)
			local defs = skills.tool_defs()
			assert.are.equal(1, #defs)
			local d = defs[1]
			assert.are.equal('recon.port-scan', d.name)
			assert.are.equal('port-scan', d.title)
			assert.are.equal('Scan ports', d.description)
			assert.are.equal('Do the scan.\n', d.procedure)
			assert.are.equal('object', d.inputSchema.type)
			assert.are.same({ 'target' }, d.inputSchema.required)
			assert.are.equal('string', d.inputSchema.properties.target.type)
			assert.are.equal('array', d.inputSchema.properties.args.type)
			assert.are.equal('string', d.inputSchema.properties.args.items.type)
			assert.is_table(d.annotations)
		end)

		it('falls back to a generated description when none is given', function()
			local dir = tmpdir('descfallback')
			add_skill(dir, 'bare', { 'name: bare' }, 'B\n')
			skills.scan(dir)
			local defs = skills.tool_defs()
			assert.are.equal('Recon skill: bare', defs[1].description)
		end)

		it('passes the full markdown body through as the procedure', function()
			local dir = tmpdir('body')
			local body = '# Title\n\n- step one\n- step two\n\n```sh\nnmap target\n```\n'
			add_skill(dir, 'full-body', { 'name: full-body' }, body)
			skills.scan(dir)
			assert.are.equal(body, skills.get('full-body').body)
			assert.are.equal(body, skills.tool_defs()[1].procedure)
		end)

		it('setup sets the skills dir and scan() defaults to it', function()
			local dir = tmpdir('setup')
			add_skill(dir, 'via-setup', { 'name: via-setup' }, 'B\n')
			local saved = skills.skills_dir()
			skills.setup({ skills_dir = dir })
			assert.are.equal(dir, skills.skills_dir())
			local loaded, errors = skills.scan()
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			assert.is_not_nil(skills.get('via-setup'))
			skills.setup({ skills_dir = saved })
		end)

		it('loads a SKILL.md at the top level, not only in a subdirectory', function()
			local dir = tmpdir('toplevel')
			write_file(dir .. '/SKILL.md', skill_md({ 'name: top-level' }, 'Top\n'))
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			assert.are.equal(dir, skills.get('top-level').dir)
		end)

		it('normalises CRLF line endings in the body', function()
			local dir = tmpdir('crlf')
			write_file(dir .. '/crlf/SKILL.md', '---\r\nname: crlf\r\n---\r\nline1\r\nline2\r\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			assert.are.equal('line1\nline2\n', skills.get('crlf').body)
		end)

		it('execute reports an unknown skill through the callback', function()
			local dir = tmpdir('execunknown')
			skills.scan(dir)
			local got_ok, got
			skills.execute('nope', { target = 'x' }, 'agent', function(ok, result)
				got_ok, got = ok, result
			end)
			assert.is_false(got_ok)
			assert.are.equal('unknown skill: nope', got.error)
		end)
	end)

	describe('adversarial', function()
		it('rejects duplicate skill names and keeps the first', function()
			local dir = tmpdir('dup')
			add_skill(dir, 'one', { 'name: dup-name' }, 'First\n')
			add_skill(dir, 'two', { 'name: dup-name' }, 'Second\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('duplicate skill name: dup%-name'))
		end)

		it('rejects bad skill names', function()
			for _, bad in ipairs({ 'Bad', 'bad_name', '-bad', 'bad-', 'bad--name', 'bad.name', 'bad name' }) do
				local dir = tmpdir('badname')
				add_skill(dir, 'x', { 'name: ' .. bad }, 'B\n')
				local loaded, errors = skills.scan(dir)
				assert.are.equal(0, loaded, 'name should be rejected: ' .. bad)
				assert.are.equal(1, #errors)
				assert.is_truthy(errors[1]:find('bad skill name'), 'error for: ' .. bad)
			end
		end)

		it('rejects a skill with no name', function()
			local dir = tmpdir('noname')
			add_skill(dir, 'x', { 'description: No name here' }, 'B\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('skill missing name'))
		end)

		it('rejects a list-valued name as missing', function()
			local dir = tmpdir('listname')
			add_skill(dir, 'x', { 'name: [a, b]' }, 'B\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('skill missing name'))
		end)

		it('reports a file with no frontmatter fence', function()
			local dir = tmpdir('nofence')
			write_file(dir .. '/x/SKILL.md', 'name: x\n\nJust text, no fences.\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('missing frontmatter fence'))
		end)

		it('reports unterminated frontmatter', function()
			local dir = tmpdir('unterminated')
			write_file(dir .. '/x/SKILL.md', '---\nname: x\ndescription: never closed\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('unterminated frontmatter'))
		end)

		it('reports an empty file', function()
			local dir = tmpdir('emptyfile')
			write_file(dir .. '/x/SKILL.md', '')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('empty file'))
		end)

		it('ignores malformed frontmatter lines and loads the rest', function()
			local dir = tmpdir('malformed')
			add_skill(dir, 'x', { 'this line has no colon', 'name: survivor', '::: nonsense' }, 'B\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			assert.is_not_nil(skills.get('survivor'))
		end)

		it('truncates an oversized body at 64 KiB', function()
			local dir = tmpdir('bigbody')
			local body = string.rep('x', 70000)
			add_skill(dir, 'big-body', { 'name: big-body' }, body)
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			assert.are.equal(65536, #skills.get('big-body').body)
		end)

		it('still loads frontmatter larger than 8 KiB within the read window', function()
			-- FRONTMATTER_MAX only sizes the single read; it is not a
			-- parse-time rejection. A ~9 KiB description loads whole.
			local dir = tmpdir('bigfront')
			local desc = string.rep('d', 9000)
			add_skill(dir, 'big-front', { 'name: big-front', 'description: ' .. desc }, 'B\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.same({}, errors)
			assert.are.equal(9000, #skills.get('big-front').description)
		end)

		it('reports frontmatter that pushes the closing fence past the read window', function()
			-- Read window is FRONTMATTER_MAX + BODY_MAX + 16 = 73744
			-- bytes; a fence beyond it is never seen.
			local dir = tmpdir('hugefront')
			local desc = string.rep('d', 80000)
			add_skill(dir, 'huge-front', { 'name: huge-front', 'description: ' .. desc }, 'B\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.equal(1, #errors)
			assert.is_truthy(errors[1]:find('unterminated frontmatter'))
		end)

		it('refuses a scan whose find returns more than the max-skills bound', function()
			_G.vim.fs.find = function()
				local out = {}
				for i = 1, 513 do
					out[i] = '/nonexistent/' .. i .. '/SKILL.md'
				end
				return out
			end
			local loaded, errors = skills.scan('/tmp/diver_skills_spec_bound')
			_G.vim.fs.find = real_find
			assert.are.equal(0, loaded)
			assert.are.same({ 'skill count exceeds bound 512' }, errors)
			assert.are.same({}, skills.list())
		end)

		it('does not treat a directory named SKILL.md as a skill file', function()
			local dir = tmpdir('dirmask')
			os.execute("mkdir -p '" .. dir .. "/fake/SKILL.md'")
			local loaded, errors = skills.scan(dir)
			assert.are.equal(0, loaded)
			assert.are.same({}, errors)
		end)

		it('keeps a skill invocable when disable-model-invocation is false', function()
			local dir = tmpdir('invokeFalse')
			add_skill(dir, 'still-live', { 'name: still-live', 'disable-model-invocation: false' }, 'B\n')
			skills.scan(dir)
			assert.is_true(skills.get('still-live').model_invocable)
			assert.are.equal(1, #skills.tool_defs())
		end)

		it('execute refuses a reference-only skill before any gate', function()
			local dir = tmpdir('execref')
			add_skill(dir, 'ref-doc', { 'name: ref-doc', 'disable-model-invocation: true' }, 'Ref\n')
			skills.scan(dir)
			local got_ok, got
			skills.execute('ref-doc', { target = 'x' }, 'agent', function(ok, result)
				got_ok, got = ok, result
			end)
			assert.is_false(got_ok)
			assert.is_truthy(got.error:find('reference%-only'))
		end)

		it('execute rejects an empty target before any gate', function()
			local dir = tmpdir('execbadtgt')
			add_skill(dir, 'live-one', { 'name: live-one' }, 'B\n')
			skills.scan(dir)
			local got_ok, got
			skills.execute('live-one', { target = '' }, 'agent', function(ok, result)
				got_ok, got = ok, result
			end)
			assert.is_false(got_ok)
			assert.is_truthy(got.error:find('params%.target'))
		end)

		it('setup asserts on a non-string skills_dir', function()
			assert.has_error(function()
				skills.setup({ skills_dir = 42 })
			end)
		end)

		it('scan asserts on a non-string dir', function()
			assert.has_error(function()
				skills.scan(42)
			end)
		end)

		it('keeps loading good skills alongside broken ones', function()
			local dir = tmpdir('mixed')
			add_skill(dir, 'good', { 'name: good-one' }, 'G\n')
			write_file(dir .. '/broken/SKILL.md', 'no fences here\n')
			add_skill(dir, 'bad', { 'name: BAD NAME' }, 'B\n')
			local loaded, errors = skills.scan(dir)
			assert.are.equal(1, loaded)
			assert.are.equal(2, #errors)
			assert.is_not_nil(skills.get('good-one'))
		end)
	end)
end)
