#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Skydive Launchpad"
APP_DIR="$ROOT_DIR/build/${APP_NAME}.app"
CONTENTS_DIR="$APP_DIR/Contents"

mkdir -p "$CONTENTS_DIR/MacOS"
rm -f "$CONTENTS_DIR/MacOS/SkydiveLaunchpad" "$CONTENTS_DIR/Info.plist" "$CONTENTS_DIR/PkgInfo"

swiftc -swift-version 5 -parse-as-library -target "$(uname -m)-apple-macosx13.0" \
  "$ROOT_DIR"/Sources/SkydiveLaunchpad/*.swift \
  -framework SwiftUI \
  -framework AppKit \
  -o "$CONTENTS_DIR/MacOS/SkydiveLaunchpad"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>zh_CN</string>
  <key>CFBundleExecutable</key><string>SkydiveLaunchpad</string>
  <key>CFBundleIdentifier</key><string>local.skydive.launchpad</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>Skydive Launchpad</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

printf 'APPL????' > "$CONTENTS_DIR/PkgInfo"
codesign --force --deep --sign - "$APP_DIR"
echo "Built: $APP_DIR"
