#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-01-04 21:55:33
# @version     : bash
# @Update time :
# @Description : Linux系统初始化脚本程序(系统开荒)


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


# 定义变量
# 默认用户名、密码:
default_username="toluckykoi"
default_password="toluckykoi.123qwe"
FLAG_DOCKER=0
BT_PARAM=0

# 检查参数数量
if [ "$#" -eq 0 ]; then
    SHELL_USER="$default_username"
    SHELL_PASSWD="$default_password"
elif [ "$#" -eq 1 ] || [ "$#" -eq 2 ]; then
    # 获取参数
    SHELL_USER="$1"
    SHELL_PASSWD="$default_password"

    # 检查是否提供了新密码
    if [ "$#" -eq 2 ]; then
        SHELL_PASSWD="$2"
    else
        SHELL_PASSWD="$default_password"
    fi
else
    echo "$(t "用法： $0 [<用户名>] [<新密码>]" "Usage: $0 [<username>] [<new password>]")"
    exit 1
fi

# 脚本运行依赖 curl 命令
function install_curl() {
    echo ""; echo ""
    echo "$(t "####################安装 curl ####################" "#################### Install curl ####################")"
    if [ "$software_manager" == "apt" ]; then
        echo "$(t "apt: 安装 curl 软件" "apt: install curl software")"
        sudo apt update
        sudo apt install -y curl
        echo "$(t "已安装 curl" "curl installed")"
    
    elif [ "$software_manager" == "yum" ]; then
        echo "$(t "yum: 安装 curl 软件" "yum: install curl software")"
        sudo yum install -y curl
        echo "$(t "已安装 curl" "curl installed")"
    else
        echo "$(t "版本不支持." "Unsupported version.")"
        exit 1
    fi
}

#  执行权限确认,避免因权限不足设置失败
[ $(id -u) -gt 0 ] && echo "$(t "权限不足,请用root用户执行此脚本,不是root用户请使用 sudo xxx.sh 执行" "Permission denied. Please run this script as root, or use: sudo xxx.sh")" && exit 1

# 1、什么系统类型的服务器  2、服务器在哪里  3、桌面版还是服务器 4、是否中国时间 5、使用的软件管理器
ID=$(cat /etc/os-release | grep "^ID=" | awk -F '=' '{print $2}')
VERSION_ID=$(cat /etc/os-release | grep "^VERSION_ID=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')
architecture=$(uname -m)
DIR_PATH=$( cd "$( dirname "$(dirname "$(pwd)")" )" >/dev/null 2>&1 && pwd )
random_char=$(cat /dev/urandom | tr -dc 'a-z0-9' | fold -w 5 | head -n 1)

ORIGINAL_USER=$(logname 2>/dev/null || echo "$SUDO_USER")
USER_HOME_DIR=$(eval echo "~$ORIGINAL_USER")

# 检查架构
case "$(uname -m)" in
    x86_64)
        ARCH="amd64"
        ;;
    aarch64|arm64)
        ARCH="arm64"
        ;;
    *)
        echo "$(t "暂时不支持的 CPU 架构: $(uname -m)" "Unsupported CPU architecture: $(uname -m)")"
        echo "$(t "仅支持 x86_64 (AMD64) 和 aarch64 (ARM64)" "Only x86_64 (AMD64) and aarch64 (ARM64) are supported")"
        return 1
        ;;
esac

if command -v apt >/dev/null 2>&1; then
    software_manager=apt
elif command -v yum >/dev/null 2>&1; then
    software_manager=yum
else
    echo "$(t "未检测到apt、yum或dnf，请手动安装依赖" "apt, yum or dnf not detected. Please install dependencies manually.")"
    exit 1
fi

if [ -n "$DISPLAY" ] && xset q &> /dev/null; then
    display=true
else
    display=false
fi

echo "$(t "curl 命令检查..." "Checking curl command...")"
if command -v curl >/dev/null 2>&1; then
    echo "$(t "curl 命令存在，无需安装！" "curl is already installed, no installation needed!")"
else
    echo "$(t "未检测到 curl 命令，需要进行安装..." "curl not detected, installing...")"
    install_curl
fi

