#!/bin/bash
# usage: gate.sh file...  (run from nvim root)
SA="--syntax All --column-width 120 --indent-type Spaces --indent-width 4 --line-endings Unix --quote-style AutoPreferSingle --call-parentheses Always --collapse-simple-statement Never"
for f in "$@"; do
    case "$f" in tests/busted/*) std=luajit+busted ;; *) std=luajit ;; esac
    lc=$(~/.local/bin/luacheck "$f" --no-config --std "$std" --globals vim 2>&1 | tail -1)
    if stylua --check $SA "$f" >/dev/null 2>&1; then st=ok; else st=DIFF; fi
    if lp=$(luac -p "$f" 2>&1); then lp=ok; fi
    echo "$f | $lc | stylua:$st | luac:$lp"
done
