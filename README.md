# Antigravity China Launcher agy中国大陆网络连接解决方案

中文 | [English](README_EN.md)

这是一个面向 **Windows 与 macOS** 用户的、**进程级代理一键启动方案**。

它适用于在中国大陆网络环境下遇到以下问题的 Google Antigravity 用户：

- Antigravity 主界面可以打开，但登录、模型或 Agent 无法连接；
- Electron 界面能够联网，但底层 Language Server / Agent 无法联网；
- 不希望开启代理软件的全局模式（Global Mode）；
- 不希望启用 TUN 虚拟网卡；
- 不希望修改 Windows / macOS 持久化环境变量、注册表或整机代理策略。

> 本项目**不是** Antigravity 汉化项目，也**不是**代理软件本身。它只提供一个独立启动入口，在启动官方 Antigravity 时将本地 HTTP 代理环境变量临时注入其进程树，不影响电脑上的其他软件。

### 项目特色

- **Windows & macOS 双平台开箱即用**：Windows 解压后双击 `双击安装.bat` 即可安装；macOS 提供带专属图标、拖拽指引与 3 步说明的 `.dmg` 安装包，只需拖入「应用程序」并授权这**唯一一个应用**。
- **小白友好、免敲命令行**：自动读取系统当前代理并探测 Clash / Clash Verge / v2rayN / Surge 等常见本地端口，自动查找 Antigravity 路径，无需手改复杂配置文件；macOS 随时按住 `⌥ Option` 双击即可修改代理。
- **启动前自检与弹窗提示**：每次启动前自动检测代理端口是否连通；代理忘开、端口更换或程序未安装时会弹出清晰提示（macOS 检测到 Antigravity 已运行时还支持一键 **`退出并重启`** 或 **`修改代理`**），告别“双击没反应”。
- **零依赖、可审计、不污染系统**：纯脚本实现，无需安装 Python / Node / Go 等环境，不修改注册表或系统全局网络设置，卸载只需删除快捷方式/应用即可。

---

## 3 步快速开始

> **前提条件**：请先在本地安装并开启你的代理软件（如 Clash Verge / Mihomo、v2rayN、Surge 等），并已安装官方 **Google Antigravity**。

### Windows

1. **下载**：前往本仓库的 **GitHub Releases** 页面，下载 `Antigravity-china-launcher-windows.zip`。
2. **安装**：解压到一个**不会随意删除**的文件夹（例如 `D:\Tools\Antigravity-launcher\`），双击运行 **`双击安装.bat`**。
   - 向导会自动检测当前系统代理与常见本地代理端口（如 `7897`、`7890`、`10808`），并自动查找 `Antigravity.exe` 路径，在桌面生成快捷方式。
3. **启动**：以后每次使用，直接双击桌面上的 **`Antigravity (Proxy)`** 即可通过代理启动。

> [!NOTE]
> 桌面快捷方式会指向解压目录中的 `scripts\launch.vbs`，请保留解压后的文件夹，不要安装完就删除。

### macOS

1. **下载**：前往本仓库的 **GitHub Releases** 页面，下载 `Antigravity-china-launcher-macos.dmg`。
2. **安装**：双击打开 DMG，按照窗口内的拖拽指引与 3 步说明，将带专属图标的 **`Antigravity (Proxy)`** 拖入右侧 **`Applications`**（应用程序）文件夹。
3. **首次启动（全程仅需授权这一个应用）**：
   - DMG 中不含任何 `.command` 脚本，你只需为 `Antigravity (Proxy)` 这一个应用授权一次即可：
   - **macOS Sequoia / Sonoma（推荐）**：双击打开 `Antigravity (Proxy)` 遇到系统拦截提示后点击「好 / 完成」，再前往 **`系统设置 → 隐私与安全性`**，在底部点击 **`仍要打开`**。
   - **右键方式**：在「应用程序」中**右键点击** `Antigravity (Proxy)` → 选择 **`打开`** → 在弹窗中再次点击 **`打开`**。
   - **终端一键放行**：也可以打开「终端（Terminal）」执行一次以下命令后再双击启动：
     ```bash
     xattr -cr "/Applications/Antigravity (Proxy).app"
     ```
4. **确认代理**：首次启动时会自动检测本地 HTTP 代理并弹窗预填，确认或修改端口号后点击 **`保存`** 即可自动启动 Antigravity。日后想随时改端口，只需**按住 `⌥ Option` 键双击** `Antigravity (Proxy)` 即可直接打开设置弹窗。

> [!IMPORTANT]
> 如果官方 Antigravity 已经在后台运行，双击 `Antigravity (Proxy)` 时会自动检测并弹窗提示——直接点击 **`退出并重启`** 即可一键干净退出并以代理重新启动（也可手动按 **`⌘Q`** 完全退出后再打开，或点击 **`修改代理`** 调整端口）。

---

## 常见问题（FAQ）

<details>
<summary><b>1. 启动时弹窗提示“未检测到本地代理正在运行”怎么办？</b></summary>

说明启动器当前配置的代理地址（例如 `http://127.0.0.1:7897`）暂时无法连通：
1. 请先确认你的代理软件（Clash / v2rayN / Surge 等）已经打开并处于运行状态。
2. 确认你的代理软件开启了 **HTTP / Mixed（混合）** 本地端口。
3. 如果代理软件使用的是其他端口（例如 `7890`、`10809`、`6152`），按下方第 2 条修改端口即可。

</details>

<details>
<summary><b>2. 如何修改代理端口？</b></summary>