server_ip=$(curl -s https://ipinfo.io/ip)
server_country=$(curl -s https://ipinfo.io/$server_ip/country)
if [ "$server_country" = "CN" ]; then
    server_region=china
else
    server_region=foreign
fi

timezone=$(date +%Z)
if [ "$timezone" == "CST" ]; then
    time_zone=CST
else
    time_zone=UTC
fi

# 系统信息显示
echo $ID $VERSION_ID $architecture
current_script_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
current_script_path1="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
current_script_path="$current_script_path/logs"
[ ! -d "$current_script_path" ] && sudo -u "$(logname)" mkdir -p "$current_script_path"
RESULTFILE="$current_script_path/Linux_Init_Log-`date +%Y%m%d`.txt"
Linux_auto_scripts_path=$(dirname "$(cd "$(dirname "$0")" && pwd)")
auto_scripts_tools=$(dirname "$Linux_auto_scripts_path")

function date_info() {
    echo ""; echo ""
    # 如果是国外服务器的话，需要将 UTC 时间转换为 CST 时间
    # rm -rf /etc/localtime
    # ln -s /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
    if [ "$time_zone" == "UTC" ]; then
        echo "$(t "####################更换国内时间####################" "#################### Set China Timezone ####################")"
        sudo timedatectl set-timezone Asia/Shanghai
        timedatectl status
        date
        echo "$(t "UTC 时间转换为 CST 时间" "UTC time converted to CST")"
    else
        echo "$(t "CST 时间，无需更改！" "CST timezone, no change needed!")"
    fi
    
}


# sudo初始化：
function debian_sudo(){
    echo ""; echo ""
    if [ "$ID" == "debian" ]; then
        echo "$(t "####################sudo 相关配置####################" "#################### sudo Configuration ####################")"
        if command -v sudo >/dev/null 2>&1; then
            debian_sudo=sudo
            echo "$(t "sudo 已安装." "sudo is already installed.")"
        else
            echo "$(t "未检测到sudo，正在安装....." "sudo not detected, installing...")"
            apt install -y sudo
            echo "$(t "sudo 安装完成." "sudo installation complete.")"
        fi

        if [ "$ID" == "debian" ]; then
            NORMAL_USER=$(awk -F: '$3 >= 1000 && $1 != "nobody" && $3 < 65534 {print $1; exit}' /etc/passwd)
            if [ -z "$NORMAL_USER" ]; then
                echo "$(t "未找到普通用户, 无需配置 sudo." "No regular user found, no sudo configuration needed.")"
                exit 1
            fi
            
            su - $NORMAL_USER -c 'sudo -v'
            if [ $? -eq 0 ]; then
                echo "$(t "普通用户已有sudo 权限, 无需配置 sudo." "Regular user already has sudo permission, no configuration needed.")"
            else
                echo "$(t "正在配置普通用户 sudo 权限..." "Configuring sudo permission for regular user...")"
                # 创建 sudoers 规则文件（Debian/Ubuntu 使用 'sudo' 组，RHEL/CentOS 用 'wheel'）
                # 这里以 Debian/Ubuntu 为例：允许用户执行所有命令，需输密码
                RULE_FILE="/etc/sudoers.d/$NORMAL_USER"

                # 写入规则（使用 here-document + chmod 保证安全）
                cat > "$RULE_FILE" <<EOF
# Grant sudo access to user $NORMAL_USER
$NORMAL_USER ALL=(ALL:ALL) ALL
EOF
                # 必须设置权限为 0440（sudo 要求）
                chmod 440 "$RULE_FILE"

                echo "$(t "已授予用户 '$NORMAL_USER' sudo 权限（需输入密码）" "Granted sudo permission to user '$NORMAL_USER' (password required)")"
                echo "$(t "规则文件: $RULE_FILE" "Rule file: $RULE_FILE")"
            fi
        fi
    else
        echo "$(t "不是 Debian 系统，不需要配置！" "Not a Debian system, no configuration needed!")"
    fi
}

# docker加速
function docker_speed(){
    echo ""; echo ""
    echo "$(t "####################docker pull加速设置####################" "#################### Docker Pull Mirror Setup ####################")"
    sudo mkdir -p /etc/docker
    sudo cp $DIR_PATH/ConfigFiles/docker/daemon.json /etc/docker/
    echo "$(t "加载加速配置文件成功." "Mirror configuration file loaded successfully.")"

    sudo systemctl daemon-reload
    sudo systemctl restart docker
    if [ $? -eq 0 ]; then
        echo "$(t "配置 docker 加速源成功." "Docker mirror configured successfully.")"
    else
        echo "$(t "异常配置失败." "Configuration failed.")"
        exit
    fi
}

# 1、换源
function cn_yuan(){
    echo ""; echo ""
    $Linux_auto_scripts_path/Shell_Scripts_Correlation/change_source_mirror.sh "$server_region"
}

# 2、基础软件安装
function install_base_software() {
    echo ""; echo ""
    echo "$(t "####################安装基础软件####################" "#################### Install Base Software ####################")"
    if [ "$software_manager" == "apt" ]; then
        echo "$(t "apt: 安装基础软件" "apt: install base software")"
        sudo apt update
        sudo apt -y install lsb-release net-tools curl wget vim htop git unzip expect acct tar build-essential cmake gdb dos2unix tmux openssh-server gnupg2 ffmpeg
        sudo apt -y install libssl-dev libxcb-xinerama0 libglew-dev libxcb-cursor0 libxcb-cursor-dev ninja-build network-manager
        sudo apt -y install x11-xserver-utils bash-completion
        sudo apt -y install portaudio19-dev python3-pyaudio
        echo "$(t "已安装基础软件" "Base software installed")"
    
    elif [ "$software_manager" == "yum" ]; then
        echo "$(t "yum: 安装基础软件" "yum: install base software")"
        sudo yum update -y
        sleep 2
        sudo yum -y install net-tools gcc gcc-c++ kernel-devel cmake make curl wget vim git htop unzip psacct expect epel-release tar dos2unix tmux ffmpeg
        sudo yum install -y xset
        sudo yum install -y bash-completion bash-completion-extras
        echo "$(t "已安装基础软件" "Base software installed")"
    else
        echo "$(t "版本不支持" "Unsupported version")"
        exit 1
    fi
}

# bashrc 配置
function config_bashrc() {
    echo ""; echo ""
    echo "$(t "####################更换 bashrc 配置####################" "#################### Replace bashrc Configuration ####################")"
    if [ "$software_manager" == "apt" ] && [ "$ID" == "ubuntu" ]; then
        echo "$(t "ubuntu 复制 bashrc" "ubuntu: copy bashrc")"
        cp $DIR_PATH/ConfigFiles/linux/ubuntu/Ubuntu_user_.bashrc /home/$SHELL_USER/.bashrc
        cp $DIR_PATH/ConfigFiles/linux/ubuntu/Ubuntu_root_.bashrc /root/.bashrc

    elif [ "$software_manager" == "apt" ] && [ "$ID" == "debian" ]; then
        echo "$(t "debian 复制 bashrc" "debian: copy bashrc")"
        cp $DIR_PATH/ConfigFiles/linux/debian/Debian_user_.bashrc /home/$SHELL_USER/.bashrc
        cp $DIR_PATH/ConfigFiles/linux/debian/Debian_root_.bashrc /root/.bashrc

    elif [ $software_manager == "yum" ] && [ $ID == '"centos"' ]; then
        if [ "$VERSION_ID" == "7" ]; then
            echo "$(t "centos 复制 bashrc" "centos: copy bashrc")"
            cp $DIR_PATH/ConfigFiles/linux/centos/Centos_user_.bashrc /home/$SHELL_USER/.bashrc
            cp $DIR_PATH/ConfigFiles/linux/centos/Centos_root_.bashrc /root/.bashrc
            
        else
            echo "$(t "版本不支持" "Unsupported version")"
            exit 1
        fi

    else
        echo "$(t "版本不支持" "Unsupported version")"
    
    fi
}
function config_bashrc_procedure() {
    echo ""; echo ""
    sleep 0.3
    read -ep "$(t "需要更换 bashrc 配置的用户：" "User whose bashrc will be replaced: ")" BASHRC_USER
    echo "$(t "####################更换 bashrc 配置####################" "#################### Replace bashrc Configuration ####################")"
    if [ "$software_manager" == "apt" ] && [ "$ID" == "ubuntu" ]; then
        echo "$(t "ubuntu 复制 bashrc" "ubuntu: copy bashrc")"
        cp $DIR_PATH/ConfigFiles/linux/ubuntu/Ubuntu_user_.bashrc /home/$BASHRC_USER/.bashrc
        cp $DIR_PATH/ConfigFiles/linux/ubuntu/Ubuntu_root_.bashrc /root/.bashrc

    elif [ "$software_manager" == "apt" ] && [ "$ID" == "debian" ]; then
        echo "$(t "debian 复制 bashrc" "debian: copy bashrc")"
        cp $DIR_PATH/ConfigFiles/linux/debian/Debian_user_.bashrc /home/$BASHRC_USER/.bashrc
        cp $DIR_PATH/ConfigFiles/linux/debian/Debian_root_.bashrc /root/.bashrc

    elif [ "$software_manager" == "yum" ] && [ $ID == '"centos"' ]; then
        if [ $VERSION_ID == 7 ]; then
            echo "$(t "centos 复制 bashrc" "centos: copy bashrc")"
            cp $DIR_PATH/ConfigFiles/linux/centos/Centos_user_.bashrc /home/$BASHRC_USER/.bashrc
            cp $DIR_PATH/ConfigFiles/linux/centos/Centos_root_.bashrc /root/.bashrc
            
        else
            echo "$(t "版本不支持" "Unsupported version")"
            exit 1
        fi

    else
        echo "$(t "版本不支持" "Unsupported version")"
        echo $software_manager $ID $VERSION_ID
    
    fi
}

# 3、系统基础配置
function config_system() {
    echo ""; echo ""
    echo "$(t "####################对系统进行修改配置####################" "#################### Modify System Configuration ####################")"
    if [ "$display" == 'true' ]; then
        echo "$(t "桌面系统环境，将为桌面环境进行配置..." "Desktop environment detected, applying desktop configuration...")"

    else
        echo "$(t "服务器环境，需要进行以下配置：" "Server environment detected, applying the following configuration:")"
        hostnamectl set-hostname "${ID}-${random_char}"
        echo "127.0.0.1 ${ID}-${random_char}" >> /etc/hosts

        # cloud_file_path="/etc/cloud/cloud.cfg"
        # if [ -f "$cloud_file_path" ]; then
        #     echo "文件 $cloud_file_path 存在，删除对应配置！"
        #     sudo rm /etc/cloud/cloud.cfg
        #     echo "指定的行已从配置文件中删除。"
        # else
        #     echo "文件 $cloud_file_path 不存在不需要配置."
        # fi

        if [ "$software_manager" == "apt" ]; then
            echo "$(t "debian 系特有配置" "Debian-specific configuration")"
            sudo useradd -m $SHELL_USER -s /bin/bash
            echo $SHELL_USER:$SHELL_PASSWD | sudo chpasswd
            if [ $? -eq 0 ]; then
                echo "$(t "密码已成功更新。" "Password updated successfully.")"
            else
                echo "$(t "密码更新失败。" "Password update failed.")"
                exit
            fi

            # 管理员身份
            echo "$SHELL_USER  ALL=(ALL) NOPASSWD:ALL" | tee /etc/sudoers.d/$SHELL_USER
            sed -i 's/PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
            sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
            sed -i "s/^Port 22/Port 32200/" /etc/ssh/sshd_config
            sed -i "s/^#Port 22/Port 32200/" /etc/ssh/sshd_config
            cat /etc/ssh/sshd_config | grep "Port\ "
            service sshd restart


        elif [ "$software_manager" == "yum" ]; then
            echo "$(t "centos 系特有配置" "CentOS-specific configuration")"
            sudo useradd $SHELL_USER
            echo $SHELL_USER:$SHELL_PASSWD | sudo chpasswd
            if [ $? -eq 0 ]; then
                echo "$(t "密码已成功更新。" "Password updated successfully.")"
            else
                echo "$(t "密码更新失败。" "Password update failed.")"
                exit
            fi

            # 管理员身份
            echo "$SHELL_USER  ALL=(ALL) NOPASSWD:ALL" | tee /etc/sudoers.d/$SHELL_USER
            sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
            awk "/Port\ /" /etc/ssh/sshd_config
            sed -i "17s/#Port 22/Port 22/g" /etc/ssh/sshd_config
            awk "/Port\ /" /etc/ssh/sshd_config
            sed -i "17s/Port 22/Port 32200/g" /etc/ssh/sshd_config
            cat /etc/ssh/sshd_config|grep "Port\ "
            service sshd restart
            #firewall-cmd --zone=public --add-port=32200/tcp --permanent

        else
            echo "$(t "版本不支持" "Unsupported version")"
            exit 1
        fi

        # 初始化完用户后创建用户文件存放文件夹
        mkdir -p /home/$SHELL_USER/Documents
        mkdir -p /home/$SHELL_USER/Downloads
        mkdir -p /home/$SHELL_USER/Temp

        sudo chown -R $SHELL_USER:$SHELL_USER /home/$SHELL_USER/Documents
        sudo chown -R $SHELL_USER:$SHELL_USER /home/$SHELL_USER/Downloads
        sudo chown -R $SHELL_USER:$SHELL_USER /home/$SHELL_USER/Temp

        sudo chown -R $SHELL_USER:$SHELL_USER $current_script_path
    fi
}

# 4、docker安装
function install_docker() {
    echo ""; echo ""
    $auto_scripts_tools/Docker_Correlation/docker_install.sh "$server_region" "$FLAG_DOCKER" "$SHELL_USER"
}

# 5、宝塔面板安装
function install_bt() {
    BT_PARAM=1
    echo ""; echo ""
    echo "$(t "####################安装宝塔面板####################" "#################### Install Baota Panel ####################")"
    echo ""

    while true; do
        # 版本选择菜单
        echo "========================================"
        echo "$(t "         宝塔面板版本选择菜单" "         Baota Panel Version Menu")"
        echo "========================================"
        echo "$(t "1) 正式版：11.5.0" "1) Official: 11.5.0")"
        echo "$(t "2) 稳定版：10.0.0" "2) Stable: 10.0.0")"
        echo "$(t "--- 历史版本 ---" "--- Legacy Versions ---")"
        echo "$(t "3) 9.6.0（正式版）" "3) 9.6.0 (Official)")"
        echo "$(t "4) 9.5.0（正式版）" "4) 9.5.0 (Official)")"
        echo "$(t "5) 9.0.0（稳定版）" "5) 9.0.0 (Stable)")"
        echo "$(t "0) 退出" "0) Exit")"
        echo "========================================"
        echo -n "$(t "请选择版本 [0-5]: " "Select version [0-5]: ")"
        read -r choice

        # 根据选择执行对应命令
        case "$choice" in
            1)
                version="11.8.0"
                echo "$(t ">>> 正在安装正式版 ${version} ..." ">>> Installing official release ${version} ...")"
                if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_panel.sh;else wget -O install_panel.sh https://download.bt.cn/install/install_panel.sh;fi;bash install_panel.sh ed8484bec <<EOF
