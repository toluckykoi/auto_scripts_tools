#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-06-13 23:48:10
# @version     : bash
# @Update time :
# @Description : 一键安装docker脚本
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
VERSION_ID=$(cat /etc/os-release | grep "^VERSION_ID=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')
DIR_PATH=$(dirname "$(cd "$(dirname "$0")" && pwd)")

case "$ID" in
    ubuntu|debian|fedora|centos)
        echo "$(t "当前系统 ($ID) 受支持。" "Current system ($ID) is supported.")"
        ;;
    *)
        echo "$(t "错误：暂不支持的系统类型 '$ID'。仅支持 Ubuntu、Debian、Fedora 或 CentOS。" "Error: Unsupported system type '$ID'. Only Ubuntu, Debian, Fedora, or CentOS are supported.")"
        exit 1
        ;;
esac

ARCH=$(uname -m)
if [[ $ARCH == "x86_64" ]] || [[ $ARCH == "i386" ]] || [[ $ARCH == "i686" ]]; then
    SYSTEM_ARCH="x86"
elif [[ $ARCH == "aarch64" ]] || [[ $ARCH == "arm"* ]]; then
    SYSTEM_ARCH="ARM"
else
    echo "$(t "未知架构: $ARCH" "Unknown architecture: $ARCH")"
    exit 1
fi

if command -v apt >/dev/null 2>&1; then
    software_manager=apt
elif command -v yum >/dev/null 2>&1; then
    software_manager=yum
else
    echo "$(t "未检测到apt, yum或dnf软件包安装工具" "No package manager found (apt, yum, or dnf)" )"
    exit 1
fi

