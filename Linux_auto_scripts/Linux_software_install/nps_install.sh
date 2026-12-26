#!/bin/bash
# nps 服务器端安装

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

clear

[ $(id -u) -gt 0 ] && echo "$(t "请用root用户执行此脚本！！！" "Please run this script as root!!!")" && exit 1

echo "$(t "请使用 source 命令运行本脚本！！！" "Please run this script with the source command!!!")"

sleep 8

mkdir -p /root/Documents/nps && cd /root/Documents/nps

# Linux 服务端软件：
wget -c https://github.com/ehang-io/nps/releases/download/v0.26.9/linux_amd64_server.tar.gz

tar -zxvf linux_amd64_server.tar.gz

./nps install

# Linux 客户端软件：
# wget -c https://github.com/ehang-io/nps/releases/download/v0.26.9/linux_amd64_client.tar.gz
