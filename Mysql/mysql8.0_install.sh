#!/bin/bash
# @Author: 幸运锦鲤
# @Date:   2024-11-23 21:28:35
# @Last Modified time: 
# mysql8.0安装脚本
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



ID=$(cat /etc/os-release | grep "^ID=" | awk -F '=' '{print $2}')

if command -v apt >/dev/null 2>&1; then
    software_manager=apt
elif command -v yum >/dev/null 2>&1; then
    software_manager=yum
else
    echo "$(t "未检测到apt、yum或dnf，请手动安装依赖" "apt, yum, or dnf not detected. Please install dependencies manually")"
    exit 1
fi

install_mysql() {
    if [ "$software_manager" == "apt" ] && [ "$ID" == "ubuntu" ]; then
        echo "$(t "####################mysql8.0安装####################" "####################MySQL 8.0 Installation####################")"
        echo "$(t "暂无ubuntu支持" "Ubuntu is not supported yet")"
        exit 1
    
    elif [ "$software_manager" == "apt" ] && [ "$ID" == "debian" ]; then
        echo "$(t "####################mysql8.0安装####################" "####################MySQL 8.0 Installation####################")"
        sudo apt -y install gnupg wget
        wget -c https://repo.mysql.com/apt/debian/pool/mysql-apt-config/m/mysql-apt-config/mysql-apt-config_0.8.29-1_all.deb
        if [ $? -eq 0 ]; then echo "$(t "mysql8.0.deb下载成功" "mysql8.0.deb downloaded successfully")"; else echo "$(t "mysql8.0.deb下载失败" "mysql8.0.deb download failed")"; exit 1; fi
        sudo dpkg -i mysql-apt-config_0.8.29-1_all.deb
        sudo apt update
        sudo apt -y install mysql-community-server mysql-server

        if [ $? -eq 0 ]; then echo "$(t "mysql8.0安装安装成功" "MySQL 8.0 installed successfully")"; else echo "$(t "mysql8.0安装安装失败" "MySQL 8.0 installation failed")"; exit 1; fi

    elif [ "$software_manager" == "yum" ] && [ $ID == '"centos"' ]; then
        echo "$(t "####################mysql8.0安装####################" "####################MySQL 8.0 Installation####################")"
        echo "$(t "暂无centos支持" "CentOS is not supported yet")"
        exit 1
    fi
}

install_mysql
