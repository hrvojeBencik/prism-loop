#!/bin/bash
# Desktop screenshots of every UI screen for design review. Backs up and restores the real save.
# Usage: tools/ui_shots.sh <out dir> [level]
set -euo pipefail
OUT="$1"; LEVEL="${2:-12}"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
SAVE="$HOME/Library/Application Support/Godot/app_userdata/Prism Loop/save.json"
mkdir -p "$OUT"; BACKUP="$OUT/.save-backup.json"
[ -f "$SAVE" ] && cp "$SAVE" "$BACKUP"
shot() { "$GODOT" --path . --resolution 540x1170 "$@" 2>&1 | grep -E "SCRIPT ERROR|screenshot saved" || true; }
shot res://ui/level_map/level_map.tscn -- --screenshot="$OUT/map.png" --screenshot-at=1.2
shot res://ui/level_map/level_map.tscn -- --preview=streak --screenshot="$OUT/streak.png" --screenshot-at=1.2
shot res://ui/level_map/level_map.tscn -- --preview=settings --screenshot="$OUT/settings.png" --screenshot-at=1.2
for p in pause win lose; do shot res://game/level.tscn -- --level="$LEVEL" --preview=$p --screenshot="$OUT/$p.png" --screenshot-at=2.5; done
if [ -f "$BACKUP" ]; then cp "$BACKUP" "$SAVE"; rm -f "$SAVE.bak" "$BACKUP"; fi
