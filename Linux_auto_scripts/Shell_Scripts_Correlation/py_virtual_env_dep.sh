#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-05-28 23:37:08
# @version     : bash
# @Update time :
# @Description : python 虚拟环境部署脚本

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


PYENVS=~/.pyenvs
DIR_PATH=$( cd "$( dirname "$(dirname "$(pwd)")" )" >/dev/null 2>&1 && pwd )
ARCH=$(uname -m)
case "$ARCH" in
    "x86_64")
        TARGET_ARCH="x86_64"
        ;;
    "aarch64" | "arm64")
        TARGET_ARCH="aarch64"
        ;;
    *)
        echo "$(t "不支持的架构: $ARCH" "Unsupported architecture: $ARCH")"
        exit 1
        ;;
esac


function python_venv_deploy() {
    if [ ! -d "$PYENVS" ]; then
        echo "$(t "虚拟环境目录 $PYENVS 不存在，正在创建..." "Virtual environment directory $PYENVS does not exist, creating...")"
        mkdir -p "$PYENVS"
    else
        echo "$(t "虚拟环境目录 $PYENVS 已存在。" "Virtual environment directory $PYENVS already exists.")"
    fi

    read -ep "$(t "请输入需要创建Python的虚拟环境名: " "Enter the name of the Python virtual environment to create: ")" env_name
    if command -v apt >/dev/null 2>&1; then
        sudo apt update && sudo apt install -y python3-venv python3-pip

    elif command -v yum >/dev/null 2>&1; then
        sudo yum install -y python3-venv python3-pip
    
    else
        echo "$(t "未检测到apt、yum或dnf, 请手动安装依赖(venv,pip)" "apt, yum or dnf not found, please install dependencies (venv, pip) manually")"
        exit 1
    fi

    python3 -m venv $PYENVS/$env_name
    echo "$(t "Python venv $env_name 环境创建成功" "Python venv $env_name created successfully")"
    echo "$(t "虚拟环境路径为：$PYENVS/$env_name" "Virtual environment path: $PYENVS/$env_name")"
    echo "$(t "请使用$PYENVS/$env_name/bin/activate进行激活虚拟环境" "Activate it with: source $PYENVS/$env_name/bin/activate")"
}


function python_uv_deploy() {
    if command -v apt >/dev/null 2>&1; then
        sudo apt update && sudo apt install -y curl wget

    elif command -v yum >/dev/null 2>&1; then
        sudo yum install -y curl wget
    
    else
        echo "$(t "未检测到apt、yum或dnf, 请手动安装依赖" "apt, yum or dnf not found, please install dependencies manually")"
        exit 1
    fi

    wget -qO- https://astral.sh/uv/install.sh | sh
    echo "$(t "Python uv 安装完成." "Python uv installation complete.")"
}


function miniconda3_deploy() {
    if command -v apt >/dev/null 2>&1; then
        sudo apt update && sudo apt install -y curl wget

    elif command -v yum >/dev/null 2>&1; then
        sudo yum install -y curl wget
    
    else
        echo "$(t "未检测到apt、yum或dnf, 请手动安装依赖" "apt, yum or dnf not found, please install dependencies manually")"
        exit 1
    fi

    wget -c https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-$ARCH.sh
    chmod +x Miniconda3-latest-Linux-$ARCH.sh
    ./Miniconda3-latest-Linux-$ARCH.sh

    rm -rf ./Miniconda3-latest-Linux-$ARCH.sh
}


function virtualenv_deploy() {
    cd $DIR_PATH/Linux_auto_scripts/Linux_software_install/
    ./py_virtualenv_install.sh
}


echo "$(t "Python 虚拟环境创建，请选择操作：" "Python virtual environment setup, please select an option:")"
echo "1. Python venv"
echo "2. Python uv"
echo "3. Miniconda3"
echo "4. Virtualenv"
read -ep "$(t "请输入选项: " "Enter an option: ")" option


case $option in
    1)
        echo "$(t "Python venv 正在部署中..." "Deploying Python venv...")"
        python_venv_deploy
        ;;
    2)
        echo "$(t "Python uv 正在部署中..." "Deploying Python uv...")"
        python_uv_deploy
        ;;
    3)
        echo "$(t "Miniconda3 正在部署中..." "Deploying Miniconda3...")"
        miniconda3_deploy
        ;;
    4)
        echo "$(t "Virtualenv 正在部署中..." "Deploying Virtualenv...")"
        virtualenv_deploy
        ;;
    *)
        echo "$(t "无效选项。" "Invalid option.")"
        ;;
esac