y
EOF
                break
                ;;
            2)
                version="10.0.0"
                echo "$(t ">>> 正在安装稳定版 ${version} ..." ">>> Installing stable release ${version} ...")"
                url=https://download.bt.cn/install/installStable.sh;if [ -f /usr/bin/curl ];then curl -sSO $url;else wget -O installStable.sh $url;fi;bash installStable.sh ed8484bec <<EOF
y
EOF
                break
                ;;
            3)
                version="9.6.0"
                echo "$(t ">>> 正在安装正式版 ${version} ..." ">>> Installing official release ${version} ...")"
                if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_nearest.sh;else wget -O install_nearest.sh https://download.bt.cn/install/install_nearest.sh;fi;bash install_nearest.sh latest960 <<EOF
y
EOF
                break
                ;;
            4)
                version="9.5.0"
                echo "$(t ">>> 正在安装正式版 ${version} ..." ">>> Installing official release ${version} ...")"
                if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_second_nearest.sh;else wget -O install_second_nearest.sh https://download.bt.cn/install/install_second_nearest.sh;fi;bash install_second_nearest.sh latest950 <<EOF
y
EOF
                break
                ;;
            5)
                version="9.0.0"
                echo "$(t ">>> 正在安装稳定版 ${version} ..." ">>> Installing stable release ${version} ...")"
                if [ -f /usr/bin/curl ];then curl -sSO https://download.bt.cn/install/install_second_nearest.sh;else wget -O install_second_nearest.sh https://download.bt.cn/install/install_second_nearest.sh;fi;bash install_second_nearest.sh latest950 <<EOF
