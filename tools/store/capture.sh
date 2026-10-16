#!/bin/bash
# Captures the in-game screens used for store screenshots at phone aspect (1080x2340), with the
# showcase save (23 levels cleared, 7-day streak). Backs up and restores the real save.
# Usage: tools/store/capture.sh <out dir>
set -euo pipefail
OUT="$1"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/../.."
DIR="$HOME/Library/Application Support/Godot/app_userdata/Prism Loop"
SAVE="$DIR/save.json"
mkdir -p "$OUT"
BACKUP="$(mktemp)"
[ -f "$SAVE" ] && cp "$SAVE" "$BACKUP"
shot() {
  cp tools/store/showcase_save.json "$SAVE"; rm -f "$SAVE.bak"
  "$GODOT" --path . --resolution 1080x2340 "$@" 2>&1 | grep -E "SCRIPT ERROR|screenshot saved" || true
}
ARGS="--clean --today=2026-10-17"
shot res://game/level.tscn -- $ARGS --level=12 --autoplay --screenshot="$OUT/play12.png" --screenshot-at=9
shot res://game/level.tscn -- $ARGS --level=20 --autoplay --screenshot="$OUT/play20.png" --screenshot-at=10
shot res://game/level.tscn -- $ARGS --level=30 --autoplay --screenshot="$OUT/play30.png" --screenshot-at=11
shot res://game/level.tscn -- $ARGS --level=40 --autoplay --screenshot="$OUT/play40.png" --screenshot-at=11
shot res://ui/level_map/level_map.tscn -- $ARGS --screenshot="$OUT/map.png" --screenshot-at=1.5
shot res://ui/level_map/level_map.tscn -- $ARGS --preview=streak --screenshot="$OUT/streak.png" --screenshot-at=1.5
for t in 30 40 50; do
  shot res://game/level.tscn -- $ARGS --level=8 --autoplay --screenshot="$OUT/win8_$t.png" --screenshot-at=$t
done
if [ -s "$BACKUP" ]; then cp "$BACKUP" "$SAVE"; else rm -f "$SAVE"; fi
rm -f "$SAVE.bak" "$BACKUP"
