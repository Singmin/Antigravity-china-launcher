#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ -x "/Applications/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" ]; then
  exec "/Applications/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" --configure
elif [ -x "$HOME/Applications/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" ]; then
  exec "$HOME/Applications/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" --configure
elif [ -x "$SCRIPT_DIR/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" ]; then
  exec "$SCRIPT_DIR/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" --configure
elif [ -f "$SCRIPT_DIR/launcher.sh" ]; then
  exec bash "$SCRIPT_DIR/launcher.sh" --configure
else
  osascript -e 'display dialog "未找到 Antigravity (Proxy).app。请先将它拖入「应用程序」文件夹，再修改配置。" with title "Antigravity China Launcher" buttons {"好"} default button "好" with icon caution' >/dev/null 2>&1 || true
  exit 1
fi
