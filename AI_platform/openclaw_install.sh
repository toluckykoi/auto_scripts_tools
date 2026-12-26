#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-02 00:53:20
# @version     : bash
# @Update time :
# @Description : 安装 openclaw 环境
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



# 检查 node 是否存在
if ! command -v node &> /dev/null; then
    echo "$(t "Error: node 未安装，请先安装 Node.js（建议版本 >= 22）" "Error: node is not installed. Please install Node.js first (version >= 22 recommended)")"
    echo "$(t "可以使用以下命令安装 Node.js：" "You can install Node.js using the following commands:")"
    echo "$(t "1、cd auto_scripts_tools/Linux_auto_scripts/Linux_software_install" "1. cd auto_scripts_tools/Linux_auto_scripts/Linux_software_install")"
    echo "$(t "2、./nvm_nodejs_install.sh" "2. ./nvm_nodejs_install.sh")"
    exit 1
fi

# 获取 node 版本
node_version=$(node -v | sed 's/^v//')
# 使用 sort -V 进行版本比较
if [ "$(printf '%s\n' "22" "$node_version" | sort -V | head -n1)" != "22" ]; then
    echo "$(t "Error: 当前 node 版本为 $node_version，但 openclaw 要求版本 >= 22" "Error: Current node version is $node_version, but openclaw requires version >= 22")"
    exit 1
fi

if command -v node &> /dev/null; then
    echo "$(t "npm源加速..." "Accelerating npm registry...")"
    npm config set registry https://registry.npmmirror.com
fi

echo "$(t "正在安装 openclaw..." "Installing openclaw...")"
curl -sSL https://openclaw.ai/install.sh | bash
