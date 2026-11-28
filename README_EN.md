# Antigravity China Launcher

[中文](README.md) | English

A one-click, **process-scoped HTTP proxy launcher** for Google Antigravity on **Windows and macOS**.

It is designed for Google Antigravity users in restrictive network environments (such as mainland China) who run into:

- Antigravity opens, but sign-in, models, or the Agent fail to connect;
- The Electron UI can reach the network, while the underlying Language Server / Agent cannot;
- You do not want to turn on Global Mode in your proxy client;
- You do not want to enable a TUN virtual network adapter;
- You do not want to modify persistent Windows / macOS environment variables, the registry, or system-wide proxy policies.

> This project is **not** a Chinese localization patch for Antigravity, nor is it a proxy client itself. It simply provides a standalone launcher that injects local HTTP proxy environment variables into the Antigravity process tree at launch time, leaving all other apps untouched.

### Highlights

- **Ready Out of the Box on Windows & macOS**: Double-click `双击安装.bat` after unzipping on Windows; on macOS, open the styled `.dmg` installer (featuring a custom Antigravity icon, drag-to-Applications arrow, and built-in 3-step guide) and drag **one single app** (`Antigravity (Proxy)`) into `Applications`.
- **Beginner-Friendly, No Terminal Setup**: Automatically reads your system proxy and probes common local proxy ports (Clash / Clash Verge / v2rayN / Surge, etc.), locates Antigravity automatically, and writes clean config files for you. On macOS, hold `⌥ Option` while opening the app anytime to reconfigure your proxy.
- **Pre-Launch Checks & Clear Dialogs**: Verifies proxy reachability before launching; warns you with a clear dialog if the proxy is not running, the port changed, or Antigravity is missing — and on macOS offers one-click **Quit & Relaunch** (`退出并重启`) or **Change Proxy** (`修改代理`) when Antigravity is already running, instead of failing silently.
- **Zero Dependencies & System-Clean**: Pure inspectable scripts with no Python, Node, or Go runtime required, no registry or global network changes, and effortless uninstall.

---

## 3-Step Quick Start

> **Prerequisites**: Make sure your local proxy client (e.g., Clash Verge / Mihomo, v2rayN, Surge) and official **Google Antigravity** are already installed and running (for the proxy).

### Windows

