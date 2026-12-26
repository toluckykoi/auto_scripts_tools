#!/bin/bash
# @Author: 幸运锦鲤
# @Date:   2024-11-12 22:32:35
# @Last Modified time:
# Debian 系安装EMQX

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


echo "$(t "开始安装 EMQX..." "Installing EMQX...")"

sudo apt update
sudo apt install -y curl

if command -v emqx &> /dev/null; then
    echo "$(t "EMQX 已安装，跳过安装步骤" "EMQX is already installed, skipping installation.")"
else
    echo "$(t "安装 EMQX 中..." "Installing EMQX...")"
    curl -s https://assets.emqx.com/scripts/install-emqx-deb.sh | sudo bash
    sudo apt-get install -y emqx
fi

sudo systemctl enable emqx
sudo systemctl restart emqx

echo ""
echo "========================================"
echo "$(t "emqx 安装完成！" "EMQX installation completed!")"
echo "========================================"
echo "$(t "后台管理端口: 18083" "Dashboard port: 18083")"
echo "$(t "TCP端口: 1883" "TCP port: 1883")"
echo "$(t "SSL端口: 8883" "SSL port: 8883")"
echo "$(t "WebSocket端口: 8083" "WebSocket port: 8083")"
echo "$(t "安全 WebSocket（WSS）端口: 8084" "Secure WebSocket (WSS) port: 8084")"
echo "========================================"