y
EOF
                break
                ;;
            0)
                echo "$(t "已退出" "Exited")"
                exit 0
                ;;
            *)
                echo "$(t "错误：无效选择，请输入 0-5 之间的数字" "Error: invalid choice, please enter a number between 0 and 5")"
                echo ""
                ;;
        esac
    done

}

# 5、虚拟内存设置
function virtual_memory() {
    echo ""; echo ""
    swap_info=$(free -m | grep Swap)
    total_swap=$(echo "$swap_info" | awk '{print $2}')
    # 检查交换空间是否大于0
    if [ "$total_swap" -gt 0 ]; then
        echo "$(t "已启用虚拟内存（swap），总大小: $total_swap MB" "Virtual memory (swap) is enabled with total size: $total_swap MB")"
        swap_info=$(swapon -s)
        echo "$(t "当前 swap 分区和文件:" "Current swap partitions and files:")"
        echo "$swap_info"
    else
        echo "$(t "未启用虚拟内存（swap）。" "Virtual memory (swap) is not enabled.")"
        echo "$(t "####################设置虚拟内存####################" "#################### Configure Virtual Memory ####################")"
        sudo dd if=/dev/zero of=/swapfile bs=256M count=16
        # count的大小就是增加的swap空间的大小，256M是块大小，所以空间大小是bs*count=1024MB
        sudo mkswap /swapfile
        sudo chmod 0600 /swapfile
        sudo swapon /swapfile
        echo "/swapfile swap swap defaults 0 0" >> /etc/fstab
        free -h
        sleep 2
    fi
}

# 6、neofetch
function neofetch_install() {
    echo ""; echo ""
    echo "$(t "####################neofetch安装####################" "#################### Install neofetch ####################")"
    # 如何在Linux或类unix系统上安装neofetch
    # wget -c https://github.com/dylanaraps/neofetch/archive/master.zip
    # unzip master.zip
    cd $current_script_path1/neofetch
    pwd
    sudo make install
    neofetch
}

# 7、防火墙
function firewall_install() {
    echo ""; echo ""
    echo "$(t "####################防火墙配置####################" "#################### Firewall Configuration ####################")"
    if [ $BT_PARAM == 1 ]; then
        echo "$(t "已安装宝塔面板，不进行防火墙设置，以防止出现冲突！" "Baota Panel is installed; skipping firewall setup to avoid conflicts!")"

    else
        if [ "$software_manager" == "apt" ]; then
        echo "$(t "Debian系列防火墙安装脚本执行中..." "Running Debian firewall installation script...")"
        sudo apt install -y ufw
        sudo ufw enable <<EOF
y
EOF
        sudo ufw allow 32200
        sudo ufw reload
        sudo ufw status verbose
        echo "$(t "防火墙配置完成！！！" "Firewall configuration complete!!!")"

    elif [ "$software_manager" == "yum" ]; then
        echo "$(t "CentOS系列防火墙安装脚本执行中..." "Running CentOS firewall installation script...")"
        sudo yum -y install iptables
        sudo yum -y install iptables-services
        sudo systemctl start iptables.service
        sudo systemctl enable iptables.service
        sudo systemctl status iptables.service

        sudo iptables -F
        sudo iptables -A INPUT -p tcp --dport 32200 -j ACCEPT
        
        # 保存iptables规则
        sudo service iptables save

        # 重启iptables服务
        sudo service iptables stop
        sudo service iptables start

        sudo iptables -L
        echo "$(t "防火墙配置完成！！！" "Firewall configuration complete!!!")"

        # iptables 比较复杂，后期得改进

    else
        echo "$(t "适配中..." "Adaptation in progress...")"

    fi
fi 
}


function python3_install(){
    echo ""; echo ""
    echo "$(t "一般 Linux 中已经自带有 Python2 和 Python3，不建议再自行安装其他版本的 Python；可以安装 Anaconda3 或者 Miniconda3 和使用 Python 的虚拟环境！" "Most Linux systems already include Python2 and Python3. Installing other Python versions manually is not recommended; consider Anaconda3 or Miniconda3 and Python virtual environments instead!")"
    echo "$(t "以下安装 Python 是编译的方式安装，安装时间比较长！" "The following Python installation compiles from source and takes a long time!")"
    read -ep "$(t "特殊使用非要安装 Python(yes/no)：" "Really need to install Python for special use (yes/no): ")" option
    if [ "$option" == "yes" ]; then
        echo "$(t "####################Python3.8.8安装####################" "#################### Install Python 3.8.8 ####################")"
        if [ "$software_manager" == "apt" ]; then
            sudo apt install -y build-essential zlib1g-dev libncurses5-dev libgdbm-dev libnss3-dev libssl-dev libsqlite3-dev libreadline-dev libffi-dev llvm curl libbz2-dev python-dev
            sudo apt install -y gcc make tar
        elif [ "$software_manager" == "yum" ]; then
            sudo yum -y install zlib-devel bzip2-devel openssl-devel ncurses-devel sqlite-devel readline-devel tk-devel gdbm-devel xz-devel libffi-devel gcc make
        else
            echo "$(t "适配中..." "Adaptation in progress...")"
            exit 1
        fi
        if [ $? -eq 0 ]; then
            mkdir -p /tmp/python3.x && cd /tmp/python3.x
            wget -c https://www.python.org/ftp/python/3.8.8/Python-3.8.8.tgz
            tar -zxvf Python-3.8.8.tgz
            cd Python-3.8.8
            ./configure --prefix=/usr/local/python388
            make && make install
            ln -s /usr/local/python388/bin/python3.8 /usr/bin/python38
            ln -s /usr/local/python388/bin/pip3 /usr/bin/pip38
        fi
    else
        echo "$(t "不进行 Python3 安装！" "Skipping Python3 installation!")"
        exit 1
    fi
}


function centos7_yuan(){
    echo "$(t "Centos 7 停服手动更换源！" "CentOS 7 is EOL; switching repository manually!")"
    sudo cp -a /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak
    sudo cp $DIR_PATH/ConfigFiles/linux/centos/huawei-CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo
    sudo yum clean all
    sudo yum makecache
    echo "$(t "已更换镜像源" "Mirror source changed")"
}

# 禁 ping 设置
function enjoin_ping() {
    echo ""; echo ""
    echo "$(t "####################禁 ping 设置####################" "#################### Disable Ping Setup ####################")"
    if [ "$display" == 'true' ]; then
        echo "$(t "桌面端环境，不设置禁 ping！" "Desktop environment, skipping ping disable!")"
    else
        if [ $BT_PARAM == 1 ]; then
                echo "$(t "已安装宝塔面板，不进行设置禁 ping，以防止出现冲突！" "Baota Panel is installed; skipping ping disable to avoid conflicts!")"
            else
                echo -e "\nnet.ipv4.icmp_echo_ignore_all=1\n" >>  /etc/sysctl.conf
                sysctl -p
                echo "$(t "设置禁 ping，成功！" "Ping disabled successfully!")"
        fi
    fi
}

