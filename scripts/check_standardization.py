#!/usr/bin/env python3
# scripts/check_standardization.py -- Diver standardisation Phase C checks.
#
# Mechanical checks for the ruled standards that StyLua does not cover:
#   S-6   every lua/ file opens (after an optional shebang) with the
#         canonical two-line header -- /qompassai/Diver/<actual path>
#         and -- Qompass AI Diver <Title>, carries a ---@module
#         annotation in its preamble, and no 'All rights reserved'
#         comment line in its preamble;
#   S-8   lua/ file names are snake_case (hyphenated tool-named leaves
#         in the registry areas and TEMPLATE.lua are the sanctioned
#         shapes of record) and every lsp/ config is *_ls.lua;
#   S-10  literal augroup names in lua/ are PascalCase;
#   S-11  head require blocks in lua/ are alphabetical by local alias
#         (StyLua sort_requires semantics). Load-order-semantic files
#         are excepted by name below and carry the header note;
#   S-12  the named registry tables are alphabetical by key: the
#         linters/formatters module_sources tables, the config/lsp.lua
#         enable list, and the plugin spec lists (by src, S-14);
#   S-14  every declared vim.pack.Spec in lua/plugin/init.lua sets
#         src, name, version, data explicitly;
#   S-15  TODO-class markers in lua/ comment position take the ruled
#         form -- TODO(owner-or-date): text (a marker is dashes directly
#         before the keyword, so string literals, table keys and prose
#         mentions are not markers), and no spaced EmmyLua annotation
#         (--- @...) remains in lua/ or scripts/.
#
# Usage: python3 scripts/check_standardization.py
# Exit 0 when every check passes, 1 naming each violation.

import os
import re
import sys

S11_EXCEPTIONS = {
    'init.lua',
    'lua/config/init.lua',
    'lua/types/init.lua',
}
AUGROUP_RE = re.compile(r"nvim_create_augroup\(\s*'([^']+)'|create_augroup\(\s*'([^']+)'")
PASCAL_RE = re.compile(r'^([A-Z][a-z0-9]*)+$')
problems = []


def lua_files(base):
    out = []
    for root, dirs, fs in os.walk(base):
        for f in fs:
            if f.endswith('.lua'):
                out.append(os.path.join(root, f))
    return sorted(out)


# ---- S-6 + S-8 -------------------------------------------------------------
for path in lua_files('lua'):
    base = os.path.basename(path)
    if base != 'TEMPLATE.lua' and not re.fullmatch(r'[a-z0-9_]+(-[a-z0-9_]+)*\.lua', base):
        problems.append(f'S-8 {path}: file name is not snake_case')
    lines = open(path, encoding='utf-8', errors='replace').read().splitlines()
    i = 1 if lines and lines[0].startswith('#!') else 0
    if len(lines) <= i + 1 or lines[i] != f'-- /qompassai/Diver/{path}':
        problems.append(f'S-6 {path}: line {i + 1} is not the canonical path header')
    elif not re.match(r'^-- Qompass AI Diver \S', lines[i + 1]):
        problems.append(f'S-6 {path}: line {i + 2} is not the canonical title header')
    preamble = lines[:80]
    if not any(l.startswith('---@module') for l in preamble):
        problems.append(f'S-6 {path}: no ---@module annotation in preamble')
    for l in lines[:30]:
        if 'All rights reserved' in l and l.lstrip().startswith('--'):
            problems.append(f'S-6 {path}: All rights reserved comment remains')
            break

for name in sorted(os.listdir('lsp')):
    if name.endswith('.lua') and not name.endswith('_ls.lua'):
        problems.append(f'S-8 lsp/{name}: LSP config is not *_ls.lua')

# ---- S-10 ------------------------------------------------------------------
for path in lua_files('lua'):
    for n, line in enumerate(open(path, encoding='utf-8', errors='replace'), 1):
        m = AUGROUP_RE.search(line)
        if m and '..' in line[m.end():m.end() + 4]:
            m = None  # a concatenated prefix (e.g. 'NativeMappings_' .. owner) is not a literal name
        if m:
            name = m.group(1) or m.group(2)
            if not PASCAL_RE.match(name):
                problems.append(f'S-10 {path}:{n}: augroup {name!r} is not PascalCase')

