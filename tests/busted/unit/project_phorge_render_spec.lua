-- tests/busted/unit/project_phorge_render_spec.lua
-- Spec for project.phorge.render: the bounded jinja-subset renderer.
-- 10 validation + 10 adversarial = 20 tests.
-- Run from repo root: busted --run=unit tests/busted/unit/project_phorge_render_spec.lua

local render = require('project.phorge.render')

describe('project.phorge.render validation', function()
	it('substitutes a variable', function()
		assert.are.equal('hi demo', render.render('hi {{ name }}', { name = 'demo' }))
	end)

	it('substitutes several variables in one pass', function()
		local out = render.render('{{ a }}-{{ b }}-{{ a }}', { a = 'x', b = 'y' })
		assert.are.equal('x-y-x', out)
	end)

	it('takes the if branch when the literal matches', function()
		local out = render.render('{% if account == "ntranch" %}N{% else %}Q{% endif %}', { account = 'ntranch' })
		assert.are.equal('N', out)
	end)

	it('takes the else branch when the literal differs', function()
		local out = render.render('{% if account == "ntranch" %}N{% else %}Q{% endif %}', { account = 'qompassai' })
		assert.are.equal('Q', out)
	end)

	it('treats a present bare variable as true and an absent one as false', function()
		assert.are.equal('Y', render.render('{% if flag %}Y{% endif %}', { flag = 'set' }))
		assert.are.equal('', render.render('{% if flag %}Y{% endif %}', {}))
	end)

	it('passes raw blocks through untouched', function()
		assert.are.equal('{{ x }}', render.render('{% raw %}{{ x }}{% endraw %}', {}))
	end)

	it('nests if blocks', function()
		local tpl = '{% if a %}1{% if b %}2{% endif %}3{% endif %}'
		assert.are.equal('123', render.render(tpl, { a = 'x', b = 'y' }))
		assert.are.equal('13', render.render(tpl, { a = 'x' }))
	end)

	it('applies the replace filter with literal arguments', function()
		local out = render.render("{{ name | replace('-', '_') }}", { name = 'rmcp-demo-x' })
		assert.are.equal('rmcp_demo_x', out)
		local license = render.render("{{ kind | replace('-', '--') }}", { kind = 'Apache-2.0' })
		assert.are.equal('Apache--2.0', license)
	end)

	it('passes SCREAMING_CASE maintainer placeholders through literally', function()
		assert.are.equal('{{OWNER}}/{{REPO}}', render.render('{{OWNER}}/{{REPO}}', {}))
	end)

	it('recognises and strips the .jinja suffix', function()
		assert.is_true(render.is_template('Cargo.toml.jinja'))
		assert.is_false(render.is_template('Cargo.toml'))
		assert.are.equal('Cargo.toml', render.strip_suffix('Cargo.toml.jinja'))
		assert.are.equal('Cargo.toml', render.strip_suffix('Cargo.toml'))
	end)
end)

describe('project.phorge.render adversarial', function()
	it('errors on a missing variable instead of rendering empty', function()
		local out, err = render.render('{{ missing }}', {})
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on an unknown tag', function()
		local out, err = render.render('{% for x in y %}{% endfor %}', {})
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on an unterminated variable', function()
		local out, err = render.render('value: {{ name', { name = 'x' })
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on an unterminated raw block', function()
		local out, err = render.render('{% raw %}never closed', {})
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on endif without if', function()
		local out, err = render.render('text {% endif %}', {})
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on an unclosed if at end of input', function()
		local out, err = render.render('{% if a %}open', { a = 'x' })
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors past the if nesting bound', function()
		local tpl = ''
		for _ = 1, 9 do
			tpl = tpl .. '{% if a %}'
		end
		for _ = 1, 9 do
			tpl = tpl .. '{% endif %}'
		end
		local out, err = render.render(tpl, { a = 'x' })
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on an unsupported filter', function()
		local out, err = render.render('{{ name | upper }}', { name = 'x' })
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('still errors on a missing snake_case variable beside a placeholder', function()
		local out, err = render.render('{{OWNER}} {{ project_name }}', {})
		assert.is_nil(out)
		assert.is_not_nil(err)
	end)

	it('errors on a non-string template', function()
		assert.has_error(function()
			render.render(42, {})
		end)
	end)
end)