function user_dirs_update() {
    if ! command -v xdg-user-dirs-gtk-update &> /dev/null; then
        echo "$(t "xdg-user-dirs-gtk-update 未安装，正在安装..." "xdg-user-dirs-gtk-update is not installed, installing...")"
        
        # 检查发行版类型（主要支持 Debian/Ubuntu 系）
        if [ -f /etc/debian_version ]; then
            sudo apt update
            sudo apt install -y xdg-user-dirs-gtk
        elif [ -f /etc/redhat-release ] || [ -f /etc/fedora-release ] || command -v dnf &> /dev/null; then
            # RHEL / CentOS / Fedora
            if command -v dnf &> /dev/null; then
                sudo dnf install -y xdg-user-dirs-gtk
            else
                sudo yum install -y xdg-user-dirs-gtk
            fi
        elif [ -f /etc/arch-release ]; then
            sudo pacman -Sy --noconfirm xdg-user-dirs-gtk
        else
            echo "$(t "未知发行版，请手动安装 'xdg-user-dirs-gtk' 包。" "Unknown distribution, please install the 'xdg-user-dirs-gtk' package manually.")"
            exit 1
        fi        
    fi
    
    original_user=$(logname 2>/dev/null || echo "$SUDO_USER")
    home_dir=$(eval echo "~$original_user")

    CONFIG_FILE="$home_dir/.config/user-dirs.dirs"

    if [ ! -f "$CONFIG_FILE" ]; then
        echo "$(t "$CONFIG_FILE 不存在，正在生成默认配置..." "$CONFIG_FILE does not exist, generating default configuration...")"
        sudo -u "$original_user" HOME="$home_dir" LANG=en_US xdg-user-dirs-update
    fi

    if [ -d "$home_dir/下载" ] || [ -d "$home_dir/文档" ]; then
        echo "$(t "用户目录存在中文路径，将修改为英文路径！" "Chinese directory names found, converting to English paths!")"
        sudo -u "$original_user" HOME="$home_dir" LANG=en_US xdg-user-dirs-gtk-update
        echo "$(t "用户目录更新完成." "User directories updated.")"
    else
        echo "$(t "用户目录不存在中文路径，无需修改." "No Chinese directory names found, no changes needed.")"
    fi
}

function desktop_software_install() {
    echo ""; echo ""
    echo "$(t "####################桌面软件安装####################" "#################### Desktop Software Installation ####################")"
    cd /tmp
    if [ "$software_manager" == "apt" ]; then
        echo "$(t "使用 apt 包管理器安装桌面软件（架构: $ARCH）..." "Installing desktop software with apt (arch: $ARCH)...")"

        # apt 方式安装
        sudo apt update
        sudo apt install -y gedit

        # deb 包方式安装（vscode/conda）
        if [ "$ARCH" == "amd64" ]; then
            VSCODE_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/code_1.109.4-1771257466_amd64.deb"
            CONDA_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/Miniconda3-latest-Linux-x86_64.sh"
        elif [ "$ARCH" == "arm64" ]; then
            VSCODE_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/code_1.109.4-1771257672_arm64.deb"
            CONDA_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/Miniconda3-latest-Linux-aarch64.sh"
        fi

        echo "$(t "正在下载 VSCode ($ARCH)..." "Downloading VSCode ($ARCH)...")"
        if wget -q -O vscode.deb "$VSCODE_URL"; then
            echo "$(t "VSCode 下载成功，正在安装..." "VSCode downloaded successfully, installing...")"
            sudo DEBIAN_FRONTEND=noninteractive apt install -y --no-install-recommends ./vscode.deb
            rm -f ./vscode.deb
            echo "$(t "VSCode 安装完成！" "VSCode installation complete!")"

            sleep 2
            echo "$(t "正在安装 VSCode 常用插件..." "Installing common VSCode extensions...")"

            # 获取原始用户
            original_user=$(logname 2>/dev/null || echo "$SUDO_USER")
            home_dir=$(eval echo "~$original_user")
            USER_DATA_DIR="$home_dir/.vscode"

            # 插件列表
            extensions=(
                "MS-CEINTL.vscode-language-pack-zh-hans"
                "ms-python.python"
                "ms-python.vscode-pylance"
                "ms-python.debugpy"
                "ms-python.vscode-python-envs"
                "ms-vscode.cpptools"
                "franneck94.c-cpp-runner"
                "twxs.cmake"
                "ms-vscode.cmake-tools"
                "Alibaba-Cloud.tongyi-lingma"
                "mhutchie.git-graph"
                "techer.open-in-browser"
                "redhat.vscode-xml"
                "redhat.vscode-yaml"
                "formulahendry.code-runner"
            )

            for ext in "${extensions[@]}"; do
                echo "$(t "→ 安装插件: $ext" "→ Installing extension: $ext")"
                sudo -u "$original_user" HOME="$home_dir" \
                    XDG_CONFIG_HOME="$home_dir/.config" \
                    code --user-data-dir="$USER_DATA_DIR" --install-extension "$ext" --force
            done
        else
            echo "$(t "VSCode 下载失败，请检查网络或 URL。" "VSCode download failed. Please check your network or URL.")"
        fi

        echo "$(t "正在下载 conda..." "Downloading conda...")"
        wget -q -O conda.sh "$CONDA_URL"
        echo "$(t "conda 下载成功，正在安装..." "conda downloaded successfully, installing...")"
        chmod +x ./conda.sh
        sudo -u "$original_user" HOME="$home_dir" ./conda.sh -b -p "$home_dir/miniconda3"
        rm -f ./conda.sh

        # conda 配置
        echo "$(t "正在配置 conda..." "Configuring conda...")"
        BASHRC="$USER_HOME_DIR/.bashrc"
        CONDA_PATH="${USER_HOME_DIR}/miniconda3"

        if grep -q "conda initialize" "$BASHRC"; then
            echo "$(t "✓ .bashrc 已包含 conda initialize" "✓ .bashrc already contains conda initialize")"
        
        else
            echo "$(t "✗ .bashrc 未检测到 conda initialize，正在添加..." "✗ conda initialize not found in .bashrc, adding...")"

            CONDA_INIT_CODE=$(cat <<'EOF'
# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('$CONDA_PATH/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$CONDA_PATH/etc/profile.d/conda.sh" ]; then
        . "$CONDA_PATH/etc/profile.d/conda.sh"
    else
        export PATH="$CONDA_PATH/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<
EOF
)
            CONDA_INIT_CODE="${CONDA_INIT_CODE//\$CONDA_PATH/$CONDA_PATH}"

            # 添加到.bashrc末尾
            echo "" >> "$BASHRC"
            echo "$CONDA_INIT_CODE" >> "$BASHRC"
            echo "" >> "$BASHRC"
            echo "" >> "$BASHRC"

            echo "$(t "✓ conda initialize 已添加到 $BASHRC" "✓ conda initialize added to $BASHRC")"
        fi

    elif [ "$software_manager" == "yum" ]; then
        echo "$(t "使用 yum 安装桌面软件（架构: $ARCH）..." "Installing desktop software with yum (arch: $ARCH)...")"

        # yum 方式安装
        sudo yum update
        sudo yum install -y gedit

        # rpm 包方式安装
         if [ "$ARCH" == "amd64" ]; then
            VSCODE_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/code-1.109.4-1771257509.el8.x86_64.rpm"
            CONDA_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/Miniconda3-latest-Linux-x86_64.sh"
        elif [ "$ARCH" == "arm64" ]; then
            VSCODE_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/code-1.109.4-1771257718.el8.aarch64.rpm"
            CONDA_URL="http://web.808066.xyz:200/d/Linux_software/%E7%BC%96%E7%A8%8B_%E5%BC%80%E5%8F%91%E8%BD%AF%E4%BB%B6/Miniconda3-latest-Linux-aarch64.sh"
        fi

        echo "$(t "正在下载 VSCode ($ARCH)..." "Downloading VSCode ($ARCH)...")"
        if wget -q -O vscode.rpm "$VSCODE_URL"; then
            echo "$(t "VSCode 下载成功，正在安装..." "VSCode downloaded successfully, installing...")"
            sudo yum localinstall -y ./vscode.rpm
            rm -f ./vscode.rpm
            echo "$(t "VSCode 安装完成！" "VSCode installation complete!")"

            sleep 2
            echo "$(t "正在安装 VSCode 常用插件..." "Installing common VSCode extensions...")"

            # 获取原始用户
            original_user=$(logname 2>/dev/null || echo "$SUDO_USER")
            home_dir=$(eval echo "~$original_user")
            USER_DATA_DIR="$home_dir/.vscode"

            # 插件列表
            extensions=(
                "MS-CEINTL.vscode-language-pack-zh-hans"
                "ms-python.python"
                "ms-python.vscode-pylance"
                "ms-python.debugpy"
                "ms-python.vscode-python-envs"
                "ms-vscode.cpptools"
                "franneck94.c-cpp-runner"
                "twxs.cmake"
                "ms-vscode.cmake-tools"
                "Alibaba-Cloud.tongyi-lingma"
                "mhutchie.git-graph"
                "techer.open-in-browser"
                "redhat.vscode-xml"
                "redhat.vscode-yaml"
                "formulahendry.code-runner"
            )

            for ext in "${extensions[@]}"; do
                echo "$(t "→ 安装插件: $ext" "→ Installing extension: $ext")"
                sudo -u "$original_user" HOME="$home_dir" \
                    XDG_CONFIG_HOME="$home_dir/.config" \
                    code --user-data-dir="$USER_DATA_DIR" --install-extension "$ext" --force
            done
        else
            echo "$(t "VSCode 下载失败，请检查网络或 URL。" "VSCode download failed. Please check your network or URL.")"
        fi

        echo "$(t "正在下载 conda..." "Downloading conda...")"
        wget -q -O conda.sh "$CONDA_URL"
        echo "$(t "conda 下载成功，正在安装..." "conda downloaded successfully, installing...")"
        chmod +x ./conda.sh
        sudo -u "$original_user" HOME="$home_dir" ./conda.sh -b -p "$home_dir/miniconda3"
        rm -f ./conda.sh

        # conda 配置
        echo "$(t "正在配置 conda..." "Configuring conda...")"
        BASHRC="$USER_HOME_DIR/.bashrc"
        CONDA_PATH="${USER_HOME_DIR}/miniconda3"

        if grep -q "conda initialize" "$BASHRC"; then
            echo "$(t "✓ .bashrc 已包含 conda initialize" "✓ .bashrc already contains conda initialize")"
        
        else
            echo "$(t "✗ .bashrc 未检测到 conda initialize，正在添加..." "✗ conda initialize not found in .bashrc, adding...")"

            CONDA_INIT_CODE=$(cat <<'EOF'
# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('$CONDA_PATH/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "$CONDA_PATH/etc/profile.d/conda.sh" ]; then
        . "$CONDA_PATH/etc/profile.d/conda.sh"
    else
        export PATH="$CONDA_PATH/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<
EOF
)
            CONDA_INIT_CODE="${CONDA_INIT_CODE//\$CONDA_PATH/$CONDA_PATH}"

            # 添加到.bashrc末尾
            echo "" >> "$BASHRC"
            echo "$CONDA_INIT_CODE" >> "$BASHRC"
            echo "" >> "$BASHRC"
            echo "" >> "$BASHRC"

            echo "$(t "✓ conda initialize 已添加到 $BASHRC" "✓ conda initialize added to $BASHRC")"
        fi

        echo "$(t "桌面端软件安装完成." "Desktop software installation complete.")"

    else
        echo "$(t "该 Linux 系统软件安装方式适配中..." "Software installation for this Linux system is being adapted...")"
    fi
}


