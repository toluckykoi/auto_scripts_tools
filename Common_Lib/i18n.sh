#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-12-26
# @version     : bash
# @Update time : 2026-12-26
# @Description : 公共多语言支持库（默认中文，系统不支持中文时自动显示英文）
#
# 用法: 在脚本中加载本文件即可获得以下内容
#   UI_LANG            当前界面语言: zh / en
#   t "中文" "English" 按当前语言输出文案
#   LINE_SEP           分隔线（非 UTF-8 终端自动降级为 ASCII）
#   is_utf8_locale / has_locale / detect_ui_language  语言检测函数
#
# 手动切换语言: AST_LANG=zh ./script.sh 或 AST_LANG=en ./script.sh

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
    # 原脚本强制 LANG=en_US.UTF-8，在未生成该 locale 的系统上会告警且仍可能乱码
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

# 分隔线：非 UTF-8 终端下降级为 ASCII
if is_utf8_locale; then
    LINE_SEP="————————————————————————————————————————————————————"
else
    LINE_SEP="----------------------------------------------------"
fi
