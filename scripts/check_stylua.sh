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
# Baseline (2026-12-04, standardisation Phase A): the whole-tree run
# reports the pre-existing Phase B migration surface -- 36 files with
# diffs plus lua/config/data/csv.lua, which StyLua cannot parse under
# syntax All. Until the Phase B per-area migration lands, the battery
# consumes this gate per change via --changed.

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo"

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
