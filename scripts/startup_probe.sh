#!/usr/bin/env bash
# scripts/startup_probe.sh — Diver startup probe.
#
# Measures headless startup from a scratch XDG home (the recipe the
# 2026-12-03 consolidation audit used in its section 1.4): the config
# under test is this repo, copied in as the scratch home's nvim
# config, so first-run plugin installs and all state land in
# scratch — the real data dir and the checkout are never touched.
#
# Usage:
#   bash scripts/startup_probe.sh [runs]
#
# Environment:
#   DIVER_PROBE_KEEP=1   keep the scratch dir (path printed either way)
#   DIVER_PROBE_TIMEOUT  per-run timeout in seconds (default 300)
#
# Output: one line per run with the total ms to NVIM STARTED, then
# the five slowest events of the final run.

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
runs="${1:-3}"
timeout_s="${DIVER_PROBE_TIMEOUT:-300}"
scratch="$(mktemp -d /tmp/diver-probe.XXXXXX)"

cleanup() {
    if [ "${DIVER_PROBE_KEEP:-0}" != "1" ]; then
        rm -rf "$scratch"
    fi
}
trap cleanup EXIT

mkdir -p "$scratch/config" "$scratch/data" "$scratch/state" "$scratch/cache"
# Copy, never symlink: a live config writes back into its own dir
# (lazy.nvim rewrites lazy-lock.json), and the checkout must stay
# untouched. The copy's .git is dropped for the same reason.
cp -a "$repo" "$scratch/config/nvim"
rm -rf "$scratch/config/nvim/.git"

echo "probe: repo=$repo runs=$runs scratch=$scratch"

last_log=""
for i in $(seq 1 "$runs"); do
    log="$scratch/run$i.log"
    if ! XDG_CONFIG_HOME="$scratch/config" \
        XDG_DATA_HOME="$scratch/data" \
        XDG_STATE_HOME="$scratch/state" \
        XDG_CACHE_HOME="$scratch/cache" \
        timeout "$timeout_s" nvim --headless --startuptime "$log" -c qa </dev/null >/dev/null 2>&1; then
        echo "probe: run $i FAILED; scratch kept, log: $log" >&2
        DIVER_PROBE_KEEP=1
        exit 1
    fi
    total="$(grep 'NVIM STARTED' "$log" | tail -n 1 | awk '{print $1}')"
    echo "run $i: ${total} ms to NVIM STARTED"
    last_log="$log"
done

echo "slowest events, final run:"
slowest="$(grep -E '^[0-9 ]+[0-9.]+' "$last_log" | grep -v 'NVIM STARTED' | sort -k 2 -r -n)"
printf '%s\n' "$slowest" | awk 'NR <= 5'
