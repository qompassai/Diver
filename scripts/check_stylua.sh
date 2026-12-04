#!/usr/bin/env bash
# scripts/check_stylua.sh -- Diver StyLua formatting check.
#
# The formatting standard of record is the `settings.stylua` table in
# lsp/stylua_ls.lua; the root .stylua.toml mirrors it for CLI use. This
# script runs `stylua --check` with NO overriding flags, so the toml
# governs the CLI exactly as the LSP settings govern the editor.
# --respect-ignores matches the LSP cmdline (it honours .styluaignore
# and .gitignore exemptions). This script is a standing-battery gate,
# alongside the luacheck sweep, scripts/check_registries.lua and the
# coverage validation test.
#
# Usage:
#   bash scripts/check_stylua.sh                whole tree (lua/ lsp/ tests/ after/)
#   bash scripts/check_stylua.sh <path>...      only the given files/dirs
#   bash scripts/check_stylua.sh --changed [ref]
#                                               only .lua files changed vs ref (default HEAD)
#
# Exit: 0 when every checked file is formatted; otherwise StyLua's own
# exit code. Requires stylua on PATH.
#
# Baseline (2026-12-04, standardisation Phase B): the tree is migrated
# to the S-2 standard (Tabs, width 4) and the whole-tree run is green.
# Sole named exemption: lua/config/data/csv.lua, listed in
# .styluaignore -- StyLua cannot parse its Lua 5.2 goto labels under
# syntax All (Luau type-cast conflict); its indentation was converted
# mechanically and is verified by the luacheck/coverage battery.
# Mirror drift between .stylua.toml and lsp/stylua_ls.lua is checked by
# scripts/check_stylua_mirror.py, which this script runs first when
# python3 is available.

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo"

if command -v python3 >/dev/null 2>&1; then
    python3 "$repo/scripts/check_stylua_mirror.py"
fi

if ! command -v stylua >/dev/null 2>&1; then
    echo "check_stylua: stylua not on PATH" >&2
    exit 127
fi

if [ "${1:-}" = "--changed" ]; then
    ref="${2:-HEAD}"
    mapfile -t files < <(git diff --name-only --diff-filter=ACMRT "$ref" -- '*.lua')
    if [ "${#files[@]}" -eq 0 ]; then
        echo "check_stylua: no changed .lua files vs $ref"
        exit 0
    fi
    printf 'check_stylua: %s changed .lua file(s) vs %s\n' "${#files[@]}" "$ref"
    exec stylua --check --respect-ignores "${files[@]}"
fi

if [ "$#" -gt 0 ]; then
    exec stylua --check --respect-ignores "$@"
fi

exec stylua --check --respect-ignores lua lsp tests after
