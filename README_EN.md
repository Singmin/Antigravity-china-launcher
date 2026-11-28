# Antigravity China Launcher

Launch Google Antigravity with a process-scoped local HTTP proxy — no system-wide Global Mode or TUN mode required.

[中文](README.md) | English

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
2. **Install**: Open the DMG and drag **`Antigravity (Proxy)`** into **`Applications`**.
3. **First-Launch Gatekeeper Guide**:
   - In `Applications`, **Right-click** (or Control-click) `Antigravity (Proxy)` → click **`Open`** (`打开`) → confirm **`Open`**.
   - If macOS blocks the app without offering an Open button (e.g., on macOS Sequoia), run this once in Terminal:
     ```bash
     xattr -cr "/Applications/Antigravity (Proxy).app"
     ```
4. **Confirm Proxy**: On first launch, a popup pre-fills your auto-detected local HTTP proxy. Confirm or enter your port and click **Save** (`保存`) to launch Antigravity.

> [!IMPORTANT]
> If official Antigravity is already running, press **`⌘Q` (`Cmd+Q`)** to quit it completely before launching via `Antigravity (Proxy)`, otherwise the proxy environment variables will not apply to the existing instance.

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
  - Option A: Double-click **`配置代理.command`** (included in the DMG; you can also copy it anywhere) to open the proxy configuration popup.
  - Option B: Click **`修改代理`** (Change Proxy) when the proxy-unreachable warning appears.
  - Option C: Edit `proxyUrl` directly in `~/.config/antigravity-china-launcher/config.json`.

</details>

<details>
<summary><b>3. macOS Gatekeeper warning or proxy not taking effect?</b></summary>

- **Gatekeeper**: The app bundle is unsigned/unnotarized. Use **Right-click → Open** on first run, or clear the quarantine attribute in Terminal:
  ```bash
  xattr -cr "/Applications/Antigravity (Proxy).app"
  ```
- **Proxy not taking effect**: macOS apps are single-instance. Quit Antigravity completely with **`⌘Q`** (`Cmd+Q`) before opening **`Antigravity (Proxy)`**.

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
- **macOS**: Move `/Applications/Antigravity (Proxy).app` (and `配置代理.command` if copied) to Trash, and optionally remove the config directory:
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
  - macOS: [launcher.sh](macos/src/launcher.sh), [configure.sh](macos/src/configure.sh), [build-dmg.sh](macos/build-dmg.sh)

---

## Build & Release

GitHub Actions ([.github/workflows/release.yml](.github/workflows/release.yml)) automatically builds and attaches both release artifacts when you push a `v*` tag:

```bash
git tag v1.0.0
git push origin v1.0.0
```

- **Windows** (`windows-latest`): validates `windows/config.example.json` and `windows/scripts/*.ps1`, then packages `windows/*` into `Antigravity-china-launcher-windows.zip`.
- **macOS** (`macos-latest`): runs `bash -n` on `macos/src/launcher.sh`, `macos/src/configure.sh`, and `macos/build-dmg.sh`, then runs `bash macos/build-dmg.sh dist/Antigravity-china-launcher-macos.dmg` to produce `Antigravity-china-launcher-macos.dmg`.
- **Release**: publishes a GitHub Release with both `Antigravity-china-launcher-windows.zip` and `Antigravity-china-launcher-macos.dmg`.
