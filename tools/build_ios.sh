#!/bin/bash
# Exports the iOS Xcode project, archives it and uploads it to App Store Connect.
# Needs Xcode signed in to the Apple Developer team W8S6KJRW8C and the GameAnalytics iOS libraries
# (tools/install_gameanalytics.sh). Each upload needs a higher build number: set
# application/version in the iOS preset of export_presets.cfg (the build is 1.0.0 when it is empty).
# Usage: tools/build_ios.sh [--no-upload]
set -euo pipefail
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
OUT="$PWD/build/ios"
rm -rf "$OUT" && mkdir -p "$OUT"
"$GODOT" --headless --path . --export-release "iOS" "$OUT/prism-loop.ipa" > build/ios-export.log 2>&1
# godot-iap frameworks must keep their Info.plist (decision 030).
IOS_EXPORT_DIR="$OUT" bash addons/godot-iap/scripts/fix_ios_embed.sh
# The exported project asks for "Apple Distribution" with automatic signing, which Xcode rejects;
# archive with the development identity and let the export re-sign for the App Store.
xcodebuild -project "$OUT/prism-loop.xcodeproj" -scheme prism-loop -configuration Release \
  -destination "generic/platform=iOS" -archivePath "$OUT/prism-loop.xcarchive" \
  -allowProvisioningUpdates CODE_SIGN_IDENTITY="Apple Development" archive > build/ios-archive.log 2>&1
[ "${1:-}" = "--no-upload" ] && { echo "archived: $OUT/prism-loop.xcarchive"; exit 0; }
cat > "$OUT/ExportOptions.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>W8S6KJRW8C</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST
# With an App Store Connect API key the upload does not depend on Xcode's signed-in account
# (which fails with "Failed to Use Accounts" when its session has expired).
AUTH=()
KEY="$HOME/.appfactory/AuthKey_T2V3J7QQ55.p8"
[ -f "$KEY" ] && AUTH=(-authenticationKeyPath "$KEY" -authenticationKeyID T2V3J7QQ55 \
  -authenticationKeyIssuerID 028e8d4a-76cc-4ad8-a78a-a72977173731)
xcodebuild -exportArchive -archivePath "$OUT/prism-loop.xcarchive" -exportOptionsPlist "$OUT/ExportOptions.plist" \
  -exportPath "$OUT/export" -allowProvisioningUpdates "${AUTH[@]}" 2>&1 | tee build/ios-upload.log | grep -E "Upload succeeded|EXPORT|error:"
