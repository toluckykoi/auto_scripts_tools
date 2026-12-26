#!/usr/bin/env pwsh
# @Author      ：幸运锦鲤
# @Time        : 2026-11-08 10:00:00
# @version     : powershell
# @Update time : 2026-11-08
# @Description : GO 程序安装脚本 - 使用官方二进制包安装（Windows 版，对应 Linux 下 go_install.sh）

# 加载公共多语言支持库 Common_Lib/i18n.ps1
$__i18nDir = $PSScriptRoot
while ($__i18nDir -and -not (Test-Path (Join-Path $__i18nDir "Common_Lib\i18n.ps1"))) {
    $__i18nDir = Split-Path $__i18nDir -Parent
}
if (-not $__i18nDir) {
    Write-Host "[X] 找不到公共库 Common_Lib/i18n.ps1，请确认仓库文件完整。" -ForegroundColor Red
    exit 1
}
. (Join-Path $__i18nDir "Common_Lib\i18n.ps1")
Remove-Variable __i18nDir -ErrorAction SilentlyContinue


<#
.SYNOPSIS
    在 Windows 上使用官方二进制包安装 Go 语言

.DESCRIPTION
    本脚本为 Linux_auto_scripts/Linux_software_install/go_install.sh 的 Windows 版本。
    自动检测系统架构，从 go.dev 官方源下载对应 Windows zip 包并安装，
    完成后配置 GOROOT / PATH 环境变量、可选的 GOPROXY 国内加速、Go 工作空间等。

    * 默认需要管理员权限（安装到 %ProgramFiles%\Go 并配置系统环境变量）
    * 使用 -UserScope 可在普通用户权限下安装到当前用户目录

.PARAMETER Version
    要安装的 Go 版本号，如 1.22.5，默认为 1.23.0

.PARAMETER InstallDir
    Go 的安装目录（GOROOT），默认 %ProgramFiles%\Go（-UserScope 时默认 %LOCALAPPDATA%\Programs\Go）

.PARAMETER UserScope
    以当前用户身份安装（无需管理员），仅配置当前用户的环境变量

.PARAMETER NoProxy
    不配置 GOPROXY（默认配置为 goproxy.cn 中国大陆加速代理）

.PARAMETER Workspace
    创建 Go 工作空间目录 %USERPROFILE%\go\bin（默认不创建）

.PARAMETER NoWorkspace
    显式禁用工作空间创建（与 -Workspace 同时出现时以此为准）

.PARAMETER DryRun
    仅预览将要执行的操作，不实际执行

.PARAMETER Help
    显示帮助信息

.EXAMPLE
    .\go_install.ps1                              # 导装默认版本
    .\go_install.ps1 -Version 1.22.5              # 安装指定版本
    .\go_install.ps1 -Workspace                   # 安装并创建工作空间
    .\go_install.ps1 -NoProxy                     # 不配置代理
    .\go_install.ps1 -UserScope                   # 普通用户安装到用户目录
    .\go_install.ps1 -DryRun                      # 预览安装步骤

.NOTES
    需要 Windows 10 / Windows 11 及以上系统，PowerShell 5.1 及以上版本
#>

[CmdletBinding()]
param(
    [string]$Version    = $null,
    [string]$InstallDir = $null,
    [switch]$UserScope,
    [switch]$NoProxy,
    [switch]$Workspace,
    [switch]$NoWorkspace,
    [switch]$DryRun,
    [switch]$Help
)

# ============================================================
# 默认配置
# ============================================================
$script:DefaultVersion  = '1.23.0'
$script:GoVersion       = if ($Version) { $Version } else { $script:DefaultVersion }
$script:ConfigProxy     = -not $NoProxy
$script:CreateWorkspace = $false
if ($Workspace)   { $script:CreateWorkspace = $true }
if ($NoWorkspace) { $script:CreateWorkspace = $false }
$script:TempDir         = Join-Path ([System.IO.Path]::GetTempPath()) "go_install_$PID"
# 未指定版本时，自动获取最新稳定版
$script:AutoLatest      = -not [bool]$Version

