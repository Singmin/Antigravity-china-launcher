#!/usr/bin/env bash
set -u

APP_TITLE="Antigravity China Launcher"
CONFIG_DIR="$HOME/.config/antigravity-china-launcher"
CONFIG_FILE="$CONFIG_DIR/config.json"
DEFAULT_NO_PROXY="localhost,127.0.0.1,::1"
DEFAULT_PROXY_URL="http://127.0.0.1:7897"
NL=$'\n'

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_ICON_PATH=""
if [ -f "$SCRIPT_DIR/../Resources/AppIcon.icns" ]; then
  APP_ICON_PATH="$SCRIPT_DIR/../Resources/AppIcon.icns"
elif [ -f "$SCRIPT_DIR/../assets/AppIcon.icns" ]; then
  APP_ICON_PATH="$SCRIPT_DIR/../assets/AppIcon.icns"
fi

osascript_escape() {
  printf '%s' "$1" | awk '
    BEGIN { ORS = "" }
    {
      gsub(/\\/, "\\\\")
      gsub(/"/, "\\\"")
      gsub(/\r/, "")
      if (NR > 1) printf "\\n"
      printf "%s", $0
    }
  '
}

build_icon_clause() {
  local fallback="${1:-none}"
  if [ -n "$APP_ICON_PATH" ] && [ -f "$APP_ICON_PATH" ]; then
    local esc_icon
    esc_icon="$(osascript_escape "$APP_ICON_PATH")"
    printf ' with icon (POSIX file "%s" as alias)' "$esc_icon"
  elif [ "$fallback" = "caution" ]; then
    printf ' with icon caution'
  fi
}

show_dialog_buttons() {
  local msg="$1"
  local buttons_spec="$2"
  local default_btn="$3"
  local fallback_icon="${4:-none}"

  local esc_msg esc_title esc_default icon_clause
  esc_msg="$(osascript_escape "$msg")"
  esc_title="$(osascript_escape "$APP_TITLE")"
  esc_default="$(osascript_escape "$default_btn")"
  icon_clause="$(build_icon_clause "$fallback_icon")"

  osascript -e "tell current application
  activate
  button returned of (display dialog \"$esc_msg\" with title \"$esc_title\" buttons $buttons_spec default button \"$esc_default\"$icon_clause)
end tell" 2>/dev/null
}

show_dialog_input() {
  local msg="$1"
  local default_answer="$2"
  local buttons_spec="$3"
  local default_btn="$4"

  local esc_msg esc_answer esc_title esc_default icon_clause
  esc_msg="$(osascript_escape "$msg")"
  esc_answer="$(osascript_escape "$default_answer")"
  esc_title="$(osascript_escape "$APP_TITLE")"
  esc_default="$(osascript_escape "$default_btn")"
  icon_clause="$(build_icon_clause "none")"

  osascript -e "tell current application
  activate
  text returned of (display dialog \"$esc_msg\" default answer \"$esc_answer\" with title \"$esc_title\" buttons $buttons_spec default button \"$esc_default\"$icon_clause)
end tell" 2>/dev/null
}

show_alert() {
  local msg="$1"
  show_dialog_buttons "$msg" '{"好"}' "好" "caution" >/dev/null || true
}

show_notification() {
  local msg="$1"
  local esc_msg esc_title
  esc_msg="$(osascript_escape "$msg")"
  esc_title="$(osascript_escape "$APP_TITLE")"
  osascript -e "display notification \"$esc_msg\" with title \"$esc_title\"" >/dev/null 2>&1 || true
}

is_option_key_pressed() {
  local pressed
  pressed="$(osascript -l JavaScript -e 'ObjC.import("AppKit"); ($.NSEvent.modifierFlags & 0x80000) !== 0' 2>/dev/null || true)"
  [ "$pressed" = "true" ]
}

normalize_proxy_url() {
  local raw
  raw="$(printf '%s' "$1" | tr -d '[:space:]')"
  if [ -z "$raw" ]; then
    printf ''
    return
  fi
  case "$raw" in
    *[!0-9]*)
      case "$raw" in
        *://*) printf '%s' "$raw" ;;
        *) printf 'http://%s' "$raw" ;;
      esac
      ;;
    *)
      printf 'http://127.0.0.1:%s' "$raw"
      ;;
  esac
}

