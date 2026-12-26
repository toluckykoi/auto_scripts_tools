#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-09-20 23:25:25
# @version     : bash
# @Update time : 2026-12-26
# @Description : 快捷一键安装和配置脚本,只需一条命令即可完成!(默认中文，系统没有中文时自动显示英文)


set -euo pipefail
WORKSPACE_DIR="/tmp/auto_scripts_tools/"
REPO_URL="https://gitee.com/toluckykoi/auto_scripts_tools.git"
MAX_RETRIES=3
RETRY_DELAY=5

# ═══════════════════════════════════════════════════════════════
#  语言检测区
#  默认中文；系统没有中文 (无 zh_CN.UTF-8 locale / 终端非 UTF-8 /
#  本地会话无中文字体) 时自动切换为英文显示。
#  可通过环境变量手动指定: AST_LANG=zh ./luckykoi_go.sh 或 AST_LANG=en ./luckykoi_go.sh
# ═══════════════════════════════════════════════════════════════

UI_LANG="zh"

# 当前终端编码是否为 UTF-8
is_utf8_locale() {
    local charmap
    charmap=$(locale charmap 2>/dev/null || true)
    if [ -n "$charmap" ]; then
        [ "$charmap" = "UTF-8" ]
    else
        case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
            *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) return 0 ;;
            *) return 1 ;;
        esac
    fi
}

# 系统是否安装了指定的 UTF-8 locale，如: has_locale zh_CN
has_locale() {
    locale -a 2>/dev/null | grep -qiE "^${1}\.(utf-?8)$"
}

detect_ui_language() {
    local has_zh_utf8=false
    has_locale zh_CN && has_zh_utf8=true

    # 当前 locale 非 UTF-8 时，尝试切换到系统可用的 UTF-8 locale
    if ! is_utf8_locale; then
        unset LC_ALL LC_CTYPE
        if $has_zh_utf8; then
            export LANG="zh_CN.UTF-8"
        elif has_locale C; then
            export LANG="C.UTF-8"
        elif has_locale en_US; then
            export LANG="en_US.UTF-8"
        fi
    fi

    # 环境变量手动指定优先
    case "${AST_LANG:-}" in
        [zZ][hH]*) UI_LANG="zh"; return 0 ;;
        [eE][nN]*) UI_LANG="en"; return 0 ;;
    esac

    # 默认中文: 系统安装有 zh_CN.UTF-8 locale 且当前终端编码为 UTF-8
    if $has_zh_utf8 && is_utf8_locale; then
        UI_LANG="zh"
    else
        UI_LANG="en"
        return 0
    fi

    # 本地会话 (非 SSH) 若没有中文字体，中文会显示为方块 -> 英文
    if [ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ] && command -v fc-list &>/dev/null; then
        if [ -z "$(fc-list :lang=zh 2>/dev/null | head -n 1)" ]; then
            UI_LANG="en"
        fi
    fi
}

detect_ui_language

# 中英文文案选择: t "中文" "English"
t() {
    if [ "$UI_LANG" = "en" ]; then
        printf '%s' "$2"
    else
        printf '%s' "$1"
    fi
}

if [ -d "$WORKSPACE_DIR" ]; then
    sudo rm -rf "$WORKSPACE_DIR"
    if [ $? -ne 0 ]; then
        echo "$(t "错误: 删除目录失败" "Error: Failed to delete directory") $WORKSPACE_DIR" >&2
        exit 1
    fi
fi

if ! command -v git &> /dev/null; then
    echo "$(t "Git 未安装，正在尝试安装..." "Git is not installed, trying to install...")"
    if command -v apt &> /dev/null; then
        sudo apt update && sudo apt install -y git
    elif command -v yum &> /dev/null; then
        sudo yum install -y git
    elif command -v dnf &> /dev/null; then
        sudo dnf install -y git
    else
        echo "$(t "无法找到支持的包管理器，请手动安装 Git 后重试。" "No supported package manager found, please install Git manually and retry.")"
        exit 1
    fi
fi

cd /tmp
attempt=1
while [ $attempt -le $MAX_RETRIES ]; do
    if git clone "$REPO_URL" ; then
        chmod +x -R auto_scripts_tools
        echo "$(t "仓库拉取完成." "Repository cloned successfully.")"
        break
    else
        echo "$(t "仓库拉取失败!" "Repository clone failed!")"

        if [ $attempt -eq $MAX_RETRIES ]; then
            echo "$(t "已达到最大重试次数 ($MAX_RETRIES), 仓库拉取失败!" "Maximum retries ($MAX_RETRIES) reached, repository clone failed!")"
            exit 1
        fi

        echo "$(t "等待 $RETRY_DELAY 秒后重试..." "Retrying in $RETRY_DELAY seconds...")"
        sleep $RETRY_DELAY
        attempt=$((attempt + 1))
    fi
done

# 1.快速更换系统镜像源:
function change_system_source(){
    cd /tmp/auto_scripts_tools/
    ./Linux_auto_scripts/Shell_Scripts_Correlation/change_source_mirror.sh
}

# 2.快速设置pip加速源:
function change_pip_source(){
    cd /tmp/auto_scripts_tools/
    pip config set global.index-url https://mirrors.huaweicloud.com/repository/pypi/simple
}

function check_sys_info(){
    cd /tmp/auto_scripts_tools/
    ./Linux_auto_scripts/Shell_Scripts_Correlation/system_info.sh
}


case "${1:-}" in
    source)
        echo "$(t "快速更换系统镜像源..." "Quickly switching system mirror source...")"
        change_system_source
        ;;
    pip)
        echo "$(t "快速设置pip加速源..." "Quickly configuring pip mirror...")"
        change_pip_source
        ;;
    sysinfo)
        echo "$(t "快速查看系统信息..." "Quickly viewing system info...")"
        check_sys_info
        ;;
    "" | -h | --help)
        echo "$(t "用法: $0 {source|pip|sysinfo}" "Usage: $0 {source|pip|sysinfo}")"
        exit 0
        ;;
    *)
        echo "$(t "无效选项: $1" "Invalid option: $1")"
        exit 1
        ;;
esac