# 安装目录（GOROOT）默认值
if (-not $InstallDir) {
    if ($UserScope) {
        $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\Go'
    } else {
        $InstallDir = Join-Path $env:ProgramFiles 'Go'
    }
}
$script:GoRoot = $InstallDir

# 检测到的架构（amd64 / arm64 / 386）
$script:GoArch = 'unknown'

# ============================================================
# 日志函数
# ============================================================
function Write-Info    { Write-Host "[INFO]    $args" -ForegroundColor Blue }
function Write-Success { Write-Host "[SUCCESS] $args" -ForegroundColor Green }
function Write-Warn    { Write-Host "[WARN]    $args" -ForegroundColor Yellow }
function Write-Err     { Write-Host "[ERROR]   $args" -ForegroundColor Red }

# ============================================================
# 显示帮助信息
# ============================================================
function Show-Help {
    $name = Split-Path -Leaf $PSCommandPath
    $zhText = @"
用法: .\$name [-Version <版本号>] [选项]

选项:
    -Version <版本>        指定 Go 版本 (默认: 自动获取最新稳定版)
    -InstallDir <路径>     指定安装目录 (默认: %ProgramFiles%\Go)
    -UserScope             以当前用户身份安装（无需管理员，仅配置用户环境变量）
    -NoProxy               不配置 GOPROXY (默认配置为中国大陆代理 goproxy.cn)
    -Workspace             创建 Go 工作空间目录 %USERPROFILE%\go\bin (默认不创建)
    -NoWorkspace           显式禁用工作空间创建
    -DryRun                仅显示将要执行的操作，不实际执行
    -Help                  显示此帮助信息

示例:
    .\$name                               # 自动获取并安装最新稳定版（不创建工作空间）
    .\$name -Version 1.22.5               # 安装指定版本
    .\$name -Workspace                    # 安装并创建工作空间
    .\$name -NoProxy                      # 不配置代理
    .\$name -UserScope                    # 非管理员用户安装
    .\$name -DryRun                       # 预览安装步骤

说明:
    - 仅添加 $GoRoot\bin 和 %USERPROFILE%\go\bin 到 PATH
    - 不设置 GOPATH (Go 1.11+ 使用模块模式，无需 GOPATH，默认 %USERPROFILE%\go)
    - 工作空间仅创建 %USERPROFILE%\go\bin 目录用于存放编译产物
"@
    $enText = @"
Usage: .\$name [-Version <version>] [options]

Options:
    -Version <ver>         Go version to install (default: latest stable)
    -InstallDir <path>     Installation directory (default: %ProgramFiles%\Go)
    -UserScope             Install for current user (no admin; user env vars only)
    -NoProxy               Do not configure GOPROXY (default: goproxy.cn for China mainland)
    -Workspace             Create Go workspace directory %USERPROFILE%\go\bin (default: no)
    -NoWorkspace           Explicitly disable workspace creation
    -DryRun                Preview actions without executing them
    -Help                  Show this help message

Examples:
    .\$name                               # Install latest stable automatically (no workspace)
    .\$name -Version 1.22.5               # Install a specific version
    .\$name -Workspace                    # Install and create workspace
    .\$name -NoProxy                      # Do not configure proxy
    .\$name -UserScope                    # Install as non-admin user
    .\$name -DryRun                       # Preview installation steps

Notes:
    - Only $GoRoot\bin and %USERPROFILE%\go\bin are added to PATH
    - GOPATH is not set (Go 1.11+ uses module mode; default %USERPROFILE%\go)
    - Workspace only creates %USERPROFILE%\go\bin for build outputs
"@
    Write-Host (T $zhText $enText)
}

