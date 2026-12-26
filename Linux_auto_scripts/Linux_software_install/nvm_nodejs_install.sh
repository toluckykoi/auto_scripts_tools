#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-08 17:18:10
# @version     : bash
# @Update time :
# @Description : nodejs 一键安装脚本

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


if [ $(id -u) -eq 0 ]; then
    read -p "$(t "警告：检测到您正在使用 root 或 sudo 运行此脚本。是否仍要继续？(yes/no): " "Warning: you are running this script as root or with sudo. Continue anyway? (yes/no): ")" confirm
    if [[ "$confirm" != "yes" && "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "$(t "已取消安装。" "Installation cancelled.")"
        exit 1
    else
        echo "$(t "警告：您已选择以 root 身份继续安装，可能存在风险。" "Warning: you chose to continue as root, which may be risky.")"
        sleep 3
    fi
fi

function init_nodejs(){
    cat << 'EOF' >> ~/.bashrc

# Configure the domestic mirror source (npmmirror) for Node.js and npm
export NVM_NODEJS_ORG_MIRROR=https://npmmirror.com/mirrors/node
export NVM_NPM_MIRROR=https://npmmirror.com/mirrors/npm

EOF

    nvm alias default $node_version
    npm config set registry https://registry.npmmirror.com
    npm install -g pnpm

    echo ""
    echo "$(t "nodejs 安装成功，版本信息：$(node -v)" "Node.js installed successfully, version: $(node -v)")"
    echo "$(t "npm 版本信息：$(npm -v)" "npm version: $(npm -v)")"
    echo "$(t "pnpm 版本信息：$(pnpm -v)" "pnpm version: $(pnpm -v)")"
    read -ep  "$(t "是否安装 pm2 管理工具(yes/no): " "Install pm2 process manager? (yes/no): ")" letter
    if [[ "$letter" == "y" || "$letter" == "yes" ]]; then
        install_pm2
    else
        echo "$(t "处理完成." "Done.")"
    fi
}

function install_pm2(){
    # 安装 pm2 管理工具
    echo "$(t "安装 pm2 管理工具" "Installing pm2 process manager")"
    # 原始源
    # npm config set registry https://registry.npmjs.org
    npm config set registry https://registry.npmmirror.com
    npm install -g nrm
    nrm ls
    nrm test
    nrm use taobao

    npm install pm2 -g
    if [ $? -eq 0 ]; then
        source ~/.bashrc
        echo "$(t "pm2 安装成功，版本信息：$(pm2 -v)" "pm2 installed successfully, version: $(pm2 -v)")"
    else
        echo "$(t "pm2 安装失败......" "pm2 installation failed...")"
        exit 1
    fi
}

# 检查是否已安装 nvm
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
    echo "$(t "检测到已安装的 nvm，正在加载..." "nvm is already installed, loading...")"
    \. "$NVM_DIR/nvm.sh"                # 加载 nvm 函数
    echo "$(t "nvm 已加载，版本：$(nvm -v)" "nvm loaded, version: $(nvm -v)")"
    exit 0
else
    echo "$(t "nvm 未安装，开始安装..." "nvm is not installed, starting installation...")"
fi

# 安装 nvm
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh | bash
if [ $? -eq 0 ]; then
    sleep 3
    echo '' >> ~/.bashrc
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
    source ~/.bashrc
    echo "source ~/.bashrc"
    echo "$(t "nvm 安装成功，版本信息：$(nvm -v)" "nvm installed successfully, version: $(nvm -v)")"

    export NVM_NODEJS_ORG_MIRROR=https://npmmirror.com/mirrors/node
    export NVM_NPM_MIRROR=https://npmmirror.com/mirrors/npm

    nvm cache clear

    read -ep "$(t "请输入需要安装的 nodejs 版本(留空默认安装并设置默认版本为nodejs 16)：" "Enter the Node.js version to install (leave empty to install and set default to Node.js 16): ")" node_version
    if [ -z "$node_version" ]; then
        echo "$(t "未输入任何内容，默认安装 Node.js 16 版本。" "No input received, installing Node.js 16 by default.")"
        node_version="16"
    elif ! [[ "$node_version" =~ ^[0-9]+$ ]]; then
        echo "$(t "错误: 输入的内容不是有效的数字。请重新运行脚本并输入一个有效的 Node.js 版本。" "Error: input is not a valid number. Please rerun the script and enter a valid Node.js version.")"
        read -ep "$(t "请输入需要安装的 nodejs 版本(留空默认安装并设置默认版本为nodejs 16)：" "Enter the Node.js version to install (leave empty to install and set default to Node.js 16): ")" node_version
        if [ -z "$node_version" ]; then
            echo "$(t "未输入任何内容，默认安装 Node.js 16 版本。" "No input received, installing Node.js 16 by default.")"
            node_version="16"
        fi
    fi
    nvm install $node_version
    
    if [ $? -eq 0 ]; then
        init_nodejs
    else
        echo "$(t "nodejs $node_version 安装失败，第一次重试..." "Node.js $node_version installation failed, retrying...")"
        nvm install $node_version
        init_nodejs
    fi

else
    echo "$(t "nvm 安装失败，可能网络原因，请重新运行脚本或者手动检查问题！" "nvm installation failed, possibly due to network issues. Please rerun the script or check manually!")"
    exit 1
fi
