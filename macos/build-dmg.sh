#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ASSETS_DIR="$SCRIPT_DIR/assets"
APP_ICON="$ASSETS_DIR/AppIcon.icns"
DMG_BG="$ASSETS_DIR/dmg-background.tiff"
VOL_NAME="Antigravity China Launcher"
OUT_DMG="${1:-$REPO_ROOT/dist/Antigravity-china-launcher-macos.dmg}"
OUT_DIR="$(dirname "$OUT_DMG")"

if [ ! -f "$APP_ICON" ]; then
  echo "Error: missing app icon asset: $APP_ICON" >&2
  exit 1
fi
if [ ! -f "$DMG_BG" ]; then
  echo "Error: missing DMG background asset: $DMG_BG" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
STAGE_DIR="$WORK_DIR/stage"
RW_DMG="$WORK_DIR/temp.dmg"
MOUNT_DEV=""
MOUNT_DIR=""

cleanup() {
  if [ -n "${MOUNT_DEV:-}" ]; then
    hdiutil detach "$MOUNT_DEV" -quiet >/dev/null 2>&1 || hdiutil detach -force "$MOUNT_DEV" -quiet >/dev/null 2>&1 || true
  elif [ -n "${MOUNT_DIR:-}" ] && [ -d "$MOUNT_DIR" ]; then
    hdiutil detach "$MOUNT_DIR" -quiet >/dev/null 2>&1 || hdiutil detach -force "$MOUNT_DIR" -quiet >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

APP_DIR="$STAGE_DIR/Antigravity (Proxy).app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$STAGE_DIR/.background" "$OUT_DIR"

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
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>com.antigravity.china.launcher</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Antigravity (Proxy)</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.1.0</string>
  <key>CFBundleVersion</key>
  <string>2</string>
  <key>LSMinimumSystemVersion</key>
  <string>12.0</string>
  <key>LSUIElement</key>
  <true/>
</dict>
</plist>
EOF

cp "$SCRIPT_DIR/src/launcher.sh" "$MACOS_DIR/AntigravityProxy"
chmod +x "$MACOS_DIR/AntigravityProxy"

cp "$APP_ICON" "$RESOURCES_DIR/AppIcon.icns"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP_DIR"
fi

ln -s /Applications "$STAGE_DIR/Applications"
cp "$DMG_BG" "$STAGE_DIR/.background/background.tiff"

STAGE_KB="$(du -sk "$STAGE_DIR" | awk '{print $1}')"
DMG_MB=$(( (STAGE_KB / 1024) + 32 ))

hdiutil create \
  -volname "$VOL_NAME" \
  -srcfolder "$STAGE_DIR" \
  -fs HFS+ \
  -fsargs "-c c=64,a=16,e=16" \
  -format UDRW \
  -size "${DMG_MB}m" \
  "$RW_DMG"

ATTACH_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG")"
MOUNT_DEV="$(printf '%s\n' "$ATTACH_OUT" | awk '$1 ~ /^\/dev\// { print $1; exit }')"
MOUNT_DIR="$(printf '%s\n' "$ATTACH_OUT" | awk -F'\t' 'NF >= 3 && $3 != "" { print $3; exit }')"

if [ -z "$MOUNT_DIR" ] || [ ! -d "$MOUNT_DIR" ]; then
  echo "Error: failed to determine DMG mount point" >&2
  exit 1
fi

ACTUAL_VOL_NAME="$(basename "$MOUNT_DIR")"
if ! osascript - "$ACTUAL_VOL_NAME" <<'APPLESCRIPT'
on run argv
  set volName to item 1 of argv
  tell application "Finder"
    tell disk volName
      open
      set current view of container window to icon view
      set toolbar visible of container window to false
      set statusbar visible of container window to false
      set the bounds of container window to {200, 140, 860, 608}
      set viewOptions to the icon view options of container window
      set arrangement of viewOptions to not arranged
      set icon size of viewOptions to 96
      set text size of viewOptions to 13
      set background picture of viewOptions to file ".background:background.tiff"
      set position of item "Antigravity (Proxy).app" of container window to {185, 175}
      set position of item "Applications" of container window to {475, 175}
      close
      open
      update without registering applications
      delay 2
      close
    end tell
  end tell
end run
APPLESCRIPT
then
  echo "Warning: Finder DMG layout customization failed (non-fatal)" >&2
fi

# Apply volume icon AFTER Finder finishes; Finder can remove .VolumeIcon.icns and clear the C bit on update/close.
cp "$APP_ICON" "$MOUNT_DIR/.VolumeIcon.icns"
if command -v SetFile >/dev/null 2>&1; then
  SetFile -a V "$MOUNT_DIR/.VolumeIcon.icns" >/dev/null 2>&1 || true
  SetFile -a V "$MOUNT_DIR/.background" >/dev/null 2>&1 || true
  SetFile -a C "$MOUNT_DIR"
fi

sync
sleep 1

DETACHED=0
for _ in 1 2 3 4 5; do
  if hdiutil detach "$MOUNT_DEV" -quiet >/dev/null 2>&1; then
    DETACHED=1
    break
  fi
  sleep 1
done
if [ "$DETACHED" -ne 1 ]; then
  hdiutil detach -force "$MOUNT_DEV" -quiet
fi
MOUNT_DEV=""
MOUNT_DIR=""

rm -f "$OUT_DMG"
hdiutil convert "$RW_DMG" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -o "$OUT_DMG"

echo "Built DMG: $OUT_DMG"