# ---- S-11 ------------------------------------------------------------------
REQ_RE = re.compile(r"^local\s+([A-Za-z_][\w]*)\s*=\s*require\('([^']+)'\)")
for path in lua_files('lua'):
    if path in S11_EXCEPTIONS:
        continue
    group = []
    def flush(group, path=path):
        names = [g for g, _ in group]
        if len(names) >= 2 and names != sorted(names):
            problems.append(f'S-11 {path}: head require block not alphabetical by alias: {names}')
    for line in open(path, encoding='utf-8', errors='replace').read().splitlines()[:50]:
        m = REQ_RE.match(line)
        if m:
            group.append((m.group(1), m.group(2)))
        elif line.strip() == '' or line.strip().startswith('--'):
            pass
        else:
            flush(group)
            group = []
    flush(group)


# ---- S-12 ------------------------------------------------------------------
def table_keys(path, marker, key_indent='\t'):
    lines = open(path, encoding='utf-8').read().splitlines()
    start = next(i for i, l in enumerate(lines) if marker in l)
    keys, depth = [], 0
    for i in range(start, len(lines)):
        l = lines[i]
        depth += l.count('{') - l.count('}')
        if i > start:
            m = re.match(rf"^{key_indent}\[?'?\"?([A-Za-z0-9_.\-]+)'?\"?\]?\s*=", l) or \
                re.match(rf"^{key_indent}([A-Za-z0-9_.\-]+)\s*=", l)
            if m:
                keys.append(m.group(1))
        if i > start and depth <= 0:
            break
    return keys


for p in ('lua/linters/init.lua', 'lua/formatters/init.lua'):
    ks = table_keys(p, 'M.module_sources')
    if ks != sorted(ks):
        problems.append(f'S-12 {p}: module_sources keys are not alphabetical ({len(ks)} keys)')

srv_lines = open('lua/config/lsp.lua', encoding='utf-8').read().splitlines()
start = next(i for i, l in enumerate(srv_lines) if 'local servers' in l)
srv = []
for l in srv_lines[start + 1:]:
    m = re.match(r"^\t'([^']+)',", l)
    if m:
        srv.append(m.group(1))
    elif srv and l.strip() == '}':
        break
if srv != sorted(srv):
    problems.append(f'S-12 lua/config/lsp.lua: enable list is not alphabetical ({len(srv)} entries)')

# ---- S-14 ------------------------------------------------------------------
plug = open('lua/plugin/init.lua', encoding='utf-8').read()
for m in re.finditer(r'\{\s*\n\t\tsrc = gh\([^\n]+\n(.*?)\n\t\},', plug, re.S):
    body = m.group(1)
    for field in ('name', 'version', 'data'):
        if not re.search(rf'^\t\t{field} =', body, re.M):
            problems.append(f'S-14 lua/plugin/init.lua: a spec is missing explicit {field}')
srcs = re.findall(r"src = gh\('([^']+)'\)", plug)
eager = srcs[:5]
if [s.lower() for s in eager] != sorted(s.lower() for s in eager):
    problems.append(f'S-14 lua/plugin/init.lua: eager specs are not sorted by src: {eager}')

# ---- S-15 ------------------------------------------------------------------
TODO_MARK_RE = re.compile(r'-{2,}\s*:?\s*(TODO|FIXME|XXX)\b')
TODO_OK_RE = re.compile(r'-- (TODO|FIXME|XXX)\([^)]+\):')
SPACED_EMMY_RE = re.compile(r'---\s+@')
for path in lua_files('lua'):
    for n, line in enumerate(open(path, encoding='utf-8', errors='replace'), 1):
        if TODO_MARK_RE.search(line) and not TODO_OK_RE.search(line):
            problems.append(f'S-15 {path}:{n}: TODO-class marker is not in the ruled -- TODO(owner-or-date): form')
        if SPACED_EMMY_RE.search(line):
            problems.append(f'S-15 {path}:{n}: spaced EmmyLua annotation (--- @...)')
for path in lua_files('scripts'):
    for n, line in enumerate(open(path, encoding='utf-8', errors='replace'), 1):
        if SPACED_EMMY_RE.search(line):
            problems.append(f'S-15 {path}:{n}: spaced EmmyLua annotation (--- @...)')

if problems:
    for p in problems:
        print(p)
    print(f'standardization check: {len(problems)} violation(s)')
    sys.exit(1)
print('standardization check: PASS (S-6, S-8, S-10, S-11, S-12, S-14, S-15)')
