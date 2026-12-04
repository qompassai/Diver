#!/usr/bin/env python3
# scripts/check_lsp_field_order.py -- Diver standardisation S-13 check.
#
# Every lsp/*_ls.lua returns one vim.lsp.Config table whose top-level
# fields follow the fixed semantic order of record:
#   cmd -> filetypes -> root_markers -> root_dir -> init_options ->
#   settings -> on_attach -> on_init -> handlers -> capabilities
# (lifecycle order: how the server starts, what it serves, where its
# root is, how it is tuned, how it wires back). Fields not in the list
# keep their relative order after the listed ones. Every config also
# carries ---@type vim.lsp.Config.
#
# Usage:
#   python3 scripts/check_lsp_field_order.py [--fix] [dir]
# Exit 0 when every config conforms, 1 naming each violation.
# --fix rewrites non-conforming files in place: whole field segments
# (with their leading comment lines) are moved, never edited -- the
# Phase C record carries the token-multiset proof per file.
#
# Method: the tree is StyLua-formatted, so a top-level field is a line
# starting with exactly one tab + `key =` at brace depth 1 inside the
# returned table. Depth is computed with a Lua-aware scan (strings,
# long strings and comments skipped).

import os
import re
import sys

CANON = [
    'cmd', 'filetypes', 'root_markers', 'root_dir', 'init_options',
    'settings', 'on_attach', 'on_init', 'handlers', 'capabilities',
]
RANK = {k: i for i, k in enumerate(CANON)}
FIELD_RE = re.compile(r'^\t([A-Za-z_][A-Za-z0-9_]*)\s*=')


def line_depths(text):
    """Brace/paren/bracket depth at the start of each line (Lua-aware).
    depths[k] is the depth at the first character of line k."""
    depths = [0]
    depth = 0
    i, n = 0, len(text)
    while i < n:
        ch = text[i]
        if ch == '\n':
            depths.append(depth)
            i += 1
            continue
        if text.startswith('--', i):
            m = re.match(r'--\[(=*)\[', text[i:])
            if m:
                close = ']' + m.group(1) + ']'
                k = text.find(close, i + 4 + len(m.group(1)))
                end = n if k < 0 else k + len(close)
                for c in text[i:end]:
                    if c == '\n':
                        depths.append(depth)
                i = end
            else:
                k = text.find('\n', i)
                i = n if k < 0 else k
            continue
        if ch in '\'"':
            j = i + 1
            while j < n and text[j] != ch and text[j] != '\n':
                j += 2 if text[j] == '\\' else 1
            i = j + 1 if j < n and text[j] == ch else j
            continue
        if ch == '[':
            m = re.match(r'\[(=*)\[', text[i:])
            if m:
                close = ']' + m.group(1) + ']'
                k = text.find(close, i + 2 + len(m.group(1)))
                end = n if k < 0 else k + len(close)
                for c in text[i:end]:
                    if c == '\n':
                        depths.append(depth)
                i = end
                continue
        if ch in '{[(':
            depth += 1
        elif ch in '}])':
            depth -= 1
        i += 1
    return depths


def process(path, fix):
    text = open(path, encoding='utf-8').read()
    problems = []
    if '---@type vim.lsp.Config' not in text:
        problems.append('missing ---@type vim.lsp.Config')
    lines = text.splitlines(keepends=True)
    depths = line_depths(text)
    # locate the returned table: a `return` line whose table opens so
    # that following lines sit at depth (depth of '{' line) + 1
    ret_idx = None
    for idx, line in enumerate(lines):
        if re.match(r'^return\b', line) and '{' in line:
            ret_idx = idx
            break
        if re.match(r'^return\b', line) and idx + 1 < len(lines) and lines[idx + 1].lstrip().startswith('{'):
            ret_idx = idx
            break
    if ret_idx is None:
        return ['no top-level return { ... } table found'], text, False
    # the table body starts on the line carrying '{' at depth d0; body
    # lines are at depth d0+1; the table ends at the first later line
    # whose start depth is d0 and that begins with '}'
    brace_line = ret_idx if '{' in lines[ret_idx] else ret_idx + 1
    d0 = depths[brace_line]
    body_depth = d0 + 1
    end_idx = None
    for idx in range(brace_line + 1, len(lines)):
        if depths[idx] == body_depth and lines[idx].lstrip().startswith('}'):
            end_idx = idx
            break
    if end_idx is None:
        return ['table close not found'], text, False
    field_lines = []
    for idx in range(brace_line + 1, end_idx):
        if depths[idx] == body_depth:
            m = FIELD_RE.match(lines[idx])
            if m:
                field_lines.append((idx, m.group(1)))
    if not field_lines:
        return ['no top-level fields found'], text, False
    keys = [k for _, k in field_lines]
    ranks = [RANK.get(k, len(CANON) + i) for i, k in enumerate(keys)]
    if ranks != sorted(ranks):
        problems.append('field order: ' + ' -> '.join(keys))
    if not problems:
        return [], text, False
    if not fix:
        return problems, text, False
    # segment boundaries: each field owns the comment/blank lines that
    # precede it (back to the previous field's first line)
    starts = []
    prev_bound = brace_line + 1
    for idx, _ in field_lines:
        s = idx
        while s - 1 >= prev_bound and (lines[s - 1].strip().startswith('--') or lines[s - 1].strip() == ''):
            s -= 1
        starts.append(s)
        prev_bound = idx + 1
    segments = []
    for n_i, s in enumerate(starts):
        e = starts[n_i + 1] if n_i + 1 < len(starts) else end_idx
        segments.append(''.join(lines[s:e]))
    order = sorted(range(len(segments)), key=lambda i: ranks[i])
    new_lines = lines[:starts[0]] + [segments[i] for i in order] + lines[end_idx:]
    new_text = ''.join(new_lines)
    if '---@type vim.lsp.Config' not in new_text:
        for idx, line in enumerate(new_lines):
            if re.match(r'^return\b', line):
                new_lines.insert(idx, '---@type vim.lsp.Config\n')
                break
        new_text = ''.join(new_lines)
    return problems, new_text, new_text != text


def main():
    fix = '--fix' in sys.argv
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    root = args[0] if args else 'lsp'
    bad = 0
    changed = 0
    for name in sorted(os.listdir(root)):
        if not name.endswith('.lua'):
            continue
        path = os.path.join(root, name)
        problems, new_text, did = process(path, fix)
        if problems:
            bad += 1
            print(f'{path}: ' + '; '.join(problems))
            if fix and did:
                open(path, 'w', encoding='utf-8').write(new_text)
                changed += 1
    print(f'lsp field order: {bad} non-conforming file(s)' + (f', {changed} fixed' if fix else ''))
    return 1 if bad and not fix else 0


if __name__ == '__main__':
    sys.exit(main())
