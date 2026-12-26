#!/bin/bash
# @Author: 幸运锦鲤
# @Date:   2024-11-23 15:40:35
# @Last Modified time: 
# python virtualenv 虚拟环境管理安装脚本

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


[ $(id -u) -eq 0 ] && echo "$(t "请不要使用 sudo 或 root 来执行此脚本！" "Please do not run this script with sudo or as root!")" && exit 1

PIP_INSTALL="python3 -m pip install -i https://mirrors.ustc.edu.cn/pypi/simple"
SET_PIP_SPEED="pip3 config set global.index-url https://mirrors.huaweicloud.com/repository/pypi/simple"

ID=$(cat /etc/os-release | grep "^ID=" | awk -F '=' '{print $2}')
VERSION_ID=$(cat /etc/os-release | grep "^VERSION_ID=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')

if command -v apt >/dev/null 2>&1; then
    software_manager=apt
elif command -v yum >/dev/null 2>&1; then
    software_manager=yum
else
    echo "$(t "未检测到apt、yum或dnf，请手动安装依赖" "apt, yum or dnf not detected. Please install dependencies manually.")"
    exit 1
fi


function install_virtualenv() {
    pip3 install virtualenvwrapper
    if [ $? -ne 0 ]; then
        echo "$(t "安装出现异常，请重新执行安装脚本." "Installation error occurred. Please run the installation script again.")"
        exit 1
    fi
    mkdir -p $HOME/.virtualenvs
    echo "" >> ~/.bashrc
    echo "# virtualenv" >> ~/.bashrc
    echo "VIRTUALENVWRAPPER_PYTHON=/usr/bin/python3" >> ~/.bashrc
    echo "WORKON_HOME=$HOME/.virtualenvs" >> ~/.bashrc
    
    if [ -f "/usr/local/bin/virtualenvwrapper.sh" ] && [ -z "$(grep 'source /usr/local/bin/virtualenvwrapper.sh' ~/.bashrc)" ]; then
        echo -e "source /usr/local/bin/virtualenvwrapper.sh" >> ~/.bashrc
        echo "" >> ~/.bashrc 
    fi
    if [ -f "${HOME}/.local/bin/virtualenvwrapper.sh" ] && [ -z "$(grep "source ${HOME}/.local/bin/virtualenvwrapper.sh" ~/.bashrc)" ]; then 
        echo -e "source ${HOME}/.local/bin/virtualenvwrapper.sh" >> ~/.bashrc
        echo "" >> ~/.bashrc 
    fi
}


if [ "$software_manager" == "apt" ]; then
    sudo apt update
    sudo apt install -y bc

    if [ "$VERSION_ID" == "18.04" ]; then
        sudo apt update
        echo "$(t "Python3.8 初始化中..." "Initializing Python 3.8...")"
        sudo add-apt-repository ppa:deadsnakes/ppa <<EOF

EOF
        sudo apt update
        sudo apt install -y python3.8 python3.8-dev
        echo "$(t "Python3.8 安装完成" "Python 3.8 installation completed")"

        echo "$(t "virtualenv 环境初始化中..." "Initializing virtualenv environment...")"
        sudo apt install -y virtualenv python3-virtualenv python3-pip
        $PIP_INSTALL --upgrade pip
        $SET_PIP_SPEED

        install_virtualenv

        if [ $? -eq 0 ]; then echo "$(t "virtualenv 环境安装完成" "virtualenv environment installation completed")"; else echo "$(t "virtualenv 环境安装安装失败,请手动检查！" "virtualenv environment installation failed, please check manually!")"; exit 1; fi

    elif (( $(echo "$VERSION_ID >= 20.04" | bc -l) )) && [ "$ID" == "ubuntu" ]; then
        sudo apt update
        sudo apt install -y virtualenv python3-virtualenv python3-pip
        $PIP_INSTALL --upgrade pip
        $SET_PIP_SPEED

        install_virtualenv

        if [ $? -eq 0 ]; then echo "$(t "virtualenv 环境安装完成" "virtualenv environment installation completed")"; else echo "$(t "virtualenv 环境安装安装失败,请手动检查！" "virtualenv environment installation failed, please check manually!")"; exit 1; fi

    fi

elif [ "$software_manager" == "yum" ]; then
    if [ "$software_manager" == "yum" ] && [ "$ID" == "centos" ]; then
        echo "$(t "CentOS 7.x 官方已停止更新..." "CentOS 7.x is no longer officially updated...")"
    else
        echo "$(t "适配中..." "Adapting...")"
    fi

fi