function procedure() {
    while true; do
        clear
        echo -e "$LINE_SEP"
        echo -e "  \033[1m       Linux_Init_Script\033[0m"
        echo -e "  \033[32m$(t " 分步骤初始化进行中，请选择需要初始化的选项......" " Step-by-step initialization; choose an option to run...")\033[0m"
        echo -e "$LINE_SEP"
        echo "$(t " 1. ◎ 修改时间：UTC → CST" " 1. ◎ Change timezone: UTC → CST")"
        echo "$(t " 2. ◎ Debian sudo 初始化" " 2. ◎ Debian sudo initialization")"
        echo "$(t " 3. ◎ Docker pull 加速配置" " 3. ◎ Configure Docker pull mirror")"
        echo "$(t " 4. ◎ 更换系统镜像源（国内/国外自动判断）" " 4. ◎ Change system mirror (auto-detect domestic/overseas)")"
        echo "$(t " 5. ◎ 安装基础软件包" " 5. ◎ Install base software packages")"
        echo "$(t " 6. ◎ 替换指定用户的 .bashrc 配置" " 6. ◎ Replace .bashrc for a specified user")"
        echo "$(t " 7. ◎ 修改系统级配置（仅服务器）" " 7. ◎ Modify system-level config (server only)")"
        echo "$(t " 8. ◎ 安装 Docker 容器" " 8. ◎ Install Docker")"
        echo "$(t " 9. ◎ 安装宝塔面板（BT）" " 9. ◎ Install Baota Panel (BT)")"
        echo "$(t "10. ◎ 设置 4GB 虚拟内存（swap）" "10. ◎ Set up 4GB virtual memory (swap)")"
        echo "$(t "11. ◎ 安装 neofetch（系统信息展示）" "11. ◎ Install neofetch (system info display)")"
        echo "$(t "12. ◎ 配置防火墙（开放 32200 端口）" "12. ◎ Configure firewall (open port 32200)")"
        echo "$(t "13. ◎ CentOS 7 停服后手动换源" "13. ◎ Manually change mirrors for EOL CentOS 7")"
        echo "$(t "14. ◎ 服务器启用禁 ping" "14. ◎ Disable ping on server")"
        echo "$(t " q. ◎ 返回主菜单 / 退出" " q. ◎ Return to main menu / Exit")"
        echo -e "$LINE_SEP"
        
        sleep 0.5
        read -ep "$(t "请选择操作编号 [1-14 或 q]: " "Select an option [1-14 or q]: ")" num

        case "$num" in
            1)  date_info ;;
            2)  debian_sudo ;;
            3)  docker_speed ;;
            4)  cn_yuan ;;
            5)  install_base_software ;;
            6)  config_bashrc_procedure ;;
            7)  config_system ;;
            8)  install_docker ;;
            9)  install_bt ;;
            10) virtual_memory ;;
            11) neofetch_install ;;
            12) firewall_install ;;
            13) centos7_yuan ;;
            14) enjoin_ping ;;
            q|Q) 
                echo "$(t "已退出分步初始化模式。" "Exited step-by-step initialization mode.")"
                return 0
                ;;
            *)
                echo "$(t "无效选项：'$num'，请重新选择。" "Invalid option: '$num', please choose again.")"
                sleep 1
                ;;
        esac

        break
    done
}

