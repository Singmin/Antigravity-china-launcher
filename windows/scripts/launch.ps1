[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms

function Show-MessageBox {
    param(
        [string]$Text,
        [string]$Title = 'Antigravity China Launcher',
        [System.Windows.Forms.MessageBoxButtons]$Buttons = [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]$Icon = [System.Windows.Forms.MessageBoxIcon]::Information
    )
    return [System.Windows.Forms.MessageBox]::Show($Text, $Title, $Buttons, $Icon)
}

function Test-ProxyReachable {
    param(
        [string]$ProxyUrl,
        [int]$TimeoutMs = 600
    )
    $client = $null
    try {
        $uri = [Uri]$ProxyUrl
        if (-not $uri.Host -or $uri.Port -le 0) {
            return $false
        }
        $client = New-Object System.Net.Sockets.TcpClient
        $iar = $client.BeginConnect($uri.Host, $uri.Port, $null, $null)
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

$windowsRoot = Split-Path -Parent $PSScriptRoot
$configPath = Join-Path $windowsRoot 'config.json'

if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    Show-MessageBox -Text "未找到配置文件，请先双击运行项目文件夹里的「双击安装.bat」完成一次配置。" -Icon ([System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
    exit 1
}

try {
    $configRaw = [System.IO.File]::ReadAllText($configPath, [System.Text.Encoding]::UTF8)
    $config = $configRaw | ConvertFrom-Json
} catch {
    Show-MessageBox -Text "配置文件读取失败（config.json 格式有误）。请重新运行「双击安装.bat」修复配置。" -Icon ([System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    exit 1
}

$proxyUrl = [string]$config.proxyUrl
$noProxy = [string]$config.noProxy
if ([string]::IsNullOrWhiteSpace($noProxy)) {
    $noProxy = 'localhost,127.0.0.1,::1'
}

if ([string]::IsNullOrWhiteSpace($proxyUrl)) {
    Show-MessageBox -Text "代理地址为空，请重新运行「双击安装.bat」设置本地代理端口。" -Icon ([System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
    exit 1
}

if (-not (Test-ProxyReachable -ProxyUrl $proxyUrl -TimeoutMs 600)) {
    $msg = "未检测到本地代理正在运行：$proxyUrl`r`n`r`n请先打开你的代理软件（如 Clash / v2rayN），或重新运行「双击安装.bat」更新端口。`r`n`r`n是否仍要继续启动 Antigravity？"
    $choice = Show-MessageBox -Text $msg -Buttons ([System.Windows.Forms.MessageBoxButtons]::YesNo) -Icon ([System.Windows.Forms.MessageBoxIcon]::Warning)
    if ($choice -ne [System.Windows.Forms.DialogResult]::Yes) {
        exit 0
    }
}

$configuredPath = [string]$config.antigravityPath
$officialShortcut = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Antigravity.lnk'
$defaultExe = Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\Antigravity.exe'

$targetToLaunch = $null
$workingDir = $null

if (-not [string]::IsNullOrWhiteSpace($configuredPath) -and (Test-Path -LiteralPath $configuredPath -PathType Leaf)) {
    if ($configuredPath -eq $defaultExe -and (Test-Path -LiteralPath $officialShortcut -PathType Leaf)) {
        $targetToLaunch = $officialShortcut
        $workingDir = Split-Path -Parent $defaultExe
    } else {
        $targetToLaunch = $configuredPath
        $workingDir = Split-Path -Parent $configuredPath
    }
} else {
    $fallbacks = @(
        $defaultExe,
        (Join-Path $env:ProgramFiles 'Antigravity\Antigravity.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Antigravity\Antigravity.exe')
    )
    foreach ($candidate in $fallbacks) {
        if (-not [string]::IsNullOrWhiteSpace($candidate) -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            if ($candidate -eq $defaultExe -and (Test-Path -LiteralPath $officialShortcut -PathType Leaf)) {
                $targetToLaunch = $officialShortcut
            } else {
                $targetToLaunch = $candidate
            }
            $workingDir = Split-Path -Parent $candidate
            break
        }
    }
    if (-not $targetToLaunch -and (Test-Path -LiteralPath $officialShortcut -PathType Leaf)) {
        $targetToLaunch = $officialShortcut
        $workingDir = Split-Path -Parent $officialShortcut
    }
}

if (-not $targetToLaunch) {
    Show-MessageBox -Text "未找到 Google Antigravity 程序。请先安装 Antigravity，或重新运行「双击安装.bat」手动指定 Antigravity.exe 路径。" -Icon ([System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    exit 1
}

# Process-scoped environment variables only (never persisted to User/System env).
$env:HTTP_PROXY = $proxyUrl
$env:HTTPS_PROXY = $proxyUrl
$env:http_proxy = $proxyUrl
$env:https_proxy = $proxyUrl
$env:NO_PROXY = $noProxy
$env:no_proxy = $noProxy

Start-Process -FilePath $targetToLaunch -WorkingDirectory $workingDir
