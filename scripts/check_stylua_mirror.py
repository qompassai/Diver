#!/usr/bin/env python3
# /qompassai/Diver/scripts/check_stylua_mirror.py
# Qompass AI Diver -- StyLua mirror-drift check (standardisation S-1/S-2).
#
# The formatting standard of record is the `settings.stylua` table in
# lsp/stylua_ls.lua; the root .stylua.toml mirrors it exactly for CLI use.
# This check parses BOTH sides mechanically (tomllib for the toml, a
# literal-table parser for the Lua settings table) and fails when any
# field diverges, appears on only one side, or is missing. It is a
# standing-battery gate alongside scripts/check_stylua.sh.
#
# Usage: python3 scripts/check_stylua_mirror.py
# Exit: 0 when the mirror is exact; 1 on drift; 2 on parse failure.

import pathlib
import sys
import tomllib

ROOT = pathlib.Path(__file__).resolve().parent.parent
TOML_PATH = ROOT / '.stylua.toml'
LSP_PATH = ROOT / 'lsp' / 'stylua_ls.lua'


class LuaParseError(Exception):
    pass


def tokenize(text):
    tokens = []
    i = 0
    while i < len(text):
        c = text[i]
        if c in ' \t\r\n':
            i += 1
        elif text.startswith('--', i):
            nl = text.find('\n', i)
            i = len(text) if nl == -1 else nl + 1
        elif c in '{}=,':
            tokens.append(c)
            i += 1
        elif c in '\'"':
            j = i + 1
            buf = []
            while j < len(text) and text[j] != c:
                if text[j] == '\\' and j + 1 < len(text):
                    buf.append(text[j + 1])
                    j += 2
                else:
                    buf.append(text[j])
                    j += 1
            if j >= len(text):
                raise LuaParseError('unterminated string')
            tokens.append(('str', ''.join(buf)))
            i = j + 1
        elif c.isdigit() or (c == '-' and i + 1 < len(text) and text[i + 1].isdigit()):
            j = i + 1
            while j < len(text) and (text[j].isdigit() or text[j] == '.'):
                j += 1
            tokens.append(('num', text[i:j]))
            i = j
        elif c.isalpha() or c == '_':
            j = i + 1
            while j < len(text) and (text[j].isalnum() or text[j] == '_'):
                j += 1
            tokens.append(('ident', text[i:j]))
            i = j
        else:
            i += 1
    return tokens


def parse_table(tokens, pos):
    # tokens[pos] must be '{'; returns (dict, next_pos)
    assert tokens[pos] == '{'
    pos += 1
    out = {}
    while pos < len(tokens) and tokens[pos] != '}':
        key = tokens[pos]
        if not (isinstance(key, tuple) and key[0] == 'ident'):
            raise LuaParseError(f'expected table key, got {key!r}')
        name = key[1]
        pos += 1
        if pos >= len(tokens) or tokens[pos] != '=':
            raise LuaParseError(f'expected = after key {name}')
        pos += 1
        value, pos = parse_value(tokens, pos)
        out[name] = value
        if pos < len(tokens) and tokens[pos] == ',':
            pos += 1
    if pos >= len(tokens):
        raise LuaParseError('unterminated table')
    return out, pos + 1


def parse_value(tokens, pos):
    tok = tokens[pos]
    if tok == '{':
        return parse_table(tokens, pos)
    if isinstance(tok, tuple):
        kind, val = tok
        if kind == 'str':
            return val, pos + 1
        if kind == 'num':
            return (float(val) if '.' in val else int(val)), pos + 1
        if kind == 'ident':
            if val == 'true':
                return True, pos + 1
            if val == 'false':
                return False, pos + 1
            if val == 'nil':
                return None, pos + 1
    raise LuaParseError(f'unexpected value token {tok!r}')


def lsp_settings():
    text = LSP_PATH.read_text()
    anchor = text.find('settings = {')
    if anchor == -1:
        raise LuaParseError('settings table not found in lsp/stylua_ls.lua')
    tokens = tokenize(text[anchor:])
    # tokens: settings = { stylua = { ... }, ... }
    pos = 0
    assert tokens[pos] == ('ident', 'settings')
    pos += 1
    assert tokens[pos] == '='
    settings, _ = parse_table(tokens, pos + 1)
    if 'stylua' not in settings:
        raise LuaParseError('settings.stylua not found')
    return settings['stylua']


def main():
    try:
        with open(TOML_PATH, 'rb') as f:
            toml_side = tomllib.load(f)
        lua_side = lsp_settings()
    except (OSError, tomllib.TOMLDecodeError, LuaParseError) as e:
        print(f'check_stylua_mirror: parse failure: {e}', file=sys.stderr)
        return 2
    drift = []
    for key in sorted(set(toml_side) | set(lua_side)):
        if key not in toml_side:
            drift.append(f'{key}: only in lsp/stylua_ls.lua ({lua_side[key]!r})')
        elif key not in lua_side:
            drift.append(f'{key}: only in .stylua.toml ({toml_side[key]!r})')
        elif toml_side[key] != lua_side[key]:
            drift.append(f'{key}: toml={toml_side[key]!r} != lsp={lua_side[key]!r}')
    if drift:
        print('check_stylua_mirror: DRIFT between .stylua.toml and lsp/stylua_ls.lua:')
        for line in drift:
            print('  ' + line)
        return 1
    print(f'check_stylua_mirror: mirror exact ({len(lua_side)} fields, 0 drift)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
