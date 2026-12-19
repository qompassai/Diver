#!/usr/bin/env python3

# nerd2.py
# Qompass AI - [ ]
# Copyright (C) 2026 Qompass AI, All rights reserved
# ----------------------------------------
import requests
import os
from pathlib import Path

def lua_quote(value):
    # Escape a value for a Lua single-quoted string literal.
    return value.replace("\\", "\\\\").replace("'", "\\'")

script_dir = Path(__file__).parent
config_root = script_dir.parent.parent  # Go up two levels from scripts/python/ to the repo root
target_path = config_root / "lua" / "config" / "ui" / "nerd.lua"

with open(target_path, "w") as target:
    lua_str = "-- Generated with `python scripts/generator.py`\nreturn {\n"
    target.write(lua_str)

    nerd_font_src = "ryanoasis/nerd-fonts/master"
    url = "https://raw.githubusercontent.com/" + nerd_font_src + "/glyphnames.json"
    response = requests.get(url)
    data = response.json()

    indent = "\t"
    for i in data:
        if i != "METADATA":
            code = str(data[i]["code"])
            char = str(data[i]["char"])
            target.write(f"{indent}{{ name = '{lua_quote(i)}', code = '{lua_quote(code)}', char = '{lua_quote(char)}' }},\n")

    target.write("}\n")