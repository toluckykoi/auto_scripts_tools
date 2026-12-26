#!/usr/bin/env pwsh
# @Author      ：幸运锦鲤
# @Time        : 2026-03-28 20:47:01
# @version     : powershell
# @Update time :
# @Description : 用于管理 (auto_scripts_tools) Mkfile_Manager 文件的程序

<#
.SYNOPSIS
    管理 (auto_scripts_tools) Mkfile_Manager 文件的脚本（PowerShell 版本）

.DESCRIPTION
    用于创建带有标准文件头的 .sh / .py / .ps1 脚本文件，以及更新文件头中的 @Update time 字段。

.EXAMPLE
    .\)Mkfile_Manager.ps1 -c hello.sh
    .\)Mkfile_Manager.ps1 -c hello.py
    .\)Mkfile_Manager.ps1 -c hello.py -d "主程序"
    .\)Mkfile_Manager.ps1 -c hello.ps1 -d "PowerShell脚本"
    .\)Mkfile_Manager.ps1 -u hello.py
#>

param (
    [string]$c,       # 创建文件
    [string]$u,       # 更新 @Update time
    [string]$d = "",  # 描述（配合 -c 使用）
    [switch]$h        # 显示帮助
)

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

# ── 辅助函数 ────────────────────────────────────────────────────────────────

function Show-Usage {
    $name = Split-Path -Leaf $PSCommandPath
    $zhUsage = @"
用法：
  .\$name [选项] <文件名>

选项：
  -c <文件名>    创建新文件并写入文件头（支持 .sh / .py / .ps1）
  -u <文件名>    更新文件头中的 @Update time 为当前时间
  -d <描述>      创建时附加 @Description 内容（配合 -c 使用）
  -h             显示帮助信息

示例：
  .\$name -c hello.sh                  # 创建 Shell 脚本
  .\$name -c hello.py                  # 创建 Python 脚本
  .\$name -c hello.ps1                 # 创建 PowerShell 脚本
  .\$name -c hello.py -d "主程序"       # 创建时附加描述
  .\$name -u hello.py                  # 更新 Update time
"@
    $enUsage = @"
Usage:
  .\$name [options] <filename>

Options:
  -c <filename>     Create a new file and write the file header (supports .sh / .py / .ps1)
  -u <filename>     Update @Update time in the file header to the current time
  -d <description>  Attach @Description content when creating (use with -c)
  -h                Show help information

Examples:
  .\$name -c hello.sh                  # Create a Shell script
  .\$name -c hello.py                  # Create a Python script
  .\$name -c hello.ps1                 # Create a PowerShell script
  .\$name -c hello.py -d "main program" # Attach description on creation
  .\$name -u hello.py                  # Update Update time
"@
    Write-Host (T $zhUsage $enUsage)
    exit 0
}

