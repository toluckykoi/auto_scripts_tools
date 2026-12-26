#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-01 16:56:47
# @version     : bash
# @Update time :
# @Description : 安装 Microsoft Edge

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


echo "$(t "开始安装 Microsoft Edge..." "Installing Microsoft Edge...")"

if ! command -v apt-get &> /dev/null; then
    echo "$(t "此脚本仅支持 Debian/Ubuntu 系统" "This script only supports Debian/Ubuntu systems.")"
    exit 1
fi

curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor -o /tmp/packages.microsoft.gpg
sudo install -o root -g root -m 644 /tmp/packages.microsoft.gpg /usr/share/keyrings/
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/edge stable main" | sudo tee /etc/apt/sources.list.d/microsoft-edge.list
sudo apt-get update
sudo apt-get install -y microsoft-edge-stable

if command -v microsoft-edge &> /dev/null; then
    echo "========================================"
    echo "$(t "Microsoft Edge 安装成功！" "Microsoft Edge installed successfully!")"
    microsoft-edge --version
    echo "========================================"
else
    echo "$(t "安装失败" "Installation failed")"
    exit 1
fi