- **Windows**：打开之前解压的文件夹，重新双击 **`双击安装.bat`**，在向导中输入新的端口号（如 `7890`）或完整地址，会自动更新同目录下的 `config.json`。
- **macOS**：
  - 方法 A（推荐，随时主动修改）：**按住 `⌥ Option` 键**双击打开 **`Antigravity (Proxy)`**，直接弹出代理配置窗口。
  - 方法 B（弹窗内一键修改）：当代理未连通或检测到 Antigravity 已在运行时，直接点击弹窗中的 **`修改代理`** 按钮。
  - 方法 C（进阶 / 命令行）：直接编辑 `~/.config/antigravity-china-launcher/config.json` 中的 `proxyUrl`，或在终端执行：
    ```bash
    "/Applications/Antigravity (Proxy).app/Contents/MacOS/AntigravityProxy" --configure
    ```

</details>

<details>
<summary><b>3. macOS 提示“无法打开 / 来自身份不明的开发者”或代理没生效？</b></summary>

- **Gatekeeper 拦截**：本项目未购买 Apple 开发者签名，但全程**只需为 `Antigravity (Proxy)` 这一个应用授权一次**（不再包含任何 `.command` 脚本）：
  - **macOS Sequoia / Sonoma**：先双击打开一次并关闭拦截提示，再前往 **`系统设置 → 隐私与安全性`**，点击底部的 **`仍要打开`**；
  - 或在「应用程序」中**右键 → 打开**；
  - 或在终端执行一次：
    ```bash
    xattr -cr "/Applications/Antigravity (Proxy).app"
    ```
- **代理未生效**：macOS 应用为单实例运行。如果官方 Antigravity 已经在后台打开（哪怕只是关闭了窗口但程序坞图标下面仍有小圆点），双击 **`Antigravity (Proxy)`** 会在弹窗中提供 **`退出并重启`** 按钮，点击即可一键干净退出并以代理重新启动（也可以手动按 **`⌘Q`** 完全退出后再打开 `Antigravity (Proxy)`）。

</details>

<details>
<summary><b>4. 如何不走代理、正常启动原版 Antigravity？</b></summary>

- **Windows**：不要点桌面的 `Antigravity (Proxy)`，直接从开始菜单或原安装目录启动官方的 **Antigravity** 即可。
- **macOS**：先按 **`⌘Q`** 完全退出当前运行的 Antigravity，然后直接从「应用程序」、启动台或聚焦搜索打开原版 **Antigravity** 即可。

</details>

<details>
<summary><b>5. 如何彻底卸载本工具？</b></summary>

本工具不会写入注册表或系统全局环境变量，卸载非常干净：
- **Windows**：删除桌面上的 `Antigravity (Proxy)` 快捷方式，并删除解压出来的整个启动器文件夹即可。
- **macOS**：将「应用程序」中的 `Antigravity (Proxy).app` 移到废纸篓；如需一并清除配置文件，可在终端执行：
  ```bash
  rm -rf ~/.config/antigravity-china-launcher
  ```

</details>

---

## 工作原理与安全性

本启动器只做一件事：**在启动 Google Antigravity 时，仅为其子进程树设置进程级环境变量**：

- `HTTP_PROXY` / `http_proxy`：指向你确认的本地 HTTP 代理地址（例如 `http://127.0.0.1:7897`）
- `HTTPS_PROXY` / `https_proxy`：指向同一本地 HTTP 代理地址
- `NO_PROXY` / `no_proxy`：默认 `localhost,127.0.0.1,::1`

**为什么安全？**
- **不开全局 / 不改 TUN**：不会更改系统全局代理模式，不影响电脑上其他软件的网络流量。
- **不污染系统环境**：不会修改 Windows 注册表、不会写入系统/用户永久环境变量，也不修改 macOS 系统网络配置（检测阶段仅为只读查询）。
- **纯文本脚本、完全可审计**：仓库内没有任何闭源二进制可执行文件，全部逻辑均为明文脚本，可直接查看：
  - Windows：[双击安装.bat](windows/双击安装.bat)、[install.ps1](windows/scripts/install.ps1)、[launch.ps1](windows/scripts/launch.ps1)、[launch.vbs](windows/scripts/launch.vbs)、[config.example.json](windows/config.example.json)
  - macOS：[launcher.sh](macos/src/launcher.sh)、[build-dmg.sh](macos/build-dmg.sh)

---

## 构建与发布（Build & Release）

本项目通过 GitHub Actions（[.github/workflows/release.yml](.github/workflows/release.yml)）自动构建并发布双平台安装包：

1. 推送形如 `v*` 的版本标签即可触发自动构建与 Release 发布：
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```
2. 工作流会自动完成以下任务并上传附件到对应 GitHub Release：
   - **Windows**（`windows-latest`）：校验 `windows/config.example.json` 与 `windows/scripts/*.ps1` 语法，打包生成 `Antigravity-china-launcher-windows.zip`。
   - **macOS**（`macos-latest`）：使用 `bash -n` 校验 `macos/src/launcher.sh` 与 `macos/build-dmg.sh` 语法，运行 `bash macos/build-dmg.sh dist/Antigravity-china-launcher-macos.dmg` 打包应用图标、定制 DMG 界面与启动器，生成 `Antigravity-china-launcher-macos.dmg`。
3. 如需在本地 macOS 机器手动构建 DMG，可直接运行：
   ```bash
   bash macos/build-dmg.sh
   ```
