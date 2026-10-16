#!/bin/bash
# Builds the signed Google Play bundle build/prism-loop.aab (preset "Android Play").
# Signing key: ~/.keys/prism-loop-upload.keystore, details in ~/.keys/prism-loop-upload.txt.
# Bump version/code in export_presets.cfg (both Android presets) for every upload.
set -euo pipefail
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
INFO="$HOME/.keys/prism-loop-upload.txt"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(grep '^keystore=' "$INFO" | cut -d= -f2-)"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$(grep '^alias=' "$INFO" | cut -d= -f2-)"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(grep '^password=' "$INFO" | cut -d= -f2-)"
mkdir -p build
"$GODOT" --headless --path . --export-release "Android Play" build/prism-loop.aab
ls -la build/prism-loop.aab
