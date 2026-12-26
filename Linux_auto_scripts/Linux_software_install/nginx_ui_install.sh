#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-04-06 17:46:55
# @version     : bash
# @Update time :
# @Description : 优化nginx_ui的安装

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


[ $(id -u) -gt 0 ] && echo "$(t "权限不足,请用root用户执行此脚本,不是root用户请使用 sudo xxx.sh 执行" "Permission denied. Please run this script as root, or use sudo xxx.sh.")" && exit 1


function env_check() {
    if command -v apt-get &> /dev/null; then
        # Debian/Ubuntu
        sudo apt-get update
        sudo apt-get install -y nginx
    elif command -v dnf &> /dev/null; then
        # Fedora/CentOS 8+
        sudo dnf install -y nginx
    elif command -v yum &> /dev/null; then
        # CentOS 7
        sudo yum install -y nginx
    else
        echo "$(t "不支持的包管理器" "Unsupported package manager")"
        exit 1
    fi
}

env_check

# 安装最新稳定版本
sudo bash -c "$(curl -L https://cloud.nginxui.com/install.sh)" @ install -r https://cloud.nginxui.com/