# ============================================================
# 基础工具函数
# ============================================================
# 检测是否管理员权限
function Test-AdminUser {
    $identity = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    return $identity.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# 架构检测
function Get-GoArch {
    $arch = $env:PROCESSOR_ARCHITECTURE
    if ($env:PROCESSOR_ARCHITEW6432) { $arch = $env:PROCESSOR_ARCHITEW6432 }
    switch ($arch) {
        'AMD64' { return 'amd64' }
        'ARM64' { return 'arm64' }
        'x86'   { return '386' }
        default { throw (T "不支持的架构: $arch" "Unsupported architecture: $arch") }
    }
}

# 获取官方最新稳定版版本号
function Get-LatestGoVersion {
    Write-Info (T "正在查询 Go 官方最新稳定版..." "Querying the latest official Go stable release...")
    # 官方来源：https://go.dev/VERSION?m=text  返回类似: go1.24.2
    $latestUrl = 'https://go.dev/VERSION?m=text'
    try {
        $ProgressPreference = 'SilentlyContinue'
        $response = Invoke-WebRequest -Uri $latestUrl -UseBasicParsing -TimeoutSec 15
        $ProgressPreference = 'Continue'
        if ($response -and $response.Content) {
            # 官方直接返回最新版本号字符串，去掉前导 go
            $latest = ($response.Content -split "`n")[0].Trim() -replace '^go', ''
            if ($latest -match '^\d+\.\d+(\.\d+)?$') {
                Write-Success (T "获取到最新稳定版: go$latest" "Latest stable release: go$latest")
                return $latest
            }
            Write-Warn (T "解析最新版本失败: '$latest'，使用兜底版本" "Failed to parse latest version: '$latest'; using fallback version")
        }
    } catch {
        Write-Warn (T "查询官方最新版本失败: $($_.Exception.Message)" "Failed to query the latest official version: $($_.Exception.Message)")
        # 尝试中国大陆镜像源
        try {
            Write-Info (T "尝试从中国大陆镜像源查询: https://golang.google.cn/VERSION?m=text" "Trying China mainland mirror: https://golang.google.cn/VERSION?m=text")
            $ProgressPreference = 'SilentlyContinue'
            $response = Invoke-WebRequest -Uri 'https://golang.google.cn/VERSION?m=text' -UseBasicParsing -TimeoutSec 15
            $ProgressPreference = 'Continue'
            $latest = ($response.Content -split "`n")[0].Trim() -replace '^go', ''
            if ($latest -match '^\d+\.\d+(\.\d+)?$') {
                Write-Success (T "获取到最新稳定版: go$latest" "Latest stable release: go$latest")
                return $latest
            }
        } catch {
            Write-Warn (T "中国大陆镜像查询也失败: $($_.Exception.Message)" "China mainland mirror query also failed: $($_.Exception.Message)")
        }
    }
    Write-Warn (T "无法获取最新版本，使用默认版本 $($script:DefaultVersion) 安装" "Unable to get latest version; installing default version $($script:DefaultVersion)")
    return $script:DefaultVersion
}

# ============================================================
# 预检查
# ============================================================
function Preflight-Check {
    Write-Info (T "开始预检查..." "Starting preflight check...")

    # PowerShell 版本检查（需要 5.1 及以上）
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        Write-Err (T "PowerShell 版本过低，请使用 5.1 及以上版本" "PowerShell version is too old; please use 5.1 or later")
        exit 1
    }

    # 未指定版本时，自动查询最新稳定版
    if ($script:AutoLatest) {
        $script:GoVersion = Get-LatestGoVersion
    }

    # 版本号格式校验
    if ($script:GoVersion -notmatch '^\d+\.\d+(\.\d+)?$') {
        Write-Err (T "版本号格式错误: $($script:GoVersion)，应为形如 1.23.0" "Invalid version format: $($script:GoVersion); expected something like 1.23.0")
        exit 1
    }

    # 权限检查（dry-run 模式跳过，UserScope 无需管理员）
    if (-not $DryRun) {
        if (-not (Test-AdminUser)) {
            if ($UserScope) {
                Write-Warn (T "以普通用户模式安装到 $($script:GoRoot)，仅配置当前用户环境变量" "Installing as regular user to $($script:GoRoot); only current-user environment variables will be configured")
            } else {
                Write-Err (T "需要管理员权限来安装到 $($script:GoRoot)" "Administrator privileges are required to install to $($script:GoRoot)")
                Write-Info (T "请右键以管理员身份运行 PowerShell，或使用 -UserScope 参数以普通用户安装" "Right-click and run PowerShell as Administrator, or use -UserScope to install as a regular user")
                exit 1
            }
        }
    }

    # 检查是否已安装 (dry-run 模式仅提示，不询问)
    $goExePath = Join-Path $script:GoRoot 'bin\go.exe'
    $script:OldGoRoot = $null          # 旧版本根目录 (位于其他位置时需要自动清理)
    $foundGo   = $null
    # 1. 优先在目标安装目录检测
    if (Test-Path $goExePath) {
        $foundGo = $goExePath
    }
    # 2. 目标目录未检出时，再检查 PATH 中是否已有 go
    if (-not $foundGo) {
        $cmd = Get-Command 'go' -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source -and (Test-Path $cmd.Source)) { $foundGo = $cmd.Source }
    }

    if ($foundGo) {
        $currentVer = (& $foundGo version 2>$null | Select-Object -First 1)
        $currentVer = ([regex]::Match($currentVer, 'go\d+\.\d+(\.\d+)?').Value) -replace '^go', ''
        if ($currentVer) {
            $sameVersion = ($currentVer -eq $script:GoVersion)
            $inTarget    = ([IO.Path]::GetFullPath($foundGo) -ieq [IO.Path]::GetFullPath($goExePath))
            Write-Warn (T "检测到已安装的 Go: v$currentVer ($foundGo)" "Existing Go detected: v$currentVer ($foundGo)")

            if ($DryRun) {
                if ($sameVersion) {
                    Write-Warn (T "[DRY-RUN] 版本相同，本将清理旧安装并重新安装" "[DRY-RUN] Same version; would clean the old installation and reinstall")
                } else {
                    Write-Warn (T "[DRY-RUN] 检测到旧版本，本将清理旧版本并安装新版本" "[DRY-RUN] Old version detected; would remove it and install the new version")
                }
                if (-not $inTarget) {
                    Write-Warn (T "[DRY-RUN] 注意: 旧版本位于其他目录，安装后将自动删除旧版本目录并清理 PATH 配置" "[DRY-RUN] Note: old version is in another directory; after installation it will be removed and its PATH entry cleaned")
                }
            } else {
                if ($sameVersion) {
                    $answer = Read-Host (T "已安装相同版本，是否重新安装? [y/N]" "Same version already installed; reinstall? [y/N]")
                } else {
                    $answer = Read-Host (T "已安装不同版本，是否清理并重新安装? [y/N]" "A different version is installed; remove it and reinstall? [y/N]")
                }
                if ($answer -notmatch '^[Yy]$') {
                    Write-Info (T "取消安装" "Installation cancelled")
                    exit 0
                }
                # 旧版本不在目标目录时，记录其根目录，安装时自动删除并清理 PATH
                if (-not $inTarget) {
                    $script:OldGoRoot = Split-Path (Split-Path $foundGo -Parent) -Parent
                    Write-Warn (T "将自动删除旧版本目录: $($script:OldGoRoot) 并清理其 PATH 配置" "Old version directory will be removed automatically: $($script:OldGoRoot), and its PATH entries cleaned")
                }
            }
        }
    }

    Write-Success (T "预检查通过" "Preflight check passed")
}