function Get-Now {
    return (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
}

# ── 文件头模板 ───────────────────────────────────────────────────────────────

function Get-ShHeader {
    param ([string]$Desc)
    $now = Get-Now
    return @"
#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : $now
# @version     : bash
# @Update time :
# @Description : $Desc

"@
}

function Get-PyHeader {
    param ([string]$Desc)
    $now = Get-Now
    return @"
#!/usr/bin/env python
# -*-coding:utf-8 -*-

'''
# @Author      ：幸运锦鲤
# @Time        : $now
# @version     : python3
# @Update time :
# @Description : $Desc
'''

"@
}

function Get-Ps1Header {
    param ([string]$Desc)
    $now = Get-Now

    if ($IsLinux -or $IsMacOS) {
        return @"
#!/usr/bin/env pwsh

# @Author      ：幸运锦鲤
# @Time        : $now
# @version     : powershell
# @Update time :
# @Description : $Desc

"@
    } else {
        return @"
<#
# @Author      ：幸运锦鲤
# @Time        : $now
# @version     : powershell
# @Update time :
# @Description : $Desc
#>

"@
    }
}

# ── 核心功能 ─────────────────────────────────────────────────────────────────
function New-ScriptFile {
    param (
        [string]$FilePath,
        [string]$Desc
    )

    $ext = [System.IO.Path]::GetExtension($FilePath).TrimStart('.')

    # 文件已存在则询问是否覆盖
    if (Test-Path $FilePath) {
        $confirm = Read-Host (T "文件 '$FilePath' 已存在，是否覆盖？[y/N]" "File '$FilePath' already exists. Overwrite? [y/N]")
        if ($confirm -notmatch '^[Yy]$') {
            Write-Host (T "已取消。" "Cancelled.")
            exit 0
        }
    }

    switch ($ext) {
        'sh' {
            $header = Get-ShHeader -Desc $Desc
            # 使用 UTF-8 无 BOM 编码，保持 Unix 换行符
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText(
                (Resolve-NewPath $FilePath),
                ($header -replace "`r`n", "`n"),
                $utf8NoBom
            )
            Write-Host (T "已创建 Shell 脚本：$FilePath" "Created Shell script: $FilePath")
        }
        'py' {
            $header = Get-PyHeader -Desc $Desc
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText(
                (Resolve-NewPath $FilePath),
                ($header -replace "`r`n", "`n"),
                $utf8NoBom
            )
            Write-Host (T "已创建 Python 脚本：$FilePath" "Created Python script: $FilePath")
        }
        'ps1' {
            $header = Get-Ps1Header -Desc $Desc
            # ps1 使用 UTF-8 无 BOM，Windows 换行符
            $utf8NoBom = New-Object System.Text.UTF8Encoding $false
            [System.IO.File]::WriteAllText(
                (Resolve-NewPath $FilePath),
                $header,
                $utf8NoBom
            )
            Write-Host (T "已创建 PowerShell 脚本：$FilePath" "Created PowerShell script: $FilePath")
        }
        default {
            Write-Host (T "不支持的文件类型：.$ext（仅支持 .sh / .py / .ps1）" "Unsupported file type: .$ext (only .sh / .py / .ps1 are supported)")
            exit 1
        }
    }
}

function Resolve-NewPath {
    param ([string]$FilePath)
    # 如果是相对路径，拼接当前工作目录
    if (-not [System.IO.Path]::IsPathRooted($FilePath)) {
        return [System.IO.Path]::Combine((Get-Location).Path, $FilePath)
    }
    return $FilePath
}

function Update-FileTime {
    param ([string]$FilePath)

    if (-not (Test-Path $FilePath)) {
        Write-Host (T "文件不存在：$FilePath" "File not found: $FilePath")
        exit 1
    }

    $content = Get-Content $FilePath -Raw -Encoding UTF8

    if ($content -notmatch '@Update time') {
        Write-Host (T "文件中未找到 '@Update time' 字段：$FilePath" "Field '@Update time' not found in file: $FilePath")
        exit 1
    }

    $timestamp = Get-Now

    # 同时兼容 "# @Update time :" 与 "# @Update time :" 两种格式（sh/py/ps1）
    $newContent = $content -replace '(#?\s*@Update time\s*:)[^\r\n]*', "`$1 $timestamp"

    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText(
        (Resolve-NewPath $FilePath),
        $newContent,
        $utf8NoBom
    )

    Write-Host (T "已更新 @Update time → $timestamp（文件：$FilePath）" "Updated @Update time → $timestamp (file: $FilePath)")
}

# ── 入口逻辑 ─────────────────────────────────────────────────────────────────

# 无参数 / 显示帮助
if ($h -or ($PSBoundParameters.Count -eq 0)) {
    Show-Usage
}

if ($c) {
    New-ScriptFile -FilePath $c -Desc $d
    Write-Host (T "提示：Windows 下请留意文件换行符（CRLF/LF）与编码格式。" "Tip: On Windows, pay attention to file line endings (CRLF/LF) and encoding.") -ForegroundColor Yellow
}
elseif ($u) {
    Update-FileTime -FilePath $u
}
else {
    Write-Host (T "请指定操作：-c（创建）或 -u（更新）" "Please specify an action: -c (create) or -u (update)")
    Show-Usage
}
