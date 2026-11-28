#!/usr/bin/env bash
set -u

APP_TITLE="Antigravity China Launcher"
CONFIG_DIR="$HOME/.config/antigravity-china-launcher"
CONFIG_FILE="$CONFIG_DIR/config.json"
DEFAULT_NO_PROXY="localhost,127.0.0.1,::1"
DEFAULT_PROXY_URL="http://127.0.0.1:7897"

osascript_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

show_alert() {
  local msg="$1"
  local escaped
  escaped="$(osascript_escape "$msg")"
  osascript -e "display dialog \"$escaped\" with title \"$APP_TITLE\" buttons {\"好\"} default button \"好\" with icon caution" >/dev/null 2>&1 || true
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
    hint="未自动检测到本地代理，请确认 Clash / Surge / v2ray 等已开启。\n常见端口：7897、7890、1087、6152"
  fi

  while true; do
    local msg="请确认本地 HTTP 代理地址（可直接输入端口号，例如 7890）：\n\n$hint"
    local esc_msg esc_prefill input_text normalized
    esc_msg="$(osascript_escape "$msg")"
    esc_prefill="$(osascript_escape "$prefill")"

    input_text="$(osascript -e "text returned of (display dialog \"$esc_msg\" default answer \"$esc_prefill\" with title \"$APP_TITLE\" buttons {\"取消\", \"保存\"} default button \"保存\")" 2>/dev/null)" || return 1

    normalized="$(normalize_proxy_url "$input_text")"
    if [ -z "$normalized" ]; then
      show_alert "代理地址不能为空，请重新输入。"
      continue
    fi

    case "$normalized" in
      socks*)
        local esc_warn
        esc_warn="$(osascript_escape "检测到你输入了 SOCKS 地址（$normalized）。\n\n推荐填写 HTTP/Mixed 代理地址（如 http://127.0.0.1:7897），否则部分组件可能无法识别。\n\n是否仍要保存？")"
        local btn
        btn="$(osascript -e "button returned of (display dialog \"$esc_warn\" with title \"$APP_TITLE\" buttons {\"重新输入\", \"仍要保存\"} default button \"重新输入\" with icon caution)" 2>/dev/null)" || return 1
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
if [ "${1:-}" = "--configure" ]; then
  CONFIGURE_ONLY=1
fi

if [ "$CONFIGURE_ONLY" -eq 1 ]; then
  if ! prompt_and_save_config; then
    exit 0
  fi
  SAVED_PROXY="$(read_json_field "proxyUrl")"
  ESC_SAVED="$(osascript_escape "代理配置已保存：\n$SAVED_PROXY\n\n配置文件：$CONFIG_FILE")"
  CHOICE="$(osascript -e "button returned of (display dialog \"$ESC_SAVED\" with title \"$APP_TITLE\" buttons {\"完成\", \"立即启动\"} default button \"立即启动\")" 2>/dev/null)" || exit 0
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

while true; do
  read -r PROXY_HOST PROXY_PORT <<< "$(parse_host_port "$PROXY_URL")"
  if nc -z -w 1 "$PROXY_HOST" "$PROXY_PORT" >/dev/null 2>&1; then
    break
  fi

  ESC_WARN="$(osascript_escape "未检测到本地代理正在运行：\n$PROXY_URL\n\n请先打开你的代理软件（如 Clash / Surge / v2ray），或点击「修改代理」更新端口。")"
  BTN="$(osascript -e "button returned of (display dialog \"$ESC_WARN\" with title \"$APP_TITLE\" buttons {\"取消\", \"修改代理\", \"仍要启动\"} default button \"修改代理\" with icon caution)" 2>/dev/null)" || exit 0
  if [ "$BTN" = "修改代理" ]; then
    if ! prompt_and_save_config; then
      exit 0
    fi
    PROXY_URL="$(read_json_field "proxyUrl")"
  elif [ "$BTN" = "仍要启动" ]; then
    break
  else
    exit 0
  fi
done

if pgrep -x "Antigravity" >/dev/null 2>&1; then
  ESC_RUN="$(osascript_escape "检测到 Antigravity 当前正在运行。\n\n请先按 ⌘Q 完全退出官方 Antigravity，再通过本启动器启动，否则代理环境变量可能不会生效。\n\n是否仍要继续启动？")"
  RUN_BTN="$(osascript -e "button returned of (display dialog \"$ESC_RUN\" with title \"$APP_TITLE\" buttons {\"取消\", \"仍要启动\"} default button \"取消\" with icon caution)" 2>/dev/null)" || exit 0
  if [ "$RUN_BTN" != "仍要启动" ]; then
    exit 0
  fi
fi

APP_PATH="$(find_antigravity_app || true)"
if [ -z "$APP_PATH" ]; then
  show_alert "未在「应用程序」目录找到 Antigravity.app。\n\n请先安装 Google Antigravity 并拖入「应用程序」，然后再试。"
  exit 1
fi

EXEC_NAME="$(/usr/libexec/PlistBuddy -c "Print :CFBundleExecutable" "$APP_PATH/Contents/Info.plist" 2>/dev/null || printf 'Antigravity')"
APP_BIN="$APP_PATH/Contents/MacOS/$EXEC_NAME"

if [ ! -x "$APP_BIN" ]; then
  show_alert "无法找到可执行文件：\n$APP_BIN"
  exit 1
fi

export HTTP_PROXY="$PROXY_URL"
export HTTPS_PROXY="$PROXY_URL"
export http_proxy="$PROXY_URL"
export https_proxy="$PROXY_URL"
export NO_PROXY="$NO_PROXY_VAL"
export no_proxy="$NO_PROXY_VAL"

nohup "$APP_BIN" >/dev/null 2>&1 &
