#!/bin/bash
# Runs gdUnit4 tests headless. Usage: tools/run_tests.sh [res://tests/path]
set -euo pipefail
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
CMD_TOOL=$(find addons/gdUnit4 -name GdUnitCmdTool.gd | head -1)
# Import first so class_name scripts are registered in the global class cache.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s "res://$CMD_TOOL" --ignoreHeadlessMode -a "${1:-res://tests}"
