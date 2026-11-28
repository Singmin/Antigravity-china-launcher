[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$windowsRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $windowsRoot 'config.json'
$launchVbs = Join-Path $PSScriptRoot 'launch.vbs'

function Test-TcpPort {
    param(
        [string]$TargetHost,
        [int]$Port,
        [int]$TimeoutMs = 200
    )
    $client = $null
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $iar = $client.BeginConnect($TargetHost, $Port, $null, $null)
        $connected = $iar.AsyncWaitHandle.WaitOne($TimeoutMs, $false)
        if ($connected -and $client.Connected) {
            $client.EndConnect($iar) | Out-Null
            return $true
        }
        return $false
    } catch {
        return $false
    } finally {
        if ($null -ne $client) {
            $client.Dispose()
        }
    }
}

function Normalize-ProxyEntry {
    param([string]$Raw)
    $val = $Raw.Trim()
    if ([string]::IsNullOrWhiteSpace($val)) { return $null }
    if ($val -match '^\d+$') {
        return "http://127.0.0.1:$val"
    }
    if ($val -notmatch '^[a-zA-Z][a-zA-Z0-9+\-.]*://') {
        return "http://$val"
    }
    return $val
}

function Get-SystemProxyCandidate {
    $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
    try {
        $props = Get-ItemProperty -Path $regPath -ErrorAction Stop
        if ($props.ProxyEnable -ne 1 -or [string]::IsNullOrWhiteSpace($props.ProxyServer)) {
            return $null
        }
        $server = [string]$props.ProxyServer
        if ($server -match '=') {
            $parts = $server -split ';'
            $httpPart = $parts | Where-Object { $_ -match '^http=' } | Select-Object -First 1
            if (-not $httpPart) {
                $httpPart = $parts | Where-Object { $_ -match '^https=' } | Select-Object -First 1
            }
            if ($httpPart) {
                $server = ($httpPart -split '=', 2)[1]
            } else {
                return $null
            }
        }
        return (Normalize-ProxyEntry -Raw $server)
    } catch {
        return $null
    }
}

function Find-AntigravityExe {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\Antigravity.exe'),
        (Join-Path $env:ProgramFiles 'Antigravity\Antigravity.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Antigravity\Antigravity.exe')
    )
    foreach ($p in $candidates) {
        if (-not [string]::IsNullOrWhiteSpace($p) -and (Test-Path -LiteralPath $p -PathType Leaf)) {
            return $p
        }
    }

    $startMenuLnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Antigravity.lnk'
    if (Test-Path -LiteralPath $startMenuLnk -PathType Leaf) {
        try {
            $wsh = New-Object -ComObject WScript.Shell
            $target = $wsh.CreateShortcut($startMenuLnk).TargetPath
            if (-not [string]::IsNullOrWhiteSpace($target) -and (Test-Path -LiteralPath $target -PathType Leaf)) {
                return $target
            }
        } catch {
        }
    }
    return $null
}

Clear-Host
Write-Host '============================================================' -ForegroundColor Cyan
Write-Host '         Antigravity China Launcher - Windows 安装向导' -ForegroundColor Cyan
Write-Host '============================================================' -ForegroundColor Cyan
Write-Host '本工具只为 Antigravity 进程临时注入代理，不修改系统全局网络。' -ForegroundColor Gray
Write-Host ''

# Step 1: Auto-detect local HTTP proxy
Write-Host '[1/3] 正在检测本地代理端口...' -ForegroundColor Yellow

$candidates = New-Object System.Collections.Generic.List[PSObject]
$seenUrls = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)

$sysProxy = Get-SystemProxyCandidate
if ($sysProxy) {
    if ($seenUrls.Add($sysProxy)) {
        $candidates.Add([PSCustomObject]@{ Url = $sysProxy; Label = 'Windows 当前系统代理' })
    }
}

$commonPorts = @(
    @{ Port = 7897; Label = 'Clash Verge / Mihomo 常见端口' },
    @{ Port = 7890; Label = 'Clash 常见端口' },
    @{ Port = 10808; Label = 'v2rayN Mixed/HTTP 常见端口' },
    @{ Port = 10809; Label = 'v2rayN HTTP 常见端口' },
    @{ Port = 1081; Label = '本地代理常见端口 (1081)' },
    @{ Port = 20171; Label = 'v2rayA 常见端口' },
    @{ Port = 1080; Label = '本地代理常见端口 (1080)' }
)

foreach ($item in $commonPorts) {
    if (Test-TcpPort -TargetHost '127.0.0.1' -Port $item.Port -TimeoutMs 200) {
        $url = "http://127.0.0.1:$($item.Port)"
        if ($seenUrls.Add($url)) {
            $candidates.Add([PSCustomObject]@{ Url = $url; Label = $item.Label })
        }
    }
}

$defaultProxyUrl = 'http://127.0.0.1:7897'
if ($candidates.Count -gt 0) {
    Write-Host '检测到以下可用代理地址：' -ForegroundColor Green
    for ($i = 0; $i -lt $candidates.Count; $i++) {
        $idx = $i + 1
        Write-Host ("  [{0}] {1}  ({2})" -f $idx, $candidates[$i].Url, $candidates[$i].Label)
    }
    $defaultProxyUrl = $candidates[0].Url
} else {
    Write-Host '未自动检测到正在运行的代理端口（请确认 Clash / v2rayN 等已开启）。' -ForegroundColor DarkYellow
    Write-Host "将使用默认地址：$defaultProxyUrl（你也可以直接输入自己的端口）" -ForegroundColor DarkYellow
}