# ============================================================
# 显示安装计划
# ============================================================
function Show-Plan {
    $__modeText = if ($UserScope) { T '当前用户 (UserScope)' 'Current user (UserScope)' } else { T '系统级 (需管理员)' 'System-wide (admin required)' }
    $zhText = @"
========================================
Go 安装计划
========================================
版本:          go$($script:GoVersion)
架构:          $($script:GoArch)
安装目录:      $($script:GoRoot)
安装方式:      $__modeText
配置代理:      $($script:ConfigProxy)
创建工作空间:  $($script:CreateWorkspace)
模拟运行:      $DryRun
========================================
"@
    $enText = @"
========================================
Go Installation Plan
========================================
Version:       go$($script:GoVersion)
Architecture:  $($script:GoArch)
Install dir:   $($script:GoRoot)
Install mode:  $__modeText
Configure proxy: $($script:ConfigProxy)
Create workspace: $($script:CreateWorkspace)
Dry run:       $DryRun
========================================
"@
    Write-Host (T $zhText $enText)
}

# ============================================================
# 下载 Go 安装包
# ============================================================
function Invoke-DownloadGo {
    $zipName = "go$($script:GoVersion).windows-$($script:GoArch).zip"
    $url     = "https://go.dev/dl/$zipName"
    $zipPath = Join-Path $script:TempDir $zipName
    $downloadUrl = $url

    Write-Info (T "下载 Go $($script:GoVersion) ($($script:GoArch))..." "Downloading Go $($script:GoVersion) ($($script:GoArch))...")

    if ($DryRun) {
        Write-Host (T "[DRY-RUN] 下载: $zipPath <- $downloadUrl" "[DRY-RUN] Download: $zipPath <- $downloadUrl") -ForegroundColor Yellow
        $script:GoZipPath = $zipPath
        return
    }

    # 先尝试中国大陆镜像，失败后回退官方源
    Write-Info (T "下载地址: $downloadUrl" "Download URL: $downloadUrl")
    try {
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath -UseBasicParsing
        $ProgressPreference = 'Continue'
    } catch {
        Write-Err (T "下载失败，请检查版本号和网络连接" "Download failed; please check the version and network connection")
        Write-Info (T "可用版本请访问: https://go.dev/dl/" "Available versions: https://go.dev/dl/")
        exit 1
    }

    # 验证文件完整性
    if ((Get-Item $zipPath).Length -le 0) {
        Write-Err (T "下载的文件为空" "Downloaded file is empty")
        exit 1
    }

    $script:GoZipPath = $zipPath
    Write-Success (T "下载完成: $zipName" "Download complete: $zipName")
}