1. **Download**: Go to the **GitHub Releases** page and download `Antigravity-china-launcher-windows.zip`.
2. **Install**: Unzip to a permanent folder (e.g. `D:\Tools\Antigravity-launcher\`) and double-click **`双击安装.bat`**.
   - The setup wizard auto-detects your current Windows system proxy or common local proxy ports (`7897`, `7890`, `10808`, etc.), locates `Antigravity.exe`, saves `config.json`, and creates a Desktop shortcut.
3. **Launch**: Double-click **`Antigravity (Proxy)`** on your Desktop whenever you want to launch Antigravity through your proxy.

> [!NOTE]
> The Desktop shortcut points to `scripts\launch.vbs` inside the unzipped folder, so keep that folder after setup.

### macOS

1. **Download**: Go to the **GitHub Releases** page and download `Antigravity-china-launcher-macos.dmg`.
2. **Install**: Open the DMG and follow the installer window guide to drag **`Antigravity (Proxy)`** (with its custom Antigravity icon) into **`Applications`**.
3. **First-Launch Gatekeeper Guide (Only One App to Authorize)**:
   - No `.command` helper script is shipped or needed — you only ever need to authorize this single `Antigravity (Proxy)` app once:
   - **macOS Sequoia / Sonoma (recommended)**: Double-click `Antigravity (Proxy)` once; when macOS blocks it, dismiss the alert, then go to **System Settings → Privacy & Security** (`系统设置 → 隐私与安全性`) and click **Open Anyway** (`仍要打开`).
   - **Right-click alternative**: In `Applications`, **Right-click** (or Control-click) `Antigravity (Proxy)` → click **`Open`** (`打开`) → confirm **`Open`**.
   - **Terminal alternative**: Or run this once in Terminal before double-clicking:
     ```bash
     xattr -cr "/Applications/Antigravity (Proxy).app"
     ```
4. **Confirm Proxy**: On first launch, a popup pre-fills your auto-detected local HTTP proxy. Confirm or enter your port and click **Save** (`保存`) to launch Antigravity. To change the port anytime later, hold **`⌥ Option`** while double-clicking `Antigravity (Proxy)`.

> [!IMPORTANT]
> If official Antigravity is already running, opening `Antigravity (Proxy)` automatically detects it and offers a one-click **`退出并重启`** (Quit & Relaunch) button to cleanly quit and relaunch with your proxy applied (along with a **`修改代理`** / Change Proxy button). You can also press **`⌘Q` (`Cmd+Q`)** manually first.

---

## FAQ

<details>
<summary><b>1. Why do I see a "proxy not running" warning dialog?</b></summary>

The launcher checks TCP connectivity to the configured proxy address (e.g. `http://127.0.0.1:7897`) before starting Antigravity:
1. Make sure your proxy client (Clash, v2rayN, Surge, etc.) is running and exposes a local **HTTP / Mixed** port.
2. If your client listens on a different port (e.g. `7890`, `10809`, `6152`), update your port using step 2 below.

</details>

<details>
<summary><b>2. How do I change the proxy port?</b></summary>

- **Windows**: Double-click **`双击安装.bat`** in your unzipped folder again and enter the new port or full URL (updates `config.json`).
- **macOS**:
  - Option A (Recommended, anytime): Hold **`⌥ Option`** while double-clicking/opening **`Antigravity (Proxy)`** to open the proxy settings popup directly.
  - Option B (From a prompt): Click **`修改代理`** (Change Proxy) when the proxy-unreachable or already-running dialog appears.
  - Option C (Advanced / CLI): Edit `proxyUrl` directly in `~/.config/antigravity-china-launcher/config.json`, or run:
    ```bash
    "/Applications/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" --configure
    ```

</details>

<details>
<summary><b>3. macOS Gatekeeper warning or proxy not taking effect?</b></summary>

- **Gatekeeper**: The app bundle is unsigned/unnotarized, so macOS asks for confirmation once. Because no `.command` script is shipped, you only need to authorize **`Antigravity (Proxy)`** once:
  - **macOS Sequoia / Sonoma**: Open it once (dismiss the block), then go to **System Settings → Privacy & Security** (`系统设置 → 隐私与安全性`) and click **Open Anyway** (`仍要打开`);
  - Or **Right-click → Open** in `Applications`;
  - Or clear the quarantine attribute in Terminal:
    ```bash
    xattr -cr "/Applications/Antigravity (Proxy).app"
    ```
- **Proxy not taking effect**: macOS apps are single-instance. If official Antigravity is already running, opening **`Antigravity (Proxy)`** offers a one-click **`退出并重启`** (Quit & Relaunch) button to cleanly restart it with the proxy applied (or quit manually with **`⌘Q`** first).

</details>

<details>
<summary><b>4. How do I launch Antigravity normally without the proxy?</b></summary>

- **Windows**: Launch the original **Antigravity** shortcut from the Start Menu instead of `Antigravity (Proxy)`.
- **macOS**: Quit Antigravity with **`⌘Q`**, then open the original **Antigravity** app from `Applications`, Launchpad, or Spotlight.

</details>

<details>
<summary><b>5. How do I uninstall completely?</b></summary>

No registry keys or persistent system environment variables are created:
- **Windows**: Delete the `Antigravity (Proxy)` Desktop shortcut and delete the unzipped launcher folder.
- **macOS**: Move `/Applications/Antigravity (Proxy).app` to Trash, and optionally remove the config directory:
  ```bash
  rm -rf ~/.config/antigravity-china-launcher
  ```

</details>

---

## How It Works & Safety

The launcher injects proxy variables **only into the Antigravity process tree** at launch time:

- `HTTP_PROXY` / `http_proxy`: your configured local HTTP proxy URL (e.g., `http://127.0.0.1:7897`)
- `HTTPS_PROXY` / `https_proxy`: same local HTTP proxy URL
- `NO_PROXY` / `no_proxy`: defaults to `localhost,127.0.0.1,::1`

**Why it is safe:**
- **No Global Mode / No TUN**: Other apps and system network settings remain untouched.
- **No persistent changes**: Never writes to the Windows Registry, persistent User/System environment variables, or macOS system proxy settings (system proxy settings are only read during auto-detection).
- **100% plain-text, inspectable scripts**: No compiled binaries are shipped. You can inspect every line:
  - Windows: [双击安装.bat](windows/双击安装.bat), [install.ps1](windows/scripts/install.ps1), [launch.ps1](windows/scripts/launch.ps1), [launch.vbs](windows/scripts/launch.vbs), [config.example.json](windows/config.example.json)
  - macOS: [launcher.sh](macos/src/launcher.sh), [build-dmg.sh](macos/build-dmg.sh)

---

## Build & Release

GitHub Actions ([.github/workflows/release.yml](.github/workflows/release.yml)) automatically builds and attaches both release artifacts when you push a `v*` tag:

```bash
git tag v1.0.0
git push origin v1.0.0
```

- **Windows** (`windows-latest`): validates `windows/config.example.json` and `windows/scripts/*.ps1`, then packages `windows/*` into `Antigravity-china-launcher-windows.zip`.
- **macOS** (`macos-latest`): runs `bash -n` on `macos/src/launcher.sh` and `macos/build-dmg.sh`, then runs `bash macos/build-dmg.sh dist/Antigravity-china-launcher-macos.dmg` to bundle the app icon, styled DMG layout, and launcher into `Antigravity-china-launcher-macos.dmg`.
- **Release**: publishes a GitHub Release with both `Antigravity-china-launcher-windows.zip` and `Antigravity-china-launcher-macos.dmg`.

To build the macOS DMG locally on a Mac:

```bash
bash macos/build-dmg.sh
```
