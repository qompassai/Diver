#!/usr/bin/env python3
# /qompassai/Diver/scripts/gen_rocks.py
# Qompass AI Diver -- generate the luarocks/ distribution from one source.
# Copyright (C) 2026 Qompass AI, All rights reserved
# --------------------------------------------------
#
# The ten diver-* rocks under luarocks/ are generated, never edited by
# hand. Sources of truth:
#
#   lua/                          module payloads (the config itself)
#   tests/                        test payloads
#   scripts/rocks/<rock>/        the rock's rockspec, README, extras
#   scripts/rocks_manifest.json   which tests ship in which rock
#
# A rock's module set is its rockspec's build.modules table; every
# listed source must exist under lua/ or generation fails. Run before
# publishing (the generated tree is untracked):
#
#   python3 scripts/gen_rocks.py [--force]
#
# Guard: an existing generated file whose bytes differ from its source
# and whose mtime is newer than the source's is treated as rock-side
# work that generation would clobber; generation aborts and lists those
# files unless --force is given.

import json
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, 'scripts', 'rocks')
MANIFEST = os.path.join(ROOT, 'scripts', 'rocks_manifest.json')
OUT_DIR = os.path.join(ROOT, 'luarocks')

DUMPER = """\
local env = {}
assert(loadfile(arg[1], 't', env))()
local modules = (env.build and env.build.modules) or {}
local names = {}
for name in pairs(modules) do names[#names + 1] = name end
table.sort(names)
for _, name in ipairs(names) do print(name .. '\\t' .. modules[name]) end
"""


def rock_names():
    names = []
    for entry in sorted(os.listdir(SRC_DIR)):
        path = os.path.join(SRC_DIR, entry)
        if os.path.isdir(path) and any(
            f.endswith('.rockspec') for f in os.listdir(path)
        ):
            names.append(entry)
    return names


def read_modules(rock):
    src = os.path.join(SRC_DIR, rock)
    spec = next(f for f in sorted(os.listdir(src)) if f.endswith('.rockspec'))
    with tempfile.NamedTemporaryFile(
        'w', suffix='.lua', delete=False
    ) as tmp:
        tmp.write(DUMPER)
        dumper = tmp.name
    try:
        out = subprocess.run(
            ['luajit', dumper, os.path.join(src, spec)],
            capture_output=True, text=True, check=True,
        ).stdout
    finally:
        os.unlink(dumper)
    modules = {}
    for line in out.splitlines():
        name, rel = line.split('\t')
        modules[name] = rel
    return spec, modules


def copy_bytes(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)
    shutil.copymode(src, dst)


def guard_newer(rock, payload_sources):
    """payload_sources: {generated_rel_path: source_abs_path}."""
    newer = []
    rock_dir = os.path.join(OUT_DIR, rock)
    for rel, src in sorted(payload_sources.items()):
        gen = os.path.join(rock_dir, rel)
        if not os.path.isfile(gen):
            continue
        with open(gen, 'rb') as f:
            gen_bytes = f.read()
        with open(src, 'rb') as f:
            src_bytes = f.read()
        if gen_bytes != src_bytes and os.path.getmtime(gen) > os.path.getmtime(src):
            newer.append(rel)
    return newer


def main():
    force = '--force' in sys.argv[1:]
    with open(MANIFEST) as f:
        manifest = json.load(f)

    plan = {}
    for rock in rock_names():
        spec, modules = read_modules(rock)
        payload = {}
        for _name, rel in sorted(modules.items()):
            src = os.path.join(ROOT, rel)
            if not os.path.isfile(src):
                print(f'error: {rock}: rockspec source missing: {rel}')
                return 1
            payload[rel] = src
        for kind in ('tests', 'data'):
            for entry in manifest.get(rock, {}).get(kind, []):
                src = os.path.join(ROOT, entry['src'])
                if not os.path.isfile(src):
                    print(f"error: {rock}: manifest source missing: {entry['src']}")
                    return 1
                payload[entry['dst']] = src
        plan[rock] = (spec, payload)

    blocked = []
    for rock, (_spec, payload) in plan.items():
        for rel in guard_newer(rock, payload):
            blocked.append(f'{rock}/{rel}')
    if blocked and not force:
        print('refusing to clobber rock-side files newer than their sources:')
        for rel in blocked:
            print(f'  {rel}')
        print('review them, fold changes into lua/ or tests/, or pass --force')
        return 2

    for rock in sorted(plan):
        spec, payload = plan[rock]
        rock_dir = os.path.join(OUT_DIR, rock)
        if os.path.isdir(rock_dir):
            shutil.rmtree(rock_dir)
        os.makedirs(rock_dir)
        src_dir = os.path.join(SRC_DIR, rock)
        extras = 0
        for entry in sorted(os.listdir(src_dir)):
            src = os.path.join(src_dir, entry)
            if os.path.isfile(src):
                copy_bytes(src, os.path.join(rock_dir, entry))
                extras += 1
        for rel, src in sorted(payload.items()):
            copy_bytes(src, os.path.join(rock_dir, rel))
        print(f'{rock}: {len(payload)} payload files, {extras} rock files')
    return 0


if __name__ == '__main__':
    sys.exit(main())