# ============================================================
# 安装 Go
# ============================================================
function Invoke-InstallGo {
    Write-Info (T "安装 Go 到 $($script:GoRoot) ..." "Installing Go to $($script:GoRoot) ...")
    $goExePath = Join-Path $script:GoRoot 'bin\go.exe'

    if ($DryRun) {
        Write-Host (T "[DRY-RUN] 解压 $($script:GoZipPath) 到 $($script:GoRoot)" "[DRY-RUN] Extract $($script:GoZipPath) to $($script:GoRoot)") -ForegroundColor Yellow
        Write-Host (T "[DRY-RUN] 验证: $goExePath" "[DRY-RUN] Verify: $goExePath") -ForegroundColor Yellow
        return
    }

    # 解压到临时目录
    $stageDir = Join-Path $script:TempDir 'extract'
    Expand-Archive -Path $script:GoZipPath -DestinationPath $stageDir -Force

    # 删除旧版本 (先退出可能占用文件的进程)
    if (Test-Path $script:GoRoot) {
        # 若目标目录正被 go 进程占用，先结束
        $oldGoExe = Join-Path $script:GoRoot 'bin\go.exe'
        if (Test-Path $oldGoExe) {
            try {
                Get-Process -Name 'go*' -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "*$($script:GoRoot)*" } | Stop-Process -Force -ErrorAction SilentlyContinue
            } catch {}
        }
        Write-Warn (T "删除旧版本目录: $($script:GoRoot)" "Removing old version directory: $($script:GoRoot)")
        Remove-Item $script:GoRoot -Recurse -Force -ErrorAction Continue
        if (Test-Path $script:GoRoot) {
            Write-Err (T "删除旧版本失败: $($script:GoRoot) 可能被进程占用，请关闭 Go 相关程序后重试" "Failed to remove old version: $($script:GoRoot) may be in use; close Go programs and try again")
            exit 1
        }
    }

    # 移动新版本到目标位置
    $parentDir = Split-Path $script:GoRoot -Parent
    if (-not (Test-Path $parentDir)) { New-Item -ItemType Directory -Path $parentDir -Force | Out-Null }
    Move-Item -Path (Join-Path $stageDir 'go') -Destination $script:GoRoot -Force

    # 验证安装
    if (-not (Test-Path $goExePath)) {
        Write-Err (T "安装失败: 未找到 $goExePath" "Installation failed: $goExePath not found")
        exit 1
    }

    Write-Success (T "Go 安装完成" "Go installation complete")
}

