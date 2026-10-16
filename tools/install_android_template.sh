#!/bin/sh
# Installs the Android Gradle build template into android/ (gitignored). Needed once per clone,
# because the AdMob plugin requires a Gradle build. The editor flag
# --install-android-build-template does not exit when run headless, so this unpacks it directly.
set -e
VERSION="4.7.2.stable"
TEMPLATES="$HOME/Library/Application Support/Godot/export_templates/$VERSION"
cd "$(dirname "$0")/.."
rm -rf android/build
mkdir -p android/build
unzip -q -o "$TEMPLATES/android_source.zip" -d android/build
printf "%s" "$VERSION" > android/.build_version
touch android/build/.gdignore
echo "android build template $VERSION installed"
