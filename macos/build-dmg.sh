#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_DMG="${1:-$REPO_ROOT/dist/Antigravity-china-launcher-macos.dmg}"
OUT_DIR="$(dirname "$OUT_DMG")"

STAGE_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$STAGE_DIR"
}
trap cleanup EXIT

APP_DIR="$STAGE_DIR/Antigravity (Proxy).app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

mkdir -p "$MACOS_DIR" "$OUT_DIR"

cat > "$CONTENTS_DIR/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>zh_CN</string>
  <key>CFBundleDisplayName</key>
  <string>Antigravity (Proxy)</string>
  <key>CFBundleExecutable</key>
  <string>AntigravityProxy</string>
  <key>CFBundleIdentifier</key>
  <string>com.antigravity.china.launcher</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Antigravity (Proxy)</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>12.0</string>
  <key>LSUIElement</key>
  <true/>
</dict>
</plist>
EOF

cp "$SCRIPT_DIR/src/launcher.sh" "$MACOS_DIR/AntigravityProxy"
chmod +x "$MACOS_DIR/AntigravityProxy"

cp "$SCRIPT_DIR/src/configure.sh" "$STAGE_DIR/配置代理.command"
chmod +x "$STAGE_DIR/配置代理.command"

ln -s /Applications "$STAGE_DIR/Applications"

rm -f "$OUT_DMG"
hdiutil create \
  -volname "Antigravity China Launcher" \
  -srcfolder "$STAGE_DIR" \
  -ov \
  -format UDZO \
  "$OUT_DMG"

echo "Built DMG: $OUT_DMG"