# ============================================================
# 配置环境变量
# ============================================================
function Set-GoEnvironment {
    Write-Info (T "配置环境变量..." "Configuring environment variables...")

    $goBinPath    = Join-Path $script:GoRoot 'bin'
    $userGoBin    = '%USERPROFILE%\go\bin'      # 用户工作空间 bin（字面量，避免硬编码用户目录）
    $machineTarget = [EnvironmentVariableTarget]::Machine
    $userTarget    = [EnvironmentVariableTarget]::User

    # 系统级安装：GOROOT + PATH 写入系统变量；普通用户安装：只写用户变量
    $targetScope = if ($UserScope) { $userTarget } else { $machineTarget }

    if ($DryRun) {
        Write-Host (T "[DRY-RUN] 设置环境变量 GOROOT = $($script:GoRoot) (目标: $(if ($UserScope) {'用户'} else {'系统'}))" "[DRY-RUN] Set environment variable GOROOT = $($script:GoRoot) (target: $(if ($UserScope) {'User'} else {'System'}))") -ForegroundColor Yellow
        Write-Host (T "[DRY-RUN] 追加 PATH: $goBinPath (目标同作用域)" "[DRY-RUN] Append PATH: $goBinPath (same target scope)") -ForegroundColor Yellow
        Write-Host (T "[DRY-RUN] 追加用户 PATH: $userGoBin (仅用户)" "[DRY-RUN] Append user PATH: $userGoBin (user only)") -ForegroundColor Yellow
        if ($script:OldGoRoot) {
            Write-Host (T "[DRY-RUN] 删除旧版本目录: $($script:OldGoRoot) 并清理其 PATH 残留" "[DRY-RUN] Remove old version directory: $($script:OldGoRoot) and clean its PATH entries") -ForegroundColor Yellow
        }
        return
    }

    # ── 清理位于其他目录的旧版本 (用户确认重装后) ──
    if ($script:OldGoRoot -and (Test-Path $script:OldGoRoot)) {
        $oldGoExe = Join-Path $script:OldGoRoot 'bin\go.exe'
        # 结束可能占用旧目录的 go 进程
        if (Test-Path $oldGoExe) {
            try {
                Get-Process -Name 'go*' -ErrorAction SilentlyContinue |
                    Where-Object { $_.Path -like "*$($script:OldGoRoot)*" } |
                    Stop-Process -Force -ErrorAction SilentlyContinue
            } catch {}
            # 清理旧版本 GOROOT 环境变量
            [Environment]::SetEnvironmentVariable('GOROOT', $null, $targetScope)
        }
        Write-Warn (T "删除旧版本目录: $($script:OldGoRoot)" "Removing old version directory: $($script:OldGoRoot)")
        Remove-Item $script:OldGoRoot -Recurse -Force -ErrorAction Continue
        if (Test-Path $script:OldGoRoot) {
            Write-Err (T "删除旧版本失败: $($script:OldGoRoot) 可能被进程占用，请关闭 Go 相关程序后重试" "Failed to remove old version: $($script:OldGoRoot) may be in use; close Go programs and try again")
            exit 1
        }
    }

    # ── 清理 PATH 中旧版本残留 (仅清理旧版本相关路径，不误删其他) ──
    # 需要从 PATH 中移除的路径: 旧版本根目录下的 bin 及旧 GOROOT 相关路径
    $removePaths = @()
    if ($script:OldGoRoot) {
        $removePaths += @(
            (Join-Path $script:OldGoRoot 'bin').TrimEnd('\'),
            $script:OldGoRoot.TrimEnd('\')
        )
    }
    foreach ($scope in @($machineTarget, $userTarget)) {
        if (-not $removePaths) { break }
        $pathValue = [Environment]::GetEnvironmentVariable('Path', $scope)
        if (-not $pathValue) { continue }
        $cleaned = @()
        $removed = @()
        foreach ($entry in ($pathValue -split ';')) {
            if ([string]::IsNullOrWhiteSpace($entry)) { continue }
            $e = $entry.Trim().TrimEnd('\')
            $isOld = $false
            foreach ($r in $removePaths) {
                if ($e -ieq $r.TrimEnd('\')) { $isOld = $true; break }
            }
            if ($isOld) { $removed += $entry } else { $cleaned += $entry }
        }
        $newValue = ($cleaned -join ';').Trim(';')
        if ($newValue -ne $pathValue) {
            Write-Warn (T "清理 PATH 残留 ($scope): $(($removed -join ', '))" "Cleaning PATH leftovers ($scope): $(($removed -join ', '))")
            [Environment]::SetEnvironmentVariable('Path', $newValue, $scope)
        }
    }

    # 设置 GOROOT
    [Environment]::SetEnvironmentVariable('GOROOT', $script:GoRoot, $targetScope)

    # 配置 PATH（系统级时：GOROOT\bin 进系统 PATH；用户 go\bin 进用户 PATH）
    if ($UserScope) {
        # 用户级：GOROOT\bin 和 %USERPROFILE%\go\bin 都加入用户 PATH
        $userPath = [Environment]::GetEnvironmentVariable('Path', $userTarget)
        foreach ($p in @($goBinPath, $userGoBin)) {
            if ($userPath -notlike "*$p*") {
                $userPath = ($userPath.TrimEnd(';') + ';' + $p).TrimStart(';')
            }
        }
        [Environment]::SetEnvironmentVariable('Path', $userPath, $userTarget)
    } else {
        # 系统级：GOROOT\bin 加入系统 PATH
        $machinePath = [Environment]::GetEnvironmentVariable('Path', $machineTarget)
        if ($machinePath -notlike "*$goBinPath*") {
            $machinePath = ($machinePath.TrimEnd(';') + ';' + $goBinPath).TrimStart(';')
            [Environment]::SetEnvironmentVariable('Path', $machinePath, $machineTarget)
        }
        # %USERPROFILE%\go\bin 加入当前用户 PATH
        $userPath = [Environment]::GetEnvironmentVariable('Path', $userTarget)
        if ($userPath -notlike "*$userGoBin*") {
            $userPath = ($userPath.TrimEnd(';') + ';' + $userGoBin).TrimStart(';')
            [Environment]::SetEnvironmentVariable('Path', $userPath, $userTarget)
        }
    }

    # 当前会话立即生效 (同时清理旧版本路径)
    $env:GOROOT = $script:GoRoot
    if ($script:OldGoRoot) {
        $oldBin = (Join-Path $script:OldGoRoot 'bin').TrimEnd('\')
        $env:PATH = (($env:PATH -split ';') |
            Where-Object { ($_.TrimEnd('\') -ine $oldBin) -and -not [string]::IsNullOrWhiteSpace($_) }) -join ';'
    }
    $env:PATH = "$goBinPath;$env:PATH"

    Write-Success (T "环境变量配置完成 (GOROOT=$($script:GoRoot))" "Environment variables configured (GOROOT=$($script:GoRoot))")
}

# ============================================================
# 配置 GOPROXY
# ============================================================
function Set-GoProxy {
    if (-not $script:ConfigProxy) {
        Write-Info (T "跳过 GOPROXY 配置" "Skipping GOPROXY configuration")
        return
    }

    Write-Info (T "配置 GOPROXY (中国大陆加速)..." "Configuring GOPROXY (China mainland acceleration)...")

    $goExe = Join-Path $script:GoRoot 'bin\go.exe'
    if ($DryRun) {
        Write-Host "[DRY-RUN] $goExe env -w GO111MODULE=on" -ForegroundColor Yellow
        Write-Host "[DRY-RUN] $goExe env -w GOPROXY=https://goproxy.cn,direct" -ForegroundColor Yellow
        return
    }

    & $goExe env -w GO111MODULE=on
    & $goExe env -w GOPROXY=https://goproxy.cn,direct

    Write-Success (T "GOPROXY 配置完成: $(& $goExe env GOPROXY)" "GOPROXY configured: $(& $goExe env GOPROXY)")
}

# ============================================================
# 创建工作空间
# ============================================================
function New-GoWorkspace {
    if (-not $script:CreateWorkspace) {
        Write-Info (T "跳过工作空间创建" "Skipping workspace creation")
        return
    }

    $wsDir = Join-Path $env:USERPROFILE 'go\bin'
    Write-Info (T "创建 Go 工作空间目录: $wsDir" "Creating Go workspace directory: $wsDir")

    if ($DryRun) {
        Write-Host (T "[DRY-RUN] 创建目录: $wsDir" "[DRY-RUN] Create directory: $wsDir") -ForegroundColor Yellow
        return
    }

    New-Item -ItemType Directory -Path $wsDir -Force | Out-Null
    Write-Success (T "工作空间创建完成: $wsDir" "Workspace created: $wsDir")
}

# ============================================================
# 验证安装
# ============================================================
function Test-GoInstallation {
    Write-Info (T "验证安装..." "Verifying installation...")

    $goExe = Join-Path $script:GoRoot 'bin\go.exe'
    if ($DryRun) {
        Write-Host "[DRY-RUN] $goExe version" -ForegroundColor Yellow
        Write-Host "[DRY-RUN] $goExe env GOPROXY" -ForegroundColor Yellow
        return
    }

    Write-Success (T "Go 版本: $(& $goExe version)" "Go version: $(& $goExe version)")
    Write-Info "GOPROXY: $(& $goExe env GOPROXY)"
    Write-Info "GOROOT : $(& $goExe env GOROOT)"
}

# ============================================================
# 清理临时文件
# ============================================================
function Remove-TempDir {
    if (Test-Path $script:TempDir) {
        if ($DryRun) {
            Write-Host (T "[DRY-RUN] 清理临时目录: $($script:TempDir)" "[DRY-RUN] Clean temp directory: $($script:TempDir)") -ForegroundColor Yellow
        } else {
            Remove-Item $script:TempDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Info (T "临时文件已清理" "Temporary files cleaned")
        }
    }
}

# ============================================================
# 主函数
# ============================================================
function Main {
    # 尝试设置 UTF-8 输出（部分终端默认识别为 GBK 时显示为乱码）
    try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

    if ($Help) { Show-Help; exit 0 }

    Write-Host "========================================" -ForegroundColor Blue
    Write-Host (T "     Go 语言安装脚本 (官方二进制包)" "     Go Language Installer (Official Binary Package)")      -ForegroundColor Blue
    Write-Host "========================================" -ForegroundColor Blue
    Write-Host ""

    # 检测架构
    try {
        $script:GoArch = Get-GoArch
    } catch {
        Write-Err $_.Exception.Message
        exit 1
    }

    # 创建临时目录
    if (-not (Test-Path $script:TempDir)) {
        New-Item -ItemType Directory -Path $script:TempDir -Force | Out-Null
    }

    try {
        Preflight-Check
        Show-Plan

        if ($DryRun) {
            Write-Info (T "模拟运行模式，不执行实际操作" "Dry-run mode; no changes will be made")
            Write-Host ""
        }

        Invoke-DownloadGo
        Invoke-InstallGo
        Set-GoEnvironment
        Set-GoProxy
        New-GoWorkspace
        Test-GoInstallation
    } finally {
        Remove-TempDir
    }

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host (T "     安装完成！" "     Installation Complete!")                        -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host (T "请关闭当前 PowerShell 窗口后重新打开，使环境变量立即生效：" "Close and reopen this PowerShell window for the environment variables to take effect:")
    Write-Host (T "  重新打开终端后输入 go version 验证安装" "  Run go version in a new terminal to verify the installation") -ForegroundColor Yellow
    Write-Host (T "  验证: go version" "  Verify: go version")                       -ForegroundColor Yellow
    Write-Host ""
    Write-Host (T "开始编程 (示例):" "Start coding (example):")
    Write-Host "  cd $env:USERPROFILE\go"                -ForegroundColor Yellow
    Write-Host "  go mod init hello"                     -ForegroundColor Yellow
    Write-Host "  go run hello.go"                       -ForegroundColor Yellow
}

# 运行主函数
Main