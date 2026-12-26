#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-01 16:57:14
# @version     : bash
# @Update time :
# @Description : 安装 Google Chrome

# ═══════════════════════════════════════════════════════════════
#  加载公共多语言支持库 Common_Lib/i18n.sh
#  默认中文；系统不支持中文时自动显示英文
#  可通过环境变量手动指定: AST_LANG=zh 或 AST_LANG=en
# ═══════════════════════════════════════════════════════════════
_i18n_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
while [ "$_i18n_dir" != "/" ] && [ ! -f "$_i18n_dir/Common_Lib/i18n.sh" ]; do
    _i18n_dir="$(dirname "$_i18n_dir")"
done
if [ ! -f "$_i18n_dir/Common_Lib/i18n.sh" ]; then
    echo "[X] 找不到公共库 Common_Lib/i18n.sh，请确认仓库文件完整。" >&2
    exit 1
fi
source "$_i18n_dir/Common_Lib/i18n.sh"
unset _i18n_dir


echo "$(t "开始安装 Google Chrome..." "Installing Google Chrome...")"

detect_pkg_manager() {
    if command -v dnf &> /dev/null; then
        echo "dnf"
    elif command -v yum &> /dev/null; then
        echo "yum"
    elif command -v apt-get &> /dev/null; then
        echo "apt"
    else
        echo "unsupported"
    fi
}

PKG_MANAGER=$(detect_pkg_manager)
TEMP_DIR=$(mktemp -d)

cleanup() {
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

if [ "$PKG_MANAGER" = "apt" ]; then
    cd "$TEMP_DIR"
    echo "$(t "正在下载 Google Chrome..." "Downloading Google Chrome...")"
    wget -c https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -O chrome.deb
    sudo dpkg -i chrome.deb
    sudo apt-get install -f -y

elif [ "$PKG_MANAGER" = "yum" ] || [ "$PKG_MANAGER" = "dnf" ]; then
    cd "$TEMP_DIR"
    echo "$(t "正在下载 Google Chrome..." "Downloading Google Chrome...")"
    wget -c https://dl.google.com/linux/direct/google-chrome-stable_current_x86_64.rpm -O chrome.rpm
    echo "$(t "正在安装依赖..." "Installing dependencies...")"
    sudo $PKG_MANAGER install -y liberation-fonts
    sudo rpm -ivh chrome.rpm
    if [ $? -ne 0 ]; then
        sudo $PKG_MANAGER install -y --allmatches chrome.rpm
    fi

else
    echo "$(t "不支持的包管理器，请使用 apt、yum 或 dnf" "Unsupported package manager. Please use apt, yum, or dnf.")"
    exit 1
fi

if command -v google-chrome &> /dev/null; then
    echo "========================================"
    echo "$(t "Google Chrome 安装成功！" "Google Chrome installed successfully!")"
    google-chrome --version
    echo "========================================"
else
    echo "$(t "安装失败" "Installation failed")"
    exit 1
fi