function init_all() {
    clear
    echo -e "$LINE_SEP"
    echo -e "  \033[1m       Linux_Init_Script\033[0m"
    echo -e "  \033[32m$(t "   完整初始化（服务器专用）即将执行以下操作：" "   Full initialization (server only) will perform the following:")\033[0m"
    echo -e "$LINE_SEP"
    echo "$(t "  1. 将系统时间设为 CST（如需）" "  1. Set system timezone to CST (if needed)")"
    echo "$(t "  2. 初始化 Debian 系统的 sudo 配置（如适用）" "  2. Initialize sudo configuration on Debian (if applicable)")"
    echo "$(t "  3. 更换软件源为国内镜像（根据 IP 自动判断）" "  3. Switch software mirrors to China mirrors (auto-detected by IP)")"
    echo "$(t "  4. 安装基础软件包（vim/git/tmux/openssh-server 等）" "  4. Install base packages (vim/git/tmux/openssh-server, etc.)")"
    echo "$(t "  5. 创建新用户并配置 SSH（禁用 root 登录，改用 32200 端口）" "  5. Create a new user and configure SSH (disable root login, use port 32200)")"
    echo "$(t "  6. 替换 .bashrc 配置文件" "  6. Replace .bashrc configuration file")"
    echo "$(t "  7. 设置 4GB 虚拟内存（若未启用 swap）" "  7. Set up 4GB virtual memory (if swap is not enabled)")"
    echo "$(t "  8. 询问是否安装宝塔面板或 Docker" "  8. Ask whether to install Baota Panel or Docker")"
    echo "$(t "  9. 配置防火墙（安装了宝塔不自动配置）" "  9. Configure firewall (skipped automatically if Baota is installed)")"
    echo "$(t " 10. 启用禁 ping（提升安全性）" " 10. Disable ping (improves security)")"
    echo "$(t " 11. 安装 neofetch 展示系统信息" " 11. Install neofetch to display system information")"
    echo -e "$LINE_SEP"

    sleep 0.5
    while true; do
        echo -n "$(t "是否确认执行完整服务器初始化？(yes/no): " "Confirm full server initialization? (yes/no): ")"
        read confirm
        case "${confirm,,}" in
            yes|y)
                break
                ;;
            no|n)
                echo "$(t "已取消完整初始化。" "Full initialization cancelled.")"
                return 0
                ;;
            "")
                echo "$(t "输入不能为空，请输入 yes 或 no。" "Input cannot be empty. Please enter yes or no.")"
                ;;
            *)
                echo "$(t "无效输入，请输入 yes 或 no。" "Invalid input. Please enter yes or no.")"
                ;;
        esac
    done

    # ========== 正式开始执行 ==========
    date_info
    debian_sudo
    cn_yuan
    install_base_software
    config_system
    config_bashrc
    virtual_memory

    sleep 0.2
    read -ep "$(t "是否进行安装宝塔面板？(如果安装了宝塔将不会自动安装 docker，会有冲突！) (yes/no): " "Install Baota Panel? (If Baota is installed, Docker will not be installed automatically to avoid conflicts!) (yes/no): ")" letter
    if [ "$letter" == "yes" ]; then
        install_bt
    else
        sleep 0.2
        read -ep "$(t "是否进行安装 Docker？(yes/no): " "Install Docker? (yes/no): ")" letter2
        if [ "$letter2" == "yes" ]; then
            FLAG_DOCKER=1
            install_docker
        else
            echo "$(t "跳过安装 Docker！" "Skipping Docker installation!")"
        fi
    fi

    firewall_install
    enjoin_ping
    neofetch_install
}

function desktop_init(){
    clear
    echo -e "$LINE_SEP"
    echo -e "  \033[1m       Linux_Init_Script\033[0m"
    echo -e "  \033[32m$(t "   桌面初始化程序即将执行以下操作：" "   Desktop initialization will perform the following:")\033[0m"
    echo -e "$LINE_SEP"
    echo "$(t "  1. 更新用户目录（如将“下载”改为“Downloads”等）" "  1. Update user directories (e.g. change Chinese directory names to Downloads, etc.)")"
    echo "$(t "  2. 更换系统软件源为国内镜像（自动判断是否需要进行更换）" "  2. Switch system mirrors to China mirrors (auto-detect whether needed)")"
    echo "$(t "  3. 安装基础软件包（如 vim\git\unzip\wget 等）" "  3. Install base packages (e.g. vim, git, unzip, wget, etc.)")"
    echo "$(t "  4. 更新 .bashrc 配置（需手动输入目标用户名）" "  4. Update .bashrc configuration (enter target username manually)")"
    echo "$(t "  5. 安装常用桌面软件（如 gedit\vscode\conda 等）" "  5. Install common desktop software (e.g. gedit, vscode, conda, etc.)")"
    echo "$(t "  6. 安装 neofetch（系统信息最后展示）" "  6. Install neofetch (system info shown at the end)")"
    echo -e "$LINE_SEP"

    sleep 0.5
    while true; do
        echo -n "$(t "是否确认执行以上桌面初始化操作？(yes/no): " "Confirm the desktop initialization above? (yes/no): ")"
        read confirm
        case "${confirm,,}" in
            yes|y)
                break
                ;;
            no|n)
                echo "$(t "已取消桌面初始化。" "Desktop initialization cancelled.")"
                return 0
                ;;
            "")
                echo "$(t "输入不能为空，请输入 yes 或 no。" "Input cannot be empty. Please enter yes or no.")"
                ;;
            *)
                echo "$(t "无效输入，请输入 yes 或 no。" "Invalid input. Please enter yes or no.")"
                ;;
        esac
    done

    user_dirs_update
    cn_yuan
    install_base_software
    config_bashrc_procedure
    desktop_software_install
    neofetch_install
}

