#!/usr/bin/env bash
# run-specs.sh — sharded, self-terminating busted runner for Diver.
#
# Why this exists (Owner ruling 2026-12-13, after three Pax spec runs
# burned their full timeouts without executing a single test): the
# naive invocation `nvim --headless -c "lua require('busted.runner')"`
# fails instantly (busted is a lua5.1 CLI here, not an nvim module),
# and a headless nvim whose -c errors does not exit — it idles until
# killed, so the failure looked like slowness and ate the whole cap.
#
# Properties (the long-context mitigations, applied to test runs):
#   1. Self-terminating: the busted CLI exits with its own result
#      code; a shard can never idle past its work.
#   2. Sharded: one busted invocation per spec file, so one bad file
#      costs only its own budget and every other shard's result is
#      already banked.
#   3. Streamed: each shard's output lands in its own log file under
#      the state dir as it runs; a killed shard still leaves a
#      readable partial record.
#   4. Lean context: specs run under lua5.1 + the tests.busted.helpers
#      vim stub (the repo's own harness) — no editor startup, no MCP
#      servers, no bridge, none of the async machinery.
#   5. Silence timeout: a shard is killed when its log stops growing
#      for SILENCE_MAX seconds (default 120), with SHARD_MAX
#      (default 600) as an absolute backstop. Slow-but-working runs
#      keep their budget; hung runs die fast.
#
# Usage:
#   scripts/run-specs.sh                      # every unit spec, sharded
#   scripts/run-specs.sh <spec-file> [...]    # only these shards
# Results: $DIVER_SPEC_STATE (default ~/.local/state/diver-spec-harness)
#   /<run-id>/summary.txt plus one log per shard.
# Exit code: 0 iff every shard passed.

set -u

CONFIG_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$CONFIG_ROOT" || exit 2

BUSTED="${BUSTED:-$HOME/.luarocks/bin/busted}"
SILENCE_MAX="${SILENCE_MAX:-120}"
SHARD_MAX="${SHARD_MAX:-600}"
STATE_DIR="${DIVER_SPEC_STATE:-$HOME/.local/state/diver-spec-harness}"
RUN_ID="$(date +%Y%m%d-%H%M%S)"
OUT_DIR="$STATE_DIR/$RUN_ID"
mkdir -p "$OUT_DIR" || exit 2
SUMMARY="$OUT_DIR/summary.txt"
: > "$SUMMARY"

if [ "$#" -gt 0 ]; then
	SHARDS=("$@")
else
	SHARDS=()
	while IFS= read -r f; do
		SHARDS+=("$f")
	done < <(find tests/busted/unit -name '*_spec.lua' -type f | sort)
fi

echo "run-specs: ${#SHARDS[@]} shard(s), silence ${SILENCE_MAX}s, cap ${SHARD_MAX}s, out $OUT_DIR"

overall=0
for spec in "${SHARDS[@]}"; do
	name="$(printf '%s' "$spec" | tr '/.' '__')"
	log="$OUT_DIR/$name.log"
	"$BUSTED" --run=unit "$spec" > "$log" 2>&1 &
	pid=$!
	started=$SECONDS
	last_change=$SECONDS
	last_size=-1
	verdict=""
	while kill -0 "$pid" 2>/dev/null; do
		sleep 5
		size="$(stat -c %s "$log" 2>/dev/null || echo 0)"
		if [ "$size" != "$last_size" ]; then
			last_size=$size
			last_change=$SECONDS
		fi
		if [ $((SECONDS - last_change)) -ge "$SILENCE_MAX" ]; then
			kill -TERM "$pid" 2>/dev/null
			wait "$pid" 2>/dev/null
			verdict="STALLED $spec (silent ${SILENCE_MAX}s)"
			break
		fi
		if [ $((SECONDS - started)) -ge "$SHARD_MAX" ]; then
			kill -TERM "$pid" 2>/dev/null
			wait "$pid" 2>/dev/null
			verdict="TIMEOUT $spec (>${SHARD_MAX}s)"
			break
		fi
	done
	if [ -z "$verdict" ]; then
		wait "$pid"
		status=$?
		line="$(grep -E 'successes' "$log" | tail -1 | tr -s ' ')"
		if [ "$status" -eq 0 ]; then
			verdict="PASS $spec — $line"
		else
			verdict="FAIL($status) $spec — $line"
			overall=1
		fi
	else
		overall=1
	fi
	echo "$verdict" >> "$SUMMARY"
	echo "$verdict"
done

echo "run-specs: summary at $SUMMARY"
exit "$overall"