if [ $# -eq 0 ]; then
    echo "$(t "正在检测网络区域..." "Detecting network region...")"
    server_ip=$(curl -s --connect-timeout 5 https://ipinfo.io/ip)
    if [ -n "$server_ip" ]; then
        server_country=$(curl -s --connect-timeout 5 "https://ipinfo.io/$server_ip/country")
        if [ "$server_country" = "CN" ]; then
            server_region="china"
            echo "$(t "检测到国内 IP ($server_ip)，将使用国内镜像加速。" "Detected China IP ($server_ip), using China mirrors for acceleration.")"
        else
            server_region="foreign"
            echo "$(t "检测到海外 IP ($server_ip)，将使用 Docker 官方源。" "Detected overseas IP ($server_ip), using the official Docker repository.")"
        fi
    else
        echo "$(t "警告: 无法检测 IP 归属（网络不通），默认使用国内镜像。" "Warning: Unable to detect IP location (network unavailable), using China mirrors by default.")"
        server_region="china"
    fi
else
    server_region=$1
fi

auto_user="${2:-0}"
docker_username="${3:-}"

function docker_speed(){
    echo ""; echo ""
    echo "$(t "####################docker pull加速设置####################" "####################Docker Pull Mirror Settings####################")"
    sudo mkdir -p /etc/docker
    sudo cp $DIR_PATH/ConfigFiles/docker/daemon.json /etc/docker/
    echo "$(t "加载加速配置文件成功." "Mirror configuration file loaded.")"

    sudo systemctl daemon-reload
    sudo systemctl restart docker
    if [ $? -eq 0 ]; then
        echo "$(t "配置 docker 加速源成功." "Docker mirror source configured successfully.")"
    else
        echo "$(t "异常配置失败." "Failed to configure mirror source.")"
        exit
    fi
}

# 1.安装 docke 因国内限制了docker，国内安装docker的曲线救国方法，国外直接一键安装
echo "$(t "####################安装docker容器####################" "####################Install Docker Container####################")"    

if [ "$server_region" = "china" ]; then
    echo "$(t "国内安装docker容器" "Installing Docker container using China mirrors")"
    if [ "$software_manager" == "apt" ]; then
        echo "$(t "debian系docker容器安装" "Installing Docker on Debian-based system")"
        sudo apt-get -y install apt-transport-https ca-certificates curl software-properties-common gnupg
        sudo install -m 0755 -d /etc/apt/keyrings
        if [ "$ID" == "ubuntu" ]; then
            curl -fsSL https://mirrors.aliyun.com/docker-ce/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
            sudo chmod a+r /etc/apt/keyrings/docker.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://mirror.nju.edu.cn/docker-ce/linux/ubuntu \
            "$(. /etc/os-release && echo "$VERSION_CODENAME")" stable" | \
            sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

        elif [ "$ID" == "debian" ]; then
            curl -fsSL https://mirrors.aliyun.com/docker-ce/linux/debian/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
            sudo chmod a+r /etc/apt/keyrings/docker.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://mirror.nju.edu.cn/docker-ce/linux/debian \
            "$(. /etc/os-release && echo "$VERSION_CODENAME")" stable" | \
            sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
        fi
        sudo apt-get -y update
        sudo apt-get -y install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        sudo service docker start
        sudo systemctl enable docker.service
        
        groupadd docker
        if [[ "$auto_user" == "1" ]]; then
            sudo usermod -aG docker "$docker_username"
        else
            echo "$(t "当前执行脚本的用户是：$USER" "Current user running this script: $USER")"
            sleep 0.2
            read -ep "$(t "需要输入普通用户用于操作 docker 命令的用户名: " "Enter the regular user name for running docker commands: ")" docker_user
            sudo usermod -aG docker "$docker_user"
        fi

        # newgrp docker
        sudo apt install -y bash-completion

        docker_speed
        echo "$(t "docker 容器安装完成，请重启终端(桌面版系统需要重启系统才能普通用户使用docker命令!)" "Docker installation complete. Please restart the terminal (desktop systems require a reboot before regular users can use docker commands!)")"

    elif [ "$software_manager" == "yum" ]; then
        echo "$(t "centos系docker容器安装" "Installing Docker on CentOS-based system")"
        sudo yum install -y yum-utils device-mapper-persistent-data lvm2
        sudo yum-config-manager --add-repo https://mirrors.aliyun.com/docker-ce/linux/centos/docker-ce.repo
        sudo sed -i 's+download.docker.com+mirrors.aliyun.com/docker-ce+' /etc/yum.repos.d/docker-ce.repo
        sudo yum makecache --timer
        sudo yum install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        sudo service docker start
        sudo systemctl enable docker.service
        
        groupadd docker
        if [[ "$auto_user" == "1" ]]; then
            sudo usermod -aG docker "$docker_username"
        else
            echo "$(t "当前执行脚本的用户是：$USER" "Current user running this script: $USER")"
            sleep 0.2
            read -ep "$(t "需要输入普通用户用于操作 docker 命令的用户名: " "Enter the regular user name for running docker commands: ")" docker_user
            sudo usermod -aG docker "$docker_user"
        fi

        # newgrp docker
        sudo yum install -y bash-completion

        docker_speed
        echo "$(t "docker 容器安装完成，请重启终端(桌面版系统需要重启系统才能普通用户使用docker命令!)" "Docker installation complete. Please restart the terminal (desktop systems require a reboot before regular users can use docker commands!)")"

    else
        echo "$(t "版本不支持" "Unsupported version")"
        exit 1
    fi

elif [ "$server_region" = "foreign" ]; then
    echo "$(t "一键安装docker容器" "Installing Docker container with one click")"
    curl -fsSL https://get.docker.com -o get-docker.sh && bash get-docker.sh
    sudo service docker start
    sudo systemctl enable docker.service

    groupadd docker
    if [[ "$auto_user" == "1" ]]; then
        sudo usermod -aG docker "$docker_username"
    else
        echo "$(t "当前执行脚本的用户是：$USER" "Current user running this script: $USER")"
        sleep 0.2
        read -ep "$(t "需要输入普通用户用于操作 docker 命令的用户名: " "Enter the regular user name for running docker commands: ")" docker_user
        sudo usermod -aG docker "$docker_user"
    fi
    # sudo newgrp docker
    echo "$(t "docker容器安装完成" "Docker installation complete")"
fi

# 2.安装 docker-compose:
echo ""; echo ""
echo "$(t "####################docker-compose安装####################" "####################Install docker-compose####################")"
sudo $DIR_PATH/Docker_Correlation/docker_compose_install.sh
