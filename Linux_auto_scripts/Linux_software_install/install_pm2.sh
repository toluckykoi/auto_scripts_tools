#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-08 18:52:27
# @version     : bash
# @Update time :
# @Description : 安装 pm2 管理工具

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


# 检查是否已安装 node
if ! command -v node &> /dev/null; then
    echo "$(t "错误：未检测到 Node.js，请先安装 Node.js 再运行此脚本。" "Error: Node.js not detected. Please install Node.js before running this script.")"
    exit 1
fi

echo "$(t "检测到 Node.js，版本：$(node -v)" "Node.js detected, version: $(node -v)")"
echo "$(t "正在配置 npm 镜像并安装 pm2..." "Configuring npm mirror and installing pm2...")"

# 设置 npm 镜像（使用 npmmirror + taobao）
npm config set registry https://registry.npmmirror.com
npm install -g nrm
nrm use taobao

# 安装 pm2
npm install -g pm2

if [ $? -eq 0 ]; then
    echo "$(t "✅ pm2 安装成功，版本：$(pm2 -v)" "✅ pm2 installed successfully, version: $(pm2 -v)")"
else
    echo "$(t "❌ pm2 安装失败，请检查网络或权限。" "❌ pm2 installation failed. Please check your network or permissions.")"
    exit 1
fi
