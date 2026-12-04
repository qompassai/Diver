#!/usr/bin/env python3

# /qompassai/Diver/scripts/nerd.py
# Qompass AI Diver Nerd Icon Generator Script
# Copyright (C) 2026 Qompass AI, All rights reserved
# ----------------------------------------
import requests

def lua_quote(value):
    # Escape a value for a Lua single-quoted string literal.
    return value.replace('\\', '\\\\').replace("'", "\\'")

target = open('./lua/config/ui/nerd.lua', 'w')
lua_str = '-- Generated with `python scripts/generator.py`\nreturn {\n'
target.write(lua_str)

nerd_font_src = 'ryanoasis/nerd-fonts/master'
url = 'https://raw.githubusercontent.com/' + nerd_font_src + '/glyphnames.json'
response = requests.get(url)
data = response.json()

indent = '\t'
for i in data:
    if i != 'METADATA':
        code = str(data[i]['code'])
        char = str(data[i]['char'])
        target.write(f"{indent}{{ name = '{lua_quote(i)}', code = '{lua_quote(code)}', char = '{lua_quote(char)}' }},\n")

target.write("}\n")
target.close()
