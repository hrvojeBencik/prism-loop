#!/bin/bash
# Installs the GameAnalytics Godot SDK (decision 024) into addons/GameAnalytics, without the
# Windows, Linux, web and tvOS files. Git keeps all but the 101 MB of iOS libraries, so run this
# once on a fresh clone before an iOS export. Usage: tools/install_gameanalytics.sh
set -euo pipefail
VERSION="3.1.2"
cd "$(dirname "$0")/.."
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -sSL -o "$TMP/ga.zip" "https://github.com/GameAnalytics/GA-SDK-GODOT/releases/download/$VERSION/GameAnalytics-Godot-$VERSION.zip"
unzip -q "$TMP/ga.zip" -d "$TMP/x"
rm -rf addons/GameAnalytics/lib/ios addons/GameAnalytics/bin/ios
mkdir -p addons/GameAnalytics/lib addons/GameAnalytics/bin
cp -R "$TMP/x/addons/GameAnalytics/lib/ios" addons/GameAnalytics/lib/ios
cp -R "$TMP/x/addons/GameAnalytics/bin/ios" addons/GameAnalytics/bin/ios
rm -rf addons/GameAnalytics/lib/ios/GameAnalytics.xcframework/tvos-*
echo "GameAnalytics $VERSION iOS libraries installed"