function system_config() {
    clear
    echo -e "$LINE_SEP"
    echo -e "  \033[1m       Linux_Init_Script\033[0m"
    echo -e "  \033[32m$(t "   仅系统配置（服务器专用）即将执行以下操作：" "   System configuration only (server only) will perform the following:")\033[0m"
    echo -e "$LINE_SEP"
    echo "$(t "  1. 设置系统时区为 CST（如需）" "  1. Set system timezone to CST (if needed)")"
    echo "$(t "  2. 初始化 Debian 的 sudo 配置（如适用）" "  2. Initialize sudo configuration on Debian (if applicable)")"
    echo "$(t "  3. 更换软件源为国内镜像" "  3. Switch software mirrors to China mirrors")"
    echo "$(t "  4. 安装基础软件包" "  4. Install base software packages")"
    echo "$(t "  5. 创建新用户并加固 SSH（禁用 root 登录，端口改为 32200）" "  5. Create a new user and harden SSH (disable root login, change port to 32200)")"
    echo "$(t "  6. 替换 .bashrc 配置" "  6. Replace .bashrc configuration")"
    echo "$(t "  7. 设置 4GB 虚拟内存（若未启用 swap）" "  7. Set up 4GB virtual memory (if swap is not enabled)")"
    echo "$(t "  8. 配置防火墙（开放 32200 端口）" "  8. Configure firewall (open port 32200)")"
    echo "$(t "  9. 启用禁 ping" "  9. Disable ping")"
    echo "$(t " 10. 安装 neofetch" " 10. Install neofetch")"
    echo -e "$LINE_SEP"

    sleep 0.5
    while true; do
        echo -n "$(t "是否确认执行上述系统配置？(yes/no): " "Confirm the system configuration above? (yes/no): ")"
        read confirm
        case "${confirm,,}" in
            yes|y)
                break
                ;;
            no|n)
                echo "$(t "已取消系统配置。" "System configuration cancelled.")"
                return 0
                ;;
            "")
                echo "$(t "输入不能为空，请输入 yes 或 no。" "Input cannot be empty. Please enter yes or no.")"
                ;;
            *)
                echo "$(t "无效输入，请输入 yes 或 no。" "Invalid input. Please enter yes or no.")"
                ;;
        esac
    done

    # ========== 正式执行 ==========
    date_info
    debian_sudo
    cn_yuan
    install_base_software
    config_system
    config_bashrc
    virtual_memory
    firewall_install
    enjoin_ping
    neofetch_install
}

function third_party() {
    while true; do
        clear
        echo -e "$LINE_SEP"
        echo -e "  \033[1m       Linux_Init_Script\033[0m"
        echo -e "  \033[32m$(t "         第三方工具箱" "         Third-party Toolbox")\033[0m"
        echo -e "$LINE_SEP"
        echo "$(t " 1. ◎ 007idc Linux 工具箱" " 1. ◎ 007idc Linux Toolbox")"
        echo "$(t " 2. ◎ 鱼香 ROS 一键安装脚本" " 2. ◎ FishROS one-click installer")"
        echo "$(t " q. ◎ 返回主菜单" " q. ◎ Return to main menu")"
        echo -e "$LINE_SEP"

        sleep 0.5
        read -ep "$(t "请选择工具编号 [1-2 或 q]: " "Select a tool [1-2 or q]: ")" num
        case "$num" in
            1)
                echo "$(t "正在下载并运行 007idc Linux 工具箱..." "Downloading and running 007idc Linux Toolbox...")"
                if curl -O http://linux.007idc.cn/linux.sh && chmod +x linux.sh; then
                    ./linux.sh
                else
                    echo "$(t "❌ 下载 007idc 工具箱失败，请检查网络或 URL。" "❌ Failed to download 007idc Toolbox. Please check your network or URL.")"
                fi
                ;;
            2)
                echo "$(t "正在下载并运行 鱼香 ROS 一键脚本..." "Downloading and running FishROS one-click script...")"
                if wget -q -O fishros http://fishros.com/install; then
                    chmod +x fishros
                    . ./fishros
                else
                    echo "$(t "❌ 下载 鱼香 ROS 脚本失败，请检查网络或 URL。" "❌ Failed to download FishROS script. Please check your network or URL.")"
                fi
                ;;
            q|Q)
                echo "$(t "已退出第三方工具箱。" "Exited third-party toolbox.")"
                return 0
                ;;
            *)
                echo "$(t "无效选项：'$num'，请重新选择。" "Invalid option: '$num', please choose again.")"
                sleep 1
                continue
                ;;
        esac

        break
    done
}


function Init() {
    while true; do
        clear

        if [ "$display" == 'true' ]; then
            env="$(t "桌面环境；请谨慎使用一键脚本！" "Desktop environment; please use the one-click script with caution!")"
        else
            env="$(t "服务器环境！" "Server environment!")"
        fi

        echo -e "$LINE_SEP"
        echo -e "        \033[1mLinux_Init_Script\033[0m"
        echo -e "  \033[32m$(t "Linux 一键初始化脚本 —— 主菜单 (v0.0.5)" "Linux One-Click Initialization Script - Main Menu (v0.0.5)")\033[0m"
        echo -e "  $(t "说明：请使用 root 权限运行此脚本！！！" "Note: please run this script with root privileges!!!")"
        echo -e "  $(t "检测到当前环境为：$env" "Detected environment: $env")"
        echo -e "$LINE_SEP"
        echo "$(t " 1. ◎ 完整初始化 Linux（服务器专用）" " 1. ◎ Full Linux initialization (server only)")"
        echo "$(t " 2. ◎ 仅修改系统配置（服务器专用）" " 2. ◎ System configuration only (server only)")"
        echo "$(t " 3. ◎ 初始化 Linux 桌面版（带 GUI 系统）" " 3. ◎ Initialize Linux desktop (with GUI)")"
        echo "$(t " 4. ◎ 安装 Docker 容器" " 4. ◎ Install Docker")"
        echo "$(t " 5. ◎ 安装宝塔面板（BT）" " 5. ◎ Install Baota Panel (BT)")"
        echo "$(t " 6. ◎ 分步骤执行初始化" " 6. ◎ Step-by-step initialization")"
        echo "$(t " 7. ◎ 安装 Python 3.8.8（编译安装）" " 7. ◎ Install Python 3.8.8 (compile from source)")"
        echo "$(t " a. ◎ 第三方在线工具箱" " a. ◎ Third-party online toolbox")"
        echo "$(t " q. ◎ 退出脚本" " q. ◎ Exit script")"
        echo -e "$LINE_SEP"

        sleep 0.5
        read -ep "$(t "请选择操作编号 [1-7, a 或 q]: " "Select an option [1-7, a or q]: ")" num

        case "$num" in
            1) init_all; break ;; 
            2) system_config; break ;;
            3) desktop_init; break ;;
            4) install_docker; break ;;
            5) install_bt; break ;;
            6) procedure; break ;;
            7) python3_install; break ;;
            a|A) third_party; break ;;
            q|Q)
                echo "$(t "感谢使用 Linux 一键初始化脚本，再见！" "Thank you for using the Linux one-click initialization script. Goodbye!")"
                exit 0
                ;;
            *)
                echo "$(t "无效选项：'$num'，请重新选择。" "Invalid option: '$num', please choose again.")"
                sleep 1
                ;;
        esac

        echo ""
    done
}


Init | sudo -u "$(logname)" tee $RESULTFILE
echo ""
source ~/.bashrc
echo "$(t "系统配置完成，如修改过太多配置建议重启一次系统使配置更好生效！" "System configuration complete. If many settings were changed, rebooting is recommended for them to take effect.")"
# sudo chown -R ubuntu:ubuntu $current_script_path
