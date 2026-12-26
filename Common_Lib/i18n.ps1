#
# @Author      ：幸运锦鲤
# @Time        : 2026-12-26
# @version     : powershell
# @Update time : 2026-12-26
# @Description : 公共多语言支持库（默认中文，系统不支持中文时自动显示英文）
# 用法: 在脚本中 dot-source 本文件后即可使用 T "中文" "English"
# 手动切换: $env:AST_LANG="zh" 或 $env:AST_LANG="en"
#
# ═══════════════════════════════════════════════════════════════
#  控制台编码与语言检测区
#  默认中文；系统没有中文 (系统界面/区域非中文、未安装中文字体、
#  用户语言列表无中文) 时自动切换为英文显示。
#  可通过环境变量手动指定: $env:AST_LANG="zh" 或 $env:AST_LANG="en"
# ═══════════════════════════════════════════════════════════════

# 尝试设置控制台 UTF-8 输入/输出，避免中文乱码
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Console]::InputEncoding  = [System.Text.Encoding]::UTF8
    $OutputEncoding = [System.Text.Encoding]::UTF8
} catch {}

$script:UI_LANG = "zh"

# 系统是否支持中文显示
function Test-ChineseSupport {
    # 1. 系统界面语言 / 系统区域为中文
    try {
        if ([System.Globalization.CultureInfo]::CurrentUICulture.Name -match '^zh') { return $true }
    } catch {}
    try {
        if ([System.Globalization.CultureInfo]::InstalledUICulture.Name -match '^zh') { return $true }
    } catch {}
    try {
        if ((Get-WinSystemLocale).Name -match '^zh') { return $true }
    } catch {}

    # 2. 已安装中文字体 (能正常渲染中文)
    if ($env:WINDIR) {
        $fontDir = Join-Path $env:WINDIR "Fonts"
        $zhFonts = @("msyh.ttc", "msyh.ttf", "simsun.ttc", "simhei.ttf", "simkai.ttf", "simfang.ttf", "msjh.ttc", "mingliu.ttc")
        foreach ($f in $zhFonts) {
            if (Test-Path (Join-Path $fontDir $f)) { return $true }
        }
    }

    # 3. 用户已安装的语言列表包含中文
    try {
        foreach ($l in (Get-WinUserLanguageList)) {
            if ($l.LanguageTag -match '^zh') { return $true }
        }
    } catch {}

    return $false
}

function Initialize-UiLanguage {
    # 环境变量手动指定优先
    if ($env:AST_LANG -match '^[zZ][hH]') { $script:UI_LANG = "zh"; return }
    if ($env:AST_LANG -match '^[eE][nN]') { $script:UI_LANG = "en"; return }

    if (Test-ChineseSupport) {
        $script:UI_LANG = "zh"
    } else {
        $script:UI_LANG = "en"
    }
}

# 中英文文案选择: T "中文" "English"
function T {
    param([string]$Zh, [string]$En)
    if ($script:UI_LANG -eq "en") { return $En }
    return $Zh
}

Initialize-UiLanguage

