#Requires -Version 5.1
Add-Type -AssemblyName System.Windows.Forms
$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$xinputSrc = Join-Path $root "game_files\xinput1_4.dll"
$hostDll = Join-Path $root "AzurLuaHost.0.2.2.dll"
$logsDir = Join-Path $root "logs"

# 0. Pre-flight: warn if running inside QQ FileRecv / Temp
if ($root -match 'FileRecv|\\Temp\\|\\Tmp\\|Tencent Files') {
    Write-Host "============================================================" -ForegroundColor Yellow
    Write-Host "警告：检测到当前目录位于 QQ 接收目录或临时目录：" -ForegroundColor Yellow
    Write-Host "  $root" -ForegroundColor Yellow
    Write-Host "该路径极易被杀毒软件静默隔离 DLL。强烈建议先将整个文件夹" -ForegroundColor Yellow
    Write-Host "移动到 D:\AzurLuaModLoader 等普通目录后再运行安装。" -ForegroundColor Yellow
    Write-Host "============================================================" -ForegroundColor Yellow
    $ans = Read-Host "仍要继续安装请输入 Y，否则直接回车退出"
    if ($ans -ine 'Y') { exit 0 }
}

# Unblock downloaded binaries (remove NTFS Zone.Identifier)
Get-ChildItem -Path $root -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -in '.dll', '.exe', '.ps1', '.bat' } |
    ForEach-Object { Unblock-File -LiteralPath $_.FullName -ErrorAction SilentlyContinue }

if (-not (Test-Path -LiteralPath $xinputSrc)) {
    Write-Host "错误：缺少 game_files\xinput1_4.dll，可能被杀毒软件拦截，请添加排除项后重新解压。" -ForegroundColor Red
    pause
    exit 1
}
if (-not (Test-Path -LiteralPath $hostDll)) {
    Write-Host "错误：缺少 AzurLuaHost.0.2.2.dll！" -ForegroundColor Red
    Write-Host "该文件大概率被 Windows Defender 或杀毒软件静默隔离了。" -ForegroundColor Yellow
    Write-Host "请先将本目录加入杀软排除项，再从压缩包重新解压。" -ForegroundColor Yellow
    pause
    exit 1
}

# Check if game is currently running
$running = Get-Process -Name 'AzurPromiliaJP', 'AzurPromilia' -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "错误：检测到游戏正在运行（PID: $(($running.Id) -join ', ')），请先彻底退出游戏后再安装！" -ForegroundColor Red
    pause
    exit 1
}

if (-not (Test-Path -LiteralPath $logsDir)) { New-Item -ItemType Directory -Path $logsDir | Out-Null }

$dlg = New-Object System.Windows.Forms.OpenFileDialog
$dlg.Title = "请选择日服/国服游戏主程序（例如 AzurPromiliaJP.exe 或 AzurPromilia.exe）"
$dlg.Filter = "游戏主程序 (*.exe)|*.exe"
$dlg.FileName = "AzurPromiliaJP.exe"

if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
    Write-Host "已取消安装。" -ForegroundColor Yellow
    exit 0
}

$gameExe = $dlg.FileName
$gameDir = Split-Path -Parent $gameExe
$gameAsm = Join-Path $gameDir "GameAssembly.dll"

if (-not (Test-Path -LiteralPath $gameAsm)) {
    Write-Host "警告：所选目录中未找到 GameAssembly.dll，可能选成了启动器而不是游戏本体！" -ForegroundColor Red
    Write-Host "请选择包含 GameAssembly.dll 的目录中的 AzurPromiliaJP.exe。" -ForegroundColor Yellow
    pause
    exit 1
}

# 1. Deploy dual XInput proxies (xinput1_3.dll for JP/DX9 + xinput1_4.dll for CN/Win11)
#    AzurLuaHost.0.2.2.dll has an atomic re-entrancy guard, so having both is safe.
Copy-Item -LiteralPath $xinputSrc -Destination (Join-Path $gameDir "xinput1_4.dll") -Force
Copy-Item -LiteralPath $xinputSrc -Destination (Join-Path $gameDir "xinput1_3.dll") -Force
Unblock-File -LiteralPath (Join-Path $gameDir "xinput1_4.dll") -ErrorAction SilentlyContinue
Unblock-File -LiteralPath (Join-Path $gameDir "xinput1_3.dll") -ErrorAction SilentlyContinue

# 2. Write UTF-16 LE azurlua-bootstrap.ini (avoids UTF-8 BOM issues with GetPrivateProfileStringW)
$iniContent = "[Loader]`r`nEnabled=1`r`nGame=$gameExe`r`nLibrary=$hostDll`r`nLogDirectory=$logsDir`r`nDelayMs=0`r`n"
[System.IO.File]::WriteAllText((Join-Path $gameDir "azurlua-bootstrap.ini"), $iniContent, [System.Text.Encoding]::Unicode)

# 3. Auto-detect sibling official launcher (JP / CN)
$launcherPath = ""
$parentDir = Split-Path -Parent $gameDir
$launcherCandidates = @(
    (Join-Path $parentDir "AZUPRO_JP_Gamelauncher\AZUPRO_JP_Gamelauncher.exe"),
    (Join-Path $parentDir "launcher.exe"),
    (Join-Path $gameDir "launcher.exe")
)
foreach ($cand in $launcherCandidates) {
    if ($cand -and (Test-Path -LiteralPath $cand)) {
        $launcherPath = $cand
        break
    }
}

# 4. Write clean settings.json (preserve existing Enabled map if present)
$enabledMap = @{
    "kibo.hudrange" = $true
    "world.radar.beta" = $false
}
$settingsFile = Join-Path $root "settings.json"
if (Test-Path -LiteralPath $settingsFile) {
    try {
        $old = Get-Content -LiteralPath $settingsFile -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($old.Enabled) {
            $tmpMap = @{}
            foreach ($p in $old.Enabled.PSObject.Properties) { $tmpMap[$p.Name] = [bool]$p.Value }
            if ($tmpMap.Count -gt 0) { $enabledMap = $tmpMap }
        }
    } catch {}
}

$settingsObj = @{
    Game = $gameExe
    Launcher = $launcherPath
    RuntimeLibrary = "AzurLuaHost.0.2.2.dll"
    Enabled = $enabledMap
    ManagerHotkey = @{
        key = 45
        control = $false
        alt = $false
        shift = $false
    }
    ManagerHotkeyEnabled = $true
}
$settingsJson = $settingsObj | ConvertTo-Json -Depth 4
[System.IO.File]::WriteAllText($settingsFile, $settingsJson, (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "=== 安装成功（日服/多服双代理版）！ ===" -ForegroundColor Green
Write-Host "目标游戏:   $gameExe"
if ($launcherPath) { Write-Host "官方启动器: $launcherPath" }
Write-Host "已写入:     $(Join-Path $gameDir 'xinput1_3.dll')"
Write-Host "已写入:     $(Join-Path $gameDir 'xinput1_4.dll')"
Write-Host "已写入:     $(Join-Path $gameDir 'azurlua-bootstrap.ini')"
Write-Host ""
Write-Host "接下来直接从日服官方启动器正常启动游戏即可生效（不要使用外部注入器）。" -ForegroundColor Cyan
Write-Host "也可双击 AzurLuaModManager.exe 开关/配置 Mod（游戏内按 Insert 呼出）。" -ForegroundColor Cyan
pause
