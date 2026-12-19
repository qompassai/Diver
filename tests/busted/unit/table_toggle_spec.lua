-- tests/busted/unit/table_toggle_spec.lua
-- Spec for utils.table_toggle: the pure shape-planning core - field
-- splitting across strings, nesting and long brackets, expansion,
-- collapse, and the explicit refusals (comments, multi-line fields,
-- over-width collapse, empty constructors).
-- Run from repo root: busted --run=unit tests/busted/unit/table_toggle_spec.lua

if not _G.vim then
    _G.vim = { api = {}, bo = {}, log = { levels = {} } }
end

local table_toggle = require('utils.table_toggle')
local plan = table_toggle._plan
local split_fields = table_toggle._split_fields

describe('utils.table_toggle split_fields', function()
    it('splits simple fields in source order', function()
        local fields = split_fields(" 'tool', 'target' ")
        assert.are.same({ "'tool'", "'target'" }, fields)
    end)

    it('ignores commas inside quoted strings', function()
        local fields = split_fields([[ 'a,b', "c" ]])
        assert.are.same({ "'a,b'", '"c"' }, fields)
    end)

    it('honors escaped quotes inside strings', function()
        local fields = split_fields([[ 'a\'b', 'c' ]])
        assert.are.same({ "'a\\'b'", "'c'" }, fields)
    end)

    it('does not split at commas inside nested tables or calls', function()
        local fields = split_fields(' x = { 1, 2 }, f(3, 4), y = 5 ')
        assert.are.same({ 'x = { 1, 2 }', 'f(3, 4)', 'y = 5' }, fields)
    end)

    it('treats explicit index brackets as ordinary field text', function()
        local fields = split_fields(" [1] = 'tool', [2] = 'target' ")
        assert.are.same({ "[1] = 'tool'", "[2] = 'target'" }, fields)
    end)

    it('treats long strings as opaque, brackets and commas included', function()
        local fields = split_fields(" [[a, ]], 'b' ")
        assert.are.same({ '[[a, ]]', "'b'" }, fields)
    end)

    it('reports the expanded tail after a trailing comma', function()
        local fields, _, tail_newline = split_fields("\n    'a',\n    'b',\n")
        assert.are.same({ "'a'", "'b'" }, fields)
        assert.is_true(tail_newline)
    end)
end)

describe('utils.table_toggle plan', function()
    it('expands a single-line constructor, one field per line', function()
        local lines = plan('local t = {', " 'tool', 'target' ", '', '', '    ')
        assert.are.same({ 'local t = {', "    'tool',", "    'target',", '}' }, lines)
    end)

    it('expands with the call suffix kept on the closing line', function()
        local lines = plan('f({', " 'a' ", '),', '', '    ')
        assert.are.same({ 'f({', "    'a',", '}),' }, lines)
    end)

    it('keeps a nested inline table whole as one field', function()
        local lines = plan('local t = {', " required = { 'tool', 'target' } ", '', '', '    ')
        assert.are.same({ 'local t = {', "    required = { 'tool', 'target' },", '}' }, lines)
    end)

    it('indents fields from the constructor line base indent', function()
        local lines = plan('    x = {', " 'a' ", '', '    ', '    ')
        assert.are.same({ '    x = {', "        'a',", '    }' }, lines)
    end)

    it('collapses the canonical expanded shape to one line', function()
        local lines = plan('local t = {', "\n    'tool',\n    'target',\n", '', '', '    ')
        assert.are.same({ "local t = { 'tool', 'target' }" }, lines)
    end)

    it('normalizes a half-expanded shape to fully expanded', function()
        local lines = plan('local t = {', " 'a',\n    'b' ", '', '', '    ')
        assert.are.same({ 'local t = {', "    'a',", "    'b',", '}' }, lines)
    end)

    it('refuses a constructor containing a line comment', function()
        local lines, err = plan('local t = {', " 'a', -- note\n 'b' ", '', '', '    ')
        assert.is_nil(lines)
        assert.matches('comment', err)
    end)

    it('does not refuse a block comment that fits on one line', function()
        local lines = plan('local t = {', " --[[ note ]] 'a' ", '', '', '    ')
        assert.are.same({ 'local t = {', "    --[[ note ]] 'a',", '}' }, lines)
    end)

    it('refuses when a field spans multiple lines', function()
        local lines, err = plan('local t = {', " x = {\n 1,\n },\n 'b',\n", '', '', '    ')
        assert.is_nil(lines)
        assert.matches('spans multiple lines', err)
    end)

    it('refuses an empty constructor', function()
        local lines, err = plan('local t = {', ' ', '', '', '    ')
        assert.is_nil(lines)
        assert.matches('empty', err)
    end)

    it('refuses a collapse that would exceed the column width', function()
        local wide = "'" .. ('x'):rep(100) .. "'"
        local inner = '\n    ' .. wide .. ',\n    ' .. wide .. ',\n'
        local lines, err = plan('local t = {', inner, '', '', '    ')
        assert.is_nil(lines)
        assert.matches('120', err)
    end)
end)