Write-Host ''
while ($true) {
    $promptText = "直接按回车使用 [$defaultProxyUrl]，或输入序号 / 端口号(如 7890) / 完整地址"
    $inputVal = Read-Host $promptText
    if ([string]::IsNullOrWhiteSpace($inputVal)) {
        $selectedProxyUrl = $defaultProxyUrl
        break
    }

    $trimmed = $inputVal.Trim()
    if ($candidates.Count -gt 0 -and $trimmed -match '^\d+$') {
        $num = [int]$trimmed
        if ($num -ge 1 -and $num -le $candidates.Count) {
            $selectedProxyUrl = $candidates[$num - 1].Url
            break
        }
    }

    $normalized = Normalize-ProxyEntry -Raw $trimmed
    if (-not $normalized) {
        Write-Host '输入无效，请重试。' -ForegroundColor Red
        continue
    }

    if ($normalized -match '^socks5?://') {
        Write-Host '警告：推荐使用 HTTP/Mixed 代理端口（http://），纯 socks5:// 可能导致部分组件不识别。' -ForegroundColor DarkYellow
        $confirmSocks = Read-Host '仍要使用此 socks 地址吗？输入 y 确认，其他键重新输入'
        if ($confirmSocks -notin @('y', 'Y')) {
            continue
        }
    }

    try {
        $uri = [Uri]$normalized
        if (-not $uri.Host -or $uri.Port -le 0) {
            Write-Host '代理地址格式不完整，请包含主机和端口（例如 http://127.0.0.1:7897）。' -ForegroundColor Red
            continue
        }
        $selectedProxyUrl = $normalized
        break
    } catch {
        Write-Host '代理地址格式无效，请重新输入。' -ForegroundColor Red
    }
}

Write-Host "已选择代理地址：$selectedProxyUrl" -ForegroundColor Green
Write-Host ''

# Step 2: Locate Antigravity
Write-Host '[2/3] 正在查找 Google Antigravity 安装位置...' -ForegroundColor Yellow
$antigravityExe = Find-AntigravityExe
if ($antigravityExe) {
    Write-Host "已找到：$antigravityExe" -ForegroundColor Green
} else {
    Write-Host '未在默认安装目录找到 Antigravity.exe。' -ForegroundColor DarkYellow
    while ($true) {
        $customPath = Read-Host '请将 Antigravity.exe 拖入此窗口后按回车（或直接按回车跳过，稍后启动时再检测）'
        if ([string]::IsNullOrWhiteSpace($customPath)) {
            $antigravityExe = ''
            break
        }
        $cleanPath = $customPath.Trim().Trim('"').Trim("'")
        if (Test-Path -LiteralPath $cleanPath -PathType Leaf) {
            $antigravityExe = $cleanPath
            Write-Host "已确认：$antigravityExe" -ForegroundColor Green
            break
        }
        Write-Host "找不到文件：$cleanPath，请重新拖入或直接按回车跳过。" -ForegroundColor Red
    }
}
Write-Host ''

# Step 3: Save config & create/update Desktop shortcut
Write-Host '[3/3] 正在保存配置并生成桌面快捷方式...' -ForegroundColor Yellow

$configObj = [ordered]@{
    proxyUrl        = $selectedProxyUrl
    noProxy         = 'localhost,127.0.0.1,::1'
    antigravityPath = if ($antigravityExe) { $antigravityExe } else { '' }
}
$jsonText = $configObj | ConvertTo-Json -Depth 3
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($configPath, $jsonText + "`r`n", $utf8NoBom)

$desktopPath = [Environment]::GetFolderPath('Desktop')
$shortcutPath = Join-Path $desktopPath 'Antigravity (Proxy).lnk'

$wshShell = New-Object -ComObject WScript.Shell
$shortcut = $wshShell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
$shortcut.Arguments = "//B //NoLogo `"$launchVbs`""
$shortcut.WorkingDirectory = $windowsRoot
$shortcut.Description = '使用本地 HTTP 代理启动 Google Antigravity'
if ($antigravityExe -and (Test-Path -LiteralPath $antigravityExe -PathType Leaf)) {
    $shortcut.IconLocation = "$antigravityExe,0"
}
$shortcut.Save()

Write-Host ''
Write-Host '安装完成！' -ForegroundColor Green
Write-Host "  配置文件：$configPath"
Write-Host "  桌面图标：$shortcutPath"
Write-Host ''

$launchNow = Read-Host '是否立即通过代理启动 Antigravity？[Y/n] (默认 Y)'
if ([string]::IsNullOrWhiteSpace($launchNow) -or $launchNow.Trim() -in @('y', 'Y', 'yes', 'YES')) {
    Start-Process -FilePath (Join-Path $env:WINDIR 'System32\wscript.exe') -ArgumentList "//B //NoLogo `"$launchVbs`"" -WorkingDirectory $windowsRoot
}