detect_proxy() {
  local sys_proxy
  sys_proxy="$(scutil --proxy 2>/dev/null | awk '
    /HTTPEnable[[:space:]]*:/ { http_en = $3 }
    /HTTPProxy[[:space:]]*:/  { http_host = $3 }
    /HTTPPort[[:space:]]*:/   { http_port = $3 }
    /HTTPSEnable[[:space:]]*:/ { https_en = $3 }
    /HTTPSProxy[[:space:]]*:/  { https_host = $3 }
    /HTTPSPort[[:space:]]*:/   { https_port = $3 }
    END {
      if (http_en == "1" && http_host != "" && http_port != "") {
        printf "http://%s:%s", http_host, http_port
      } else if (https_en == "1" && https_host != "" && https_port != "") {
        printf "http://%s:%s", https_host, https_port
      }
    }
  ')"
  if [ -n "$sys_proxy" ]; then
    printf '%s' "$sys_proxy"
    return 0
  fi

  local port
  for port in 7897 7890 1087 10808 10809 6152 9090; do
    if nc -z -w 1 127.0.0.1 "$port" >/dev/null 2>&1; then
      printf 'http://127.0.0.1:%s' "$port"
      return 0
    fi
  done

  return 1
}

read_json_field() {
  local key="$1"
  if [ ! -f "$CONFIG_FILE" ]; then
    printf ''
    return
  fi
  sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\\([^\"]*\\)\".*/\\1/p" "$CONFIG_FILE" | head -n 1
}

save_config() {
  local proxy_url="$1"
  local no_proxy="$2"
  mkdir -p "$CONFIG_DIR"
  local esc_proxy esc_noproxy
  esc_proxy="$(osascript_escape "$proxy_url")"
  esc_noproxy="$(osascript_escape "$no_proxy")"
  cat > "$CONFIG_FILE" <<EOF
{
  "proxyUrl": "$esc_proxy",
  "noProxy": "$esc_noproxy"
}
EOF
}

parse_host_port() {
  local url="$1"
  local stripped
  stripped="${url#*://}"
  stripped="${stripped%%/*}"
  stripped="${stripped##*@}"
  local host="${stripped%:*}"
  local port="${stripped##*:}"
  if [ "$host" = "$port" ] || [ -z "$port" ]; then
    port="80"
  fi
  printf '%s %s' "$host" "$port"
}

prompt_and_save_config() {
  local prefill=""
  local detected=""
  local hint=""

  if [ -f "$CONFIG_FILE" ]; then
    prefill="$(read_json_field "proxyUrl")"
  fi
  detected="$(detect_proxy || true)"
  if [ -z "$prefill" ]; then
    if [ -n "$detected" ]; then
      prefill="$detected"
    else
      prefill="$DEFAULT_PROXY_URL"
    fi
  fi

  if [ -n "$detected" ]; then
    hint="已自动检测到本地代理：$detected"
  else
    hint="未自动检测到本地代理，请确认 Clash / Surge / v2ray 等已开启。${NL}常见端口：7897、7890、1087、6152"
  fi

  while true; do
    local msg="请确认本地 HTTP 代理地址（可直接输入端口号，例如 7890）：${NL}${NL}${hint}"
    local input_text normalized

    input_text="$(show_dialog_input "$msg" "$prefill" '{"取消", "保存"}' "保存")" || return 1

    normalized="$(normalize_proxy_url "$input_text")"
    if [ -z "$normalized" ]; then
      show_alert "代理地址不能为空，请重新输入。"
      continue
    fi

    case "$normalized" in
      socks*)
        local warn_msg="检测到你输入了 SOCKS 地址（$normalized）。${NL}${NL}推荐填写 HTTP/Mixed 代理地址（如 http://127.0.0.1:7897），否则部分组件可能无法识别。${NL}${NL}是否仍要保存？"
        local btn
        btn="$(show_dialog_buttons "$warn_msg" '{"重新输入", "仍要保存"}' "重新输入" "caution")" || return 1
        if [ "$btn" != "仍要保存" ]; then
          prefill="$normalized"
          continue
        fi
        ;;
    esac

    local current_no_proxy
    current_no_proxy="$(read_json_field "noProxy")"
    if [ -z "$current_no_proxy" ]; then
      current_no_proxy="$DEFAULT_NO_PROXY"
    fi
    save_config "$normalized" "$current_no_proxy"
    return 0
  done
}

find_antigravity_app() {
  local candidate
  for candidate in "/Applications/Antigravity.app" "$HOME/Applications/Antigravity.app"; do
    if [ -d "$candidate" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

CONFIGURE_ONLY=0
if [ "${1:-}" = "--configure" ] || is_option_key_pressed; then
  CONFIGURE_ONLY=1
fi

if [ "$CONFIGURE_ONLY" -eq 1 ]; then
  if ! prompt_and_save_config; then
    exit 0
  fi
  SAVED_PROXY="$(read_json_field "proxyUrl")"
  SAVED_MSG="代理配置已保存：${NL}${SAVED_PROXY}${NL}${NL}配置文件：${CONFIG_FILE}"
  CHOICE="$(show_dialog_buttons "$SAVED_MSG" '{"完成", "立即启动"}' "立即启动" "none")" || exit 0
  if [ "$CHOICE" != "立即启动" ]; then
    exit 0
  fi
elif [ ! -f "$CONFIG_FILE" ]; then
  if ! prompt_and_save_config; then
    exit 0
  fi
fi

PROXY_URL="$(read_json_field "proxyUrl")"
NO_PROXY_VAL="$(read_json_field "noProxy")"
if [ -z "$NO_PROXY_VAL" ]; then
  NO_PROXY_VAL="$DEFAULT_NO_PROXY"
fi
if [ -z "$PROXY_URL" ]; then
  if ! prompt_and_save_config; then
    exit 0
  fi
  PROXY_URL="$(read_json_field "proxyUrl")"
fi

SKIP_PROXY_CHECK=0
while true; do
  if [ "$SKIP_PROXY_CHECK" -eq 0 ]; then
    PROXY_HOST=""
    PROXY_PORT=""
    read -r PROXY_HOST PROXY_PORT <<< "$(parse_host_port "$PROXY_URL")"
    if [ -z "$PROXY_HOST" ] || [ -z "$PROXY_PORT" ] || ! nc -z -w 1 "$PROXY_HOST" "$PROXY_PORT" >/dev/null 2>&1; then
      WARN_MSG="未检测到本地代理正在运行：${NL}${PROXY_URL}${NL}${NL}请先打开你的代理软件（如 Clash / Surge / v2ray），或点击「修改代理」更新端口。"
      BTN="$(show_dialog_buttons "$WARN_MSG" '{"取消", "修改代理", "仍要启动"}' "修改代理" "caution")" || exit 0
      if [ "$BTN" = "修改代理" ]; then
        if ! prompt_and_save_config; then
          exit 0
        fi
        PROXY_URL="$(read_json_field "proxyUrl")"
        NO_PROXY_VAL="$(read_json_field "noProxy")"
        if [ -z "$NO_PROXY_VAL" ]; then
          NO_PROXY_VAL="$DEFAULT_NO_PROXY"
        fi
        continue
      elif [ "$BTN" = "仍要启动" ]; then
        SKIP_PROXY_CHECK=1
      else
        exit 0
      fi
    fi
  fi

  if pgrep -x "Antigravity" >/dev/null 2>&1; then
    RUN_MSG="检测到 Antigravity 当前正在运行。${NL}${NL}需要先退出再通过本启动器重启，代理（${PROXY_URL}）才会生效。${NL}${NL}提示：日后可按住 ⌥ Option 键双击本应用直接修改代理。"
    RUN_BTN="$(show_dialog_buttons "$RUN_MSG" '{"修改代理", "取消", "退出并重启"}' "退出并重启" "caution")" || exit 0
    if [ "$RUN_BTN" = "修改代理" ]; then
      if ! prompt_and_save_config; then
        exit 0
      fi
      PROXY_URL="$(read_json_field "proxyUrl")"
      NO_PROXY_VAL="$(read_json_field "noProxy")"
      if [ -z "$NO_PROXY_VAL" ]; then
        NO_PROXY_VAL="$DEFAULT_NO_PROXY"
      fi
      SKIP_PROXY_CHECK=0
      continue
    elif [ "$RUN_BTN" = "退出并重启" ]; then
      osascript -e 'tell application "Antigravity" to quit' >/dev/null 2>&1 || true
      WAITED=0
      while pgrep -x "Antigravity" >/dev/null 2>&1 && [ "$WAITED" -lt 25 ]; do
        sleep 0.2
        WAITED=$((WAITED + 1))
      done
      if pgrep -x "Antigravity" >/dev/null 2>&1; then
        show_alert "Antigravity 未能在 5 秒内完全退出（可能有未保存的更改）。${NL}${NL}请先手动按 ⌘Q 退出 Antigravity，然后再重新打开本启动器。"
        exit 1
      fi
      break
    else
      exit 0
    fi
  fi

  break
done

APP_PATH="$(find_antigravity_app || true)"
if [ -z "$APP_PATH" ]; then
  show_alert "未在「应用程序」目录找到 Antigravity.app。${NL}${NL}请先安装 Google Antigravity 并拖入「应用程序」，然后再试。"
  exit 1
fi

EXEC_NAME="$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$APP_PATH/Contents/Info.plist" 2>/dev/null || printf 'Antigravity')"
APP_BIN="$APP_PATH/Contents/MacOS/$EXEC_NAME"

if [ ! -x "$APP_BIN" ]; then
  show_alert "无法找到可执行文件：${NL}${APP_BIN}"
  exit 1
fi

export HTTP_PROXY="$PROXY_URL"
export HTTPS_PROXY="$PROXY_URL"
export http_proxy="$PROXY_URL"
export https_proxy="$PROXY_URL"
export NO_PROXY="$NO_PROXY_VAL"
export no_proxy="$NO_PROXY_VAL"

show_notification "正在通过代理 $PROXY_URL 启动 Antigravity..."
nohup "$APP_BIN" >/dev/null 2>&1 &
