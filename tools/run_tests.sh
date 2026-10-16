#!/bin/bash
# Runs gdUnit4 tests headless. Usage: tools/run_tests.sh [res://tests/path]
set -euo pipefail
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
CMD_TOOL=$(find addons/gdUnit4 -name GdUnitCmdTool.gd | head -1)
# Import first so class_name scripts are registered in the global class cache.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
OUT=$(mktemp)
set +e
"$GODOT" --headless --path . -s "res://$CMD_TOOL" --ignoreHeadlessMode -a "${1:-res://tests}" 2>&1 | tee "$OUT"
CODE=${PIPESTATUS[0]}
set -e
# Last line is the summary, so callers that keep only the tail still see it.
echo "SUMMARY: $(grep -a "Overall Summary" "$OUT" | sed 's/\x1b\[[0-9;]*m//g' | tail -1) exit=$CODE"
rm -f "$OUT"
exit "$CODE"
