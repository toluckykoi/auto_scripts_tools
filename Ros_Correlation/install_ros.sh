#!/bin/bash
# @Author: 幸运的锦鲤
# @Date:   2024-10-26 16:44:06
# @Last Modified time: 
# ROS 合集安装脚本(目前仅处理Ubuntu系统安装ROS，包含ROS1、ROS2的安装)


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

[ $(id -u) -gt 0 ] && echo "$(t "Ubuntu 请使用 sudo ./install_ros.sh 执行此脚本！" "Ubuntu: please run this script with sudo ./install_ros.sh!")" && exit 1


# 1.系统环境初始化
init_script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
init_script_dir="$(dirname "$init_script_dir")"
echo "$(t "初始化脚本目录为：$init_script_dir" "The Init Script Dir is: $init_script_dir")"

cd $init_script_dir/Linux_auto_scripts/System_Init_Scripts
source "$init_script_dir/Linux_auto_scripts/System_Init_Scripts/linux_init_script.sh" > /dev/null <<EOF
q
EOF
# 初始化脚本被 source 后重新检测语言环境，确保 locale 与 UI_LANG 一致
detect_ui_language
cn_yuan
install_base_software
if [ $? -eq 0 ];then
    clear
    echo "$(t "Ubuntu系统环境初始化完成." "Ubuntu system environment initialization completed.")"
else
    echo "$(t "系统环境初始化过程出现问题，请手动检查！！！" "System environment initialization failed, please check manually!!!")"
    exit 1
fi

# 2.Ubuntu 系统环境检查
sys_machine=$(uname -m)
sys_id=$(lsb_release -i | awk -F ':' '{print $2}' | sed 's/^[[:space:]]*//')
sys_version=$(lsb_release -d | awk -F ':' '{print $2}' | sed 's/^[[:space:]]*//')
sys_release=$(lsb_release -r | awk -F ':' '{print $2}' | sed 's/^[[:space:]]*//')
sys_codename=$(lsb_release -c | awk -F ':' '{print $2}' | sed 's/^[[:space:]]*//')

echo "$(t "正检查当前系统是否符合安装ROS，当前Linux发行版为：$sys_id" "Checking whether the current system supports ROS installation, current Linux distribution: $sys_id")"
if [ "$sys_id" == "Ubuntu" ]; then
    echo "$(t "该系统支持一键安装ROS，当前系统架构为：$sys_machine，当前系统版本为：$sys_version，版本代号为：$sys_codename" "This system supports one-click ROS installation. Architecture: $sys_machine, version: $sys_version, codename: $sys_codename")"
else
    echo "$(t "该系统暂不支持一键脚本安装ROS！！！" "This system does not support one-click ROS installation yet!!!")"
    echo "$(t "退出." "Exiting.")"
    exit 1
fi

echo "$(t "安装前环境检查：" "Pre-installation environment check:")"
if [ "$sys_release" == "16.04" ]; then
    echo "$(t "当前 $sys_id 版本为：$sys_release，支持安装 ROS1 kinetic 版本(请注意ROS1和ROS2区别)" "Current $sys_id version: $sys_release, supports ROS1 kinetic (note the difference between ROS1 and ROS2)")"
    rosversion="kinetic"
elif [ "$sys_release" == "18.04" ]; then
    echo "$(t "当前 $sys_id 版本为：$sys_release，支持安装 ROS1 melodic 版本(请注意ROS1和ROS2区别)" "Current $sys_id version: $sys_release, supports ROS1 melodic (note the difference between ROS1 and ROS2)")"
    rosversion="melodic"
elif [ "$sys_release" == "20.04" ]; then
    echo "$(t "当前 $sys_id 版本为：$sys_release，支持安装 ROS1 noetic 和 ROS2 foxy/galactic 版本(请注意ROS1和ROS2区别)" "Current $sys_id version: $sys_release, supports ROS1 noetic and ROS2 foxy/galactic (note the difference between ROS1 and ROS2)")"
    rosversion="noetic"
    ros2version="galactic"
elif [ "$sys_release" == "22.04" ]; then
    echo "$(t "当前 $sys_id 版本为：$sys_release，支持安装 ROS2 humble 版本(请注意ROS1和ROS2区别)" "Current $sys_id version: $sys_release, supports ROS2 humble (note the difference between ROS1 and ROS2)")"
    ros2version="humble"
elif [ "$sys_release" == "24.04" ]; then
    echo "$(t "当前 $sys_id 版本为：$sys_release，支持安装 ROS2 jazzy 版本(请注意ROS1和ROS2区别)" "Current $sys_id version: $sys_release, supports ROS2 jazzy (note the difference between ROS1 and ROS2)")"
    ros2version="jazzy"

fi

# 指定要检查的目录（检查当前系统用户文件夹数量）
sys_home_dir=$(find "/home" -maxdepth 1 -type d ! -name '.' ! -name '..')
count=$(echo "$sys_home_dir" | wc -l)
home_dir_count=$((count - 1))
home_directory=$(echo "$sys_home_dir" | head -n 2 | tail -n 1)
home_dir=$(echo "$sys_home_dir" | tail -n $home_dir_count)


# 3.ROS 环境初始化 4.安装 ROS
# 选择 ROS 安装版本(桌面全功能版 / 基础版)
function select_ros_edition(){
    ros_type=$1
    if [ "$ros_type" == "ROS1" ]; then
        desktop_pkg="desktop-full"
    else
        desktop_pkg="desktop"
    fi

    echo -e "$(t "————————————————————————————————————————————————————
  \033[1m       请选择 $ros_type 安装版本\033[0m
————————————————————————————————————————————————————
1. ◎ 桌面全功能版本 (ros-<发行版>-$desktop_pkg，包含 RViz、Gazebo 等图形化工具，适合有桌面的环境)
2. ◎ 基础版本 (ros-<发行版>-ros-base，仅包含 ROS 核心库，无图形化工具，适合服务器/无桌面环境)
————————————————————————————————————————————————————" "————————————————————————————————————————————————————
  \033[1m       Select $ros_type Installation Edition\033[0m
————————————————————————————————————————————————————
1. ◎ Desktop Full Edition (ros-<distro>-$desktop_pkg, includes RViz, Gazebo and other GUI tools, suitable for desktop environments)
2. ◎ Base Edition (ros-<distro>-ros-base, ROS core libraries only, no GUI tools, suitable for servers/headless environments)
————————————————————————————————————————————————————")"
    while true; do
        read -ep "$(t "请输入序号并回车：" "Enter a number and press Enter: ")" edition_num
        case "$edition_num" in
            [1] ) ros_edition="$desktop_pkg"; break ;;
            [2] ) ros_edition="ros-base"; break ;;
            * ) echo "$(t "无效选项，请重新输入." "Invalid option, please try again.")" ;;
        esac
    done
    echo "$(t "已选择 ROS 安装版本：$ros_edition" "Selected ROS edition: $ros_edition")"
}

# 确保 Ubuntu universe 源已启用(ROS 安装依赖部分 universe 软件包)
function ensure_universe_repo(){
    if ! grep -rq "universe" /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null; then
        echo "$(t "检测到系统未启用 universe 源，正在启用..." "universe repository is not enabled, enabling it...")"
        sudo apt install -y software-properties-common
        sudo add-apt-repository -y universe
        if [ $? -eq 0 ]; then
            echo "$(t "universe 源启用成功." "universe repository enabled successfully.")"
        else
            echo "$(t "universe 源启用失败，请手动检查！！！" "Failed to enable universe repository, please check manually!!!")" && exit 1
        fi
    fi
}

function ros1_install(){
    echo "$(t "ROS1安装中..." "Installing ROS1...")"
    select_ros_edition "ROS1"
    ensure_universe_repo
    gpg --keyserver 'hkp://keyserver.ubuntu.com:80' --recv-key C1CF6E31E6BADE8868B172B4F42ED6FBAB17C654
    gpg --export C1CF6E31E6BADE8868B172B4F42ED6FBAB17C654 | sudo tee /usr/share/keyrings/ros.gpg > /dev/null
    sudo sh -c 'echo "deb [signed-by=/usr/share/keyrings/ros.gpg] https://mirror.nju.edu.cn/ros/ubuntu $(lsb_release -sc) main" > /etc/apt/sources.list.d/ros-latest.list'

    sudo apt update
    if [ ! -d "/opt/ros/$rosversion" ]; then
        echo "$(t "未找到 /opt/ros/$rosversion" "Not found /opt/ros/$rosversion")"
        sudo apt install -y ros-$rosversion-$ros_edition

        if [ $? -eq 0 ]; then echo "$(t "ROS安装完成." "ROS installation completed.")"; else echo "$(t "ROS 安装过程出现问题，请手动检查！！！" "ROS installation failed, please check manually!!!")" && exit 1; fi
        echo "$(t "ROS 环境需要加入 bashrc." "ROS environment needs to be added to bashrc.")"
        add_bashrc $rosversion

    else
        echo "$(t "已经存在ROS环境，不重复安装." "ROS environment already exists, skipping installation.")"
        exit 1
    fi

    # 5.ROS 预设环境
    ros_env_create $rosversion
    
}

function ros2_install(){
    ros2version=$1
    echo "$(t "ROS2版本：$ros2version" "ROS2 version: $ros2version")"
    echo "$(t "ROS2安装中..." "Installing ROS2...")"
    select_ros_edition "ROS2"
    ensure_universe_repo
    sudo cp $init_script_dir/Ros_Correlation/Ros2_GPG_key/ros.key /usr/share/keyrings/ros-archive-keyring.gpg
    if [ $? -eq 0 ];then
        echo "$(t "添加 ROS 2 GPG 密钥成功" "ROS 2 GPG key added successfully.")"
    else
        echo "$(t "添加 ROS 2 GPG 密钥失败，更换密钥文件！" "Failed to add ROS 2 GPG key, switching to fallback key file!")"
        sudo curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key -o /usr/share/keyrings/ros-archive-keyring.gpg
    fi
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] https://mirror.nju.edu.cn/ros2/ubuntu $sys_codename main" | tee /etc/apt/sources.list.d/ros2.list > /dev/null
    sudo apt update
    if [ $? -eq 0 ]; then echo "$(t "sudo apt update 成功." "sudo apt update succeeded.")"; else echo "$(t "sudo apt update 失败，请手动检查！！！" "sudo apt update failed, please check manually!!!")" && exit 1; fi
    if [ ! -d "/opt/ros/$ros2version" ]; then
        echo "$(t "未找到 /opt/ros/$ros2version" "Not found /opt/ros/$ros2version")"
        sudo apt install -y ros-$ros2version-$ros_edition
        sudo apt install -y ros-dev-tools

        if [ $? -eq 0 ]; then echo "$(t "ROS安装完成." "ROS installation completed.")"; else echo "$(t "ROS 安装过程出现问题，请手动检查！！！" "ROS installation failed, please check manually!!!")" && exit 1; fi
        echo "$(t "ROS 环境需要加入 bashrc." "ROS environment needs to be added to bashrc.")"
        add_bashrc $ros2version

    else
        echo "$(t "已经存在ROS环境，不重复安装." "ROS environment already exists, skipping installation.")"
        exit 1
    fi

    ros_env_create $ros2version

}


function one_install(){
    echo "$(t "一键自动安装ROS" "One-click automatic ROS installation")"
    ROS_VERSION=$1
    if [ "$ROS_VERSION" == "ROS1" ] && [ $(echo "$sys_release <= 20.04" | bc) -eq 1 ]; then
        ros1_install
        installed_ros_version=$rosversion
    elif [ "$ROS_VERSION" == "ROS2" ] && [ $(echo "$sys_release >= 20.04" | bc) -eq 1 ]; then
        ros2_install $ros2version
        installed_ros_version=$ros2version
    else
        echo "$(t "参数错误." "Invalid parameter.")"
        exit 1
    fi

    echo "$(t "一键自动安装ROS完成！" "One-click automatic ROS installation completed!")"
    echo "$(t "当前系统架构为：$sys_machine，系统版本为：$sys_version，版本代号为：$sys_codename，安装的ROS版本：$installed_ros_version ($ros_edition)" "Architecture: $sys_machine, system version: $sys_version, codename: $sys_codename, installed ROS version: $installed_ros_version ($ros_edition)")"
    echo "$(t "请重启终端，以生效." "Please restart the terminal to take effect.")"
    sudo rm -rf $sys_user_dir/.ros
}

function install_manually(){
echo "$(t "手动安装ROS" "Manual ROS installation")"
if [ -z "$ros2version" ]; then
    echo "$(t "当前系统 $sys_version 暂不支持安装 ROS2，退出." "Current system $sys_version does not support ROS2 installation yet, exiting.")"
    exit 1
fi
echo "$(t "
1. ◎ 安装ROS2 $ros2version 版本
q. ◎ 退出安装" "
1. ◎ Install ROS2 $ros2version
q. ◎ Exit installation")"
sleep 0.1
read -ep  "$(t "请输入序号并回车：" "Enter a number and press Enter: ")" num
case "$num" in
[1] ) (ros2_install "$ros2version");;
[q] ) (exit);;
*) (clear; start_install);;
esac
}

function add_bashrc(){
    echo "$(t "添加bashrc" "Adding ROS environment to bashrc")"
    ros_version=$1

    if [ "$home_dir_count" -ge "2" ]; then
        echo "$(t "检测到当前系统存在多个用户，当前用户数量：$home_dir_count" "Multiple users detected, user count: $home_dir_count")"
        echo "$home_dir"
        read -ep  "$(t "请输入当前使用的用户目录(例如:/home/ubuntu)：" "Enter the user home directory in use (e.g. /home/ubuntu): ")" ros_bashrc
        sys_user_dir=$ros_bashrc
        echo "" >> "$sys_user_dir/.bashrc"
        echo "" >> "$sys_user_dir/.bashrc"
        echo "# ROS Env" >> "$sys_user_dir/.bashrc"
        echo "source /opt/ros/$ros_version/setup.bash" >> "$sys_user_dir/.bashrc"
        echo "" >> "$sys_user_dir/.bashrc"
    else
        echo "$(t "ROS环境写入默认用户中..." "Writing ROS environment to the default user...")"
        sys_user_dir=$home_directory
        echo "" >> "$sys_user_dir/.bashrc"
        echo "" >> "$sys_user_dir/.bashrc"
        echo "# ROS Env" >> "$sys_user_dir/.bashrc"
        echo "source /opt/ros/$ros_version/setup.bash" >> "$sys_user_dir/.bashrc"
        echo "" >> "$sys_user_dir/.bashrc"
    fi
}

function ros_env_create(){
    echo "$(t "ROS 预设环境" "Configuring ROS environment")"
    ros_version=$1

    if [ "$ros_version" == "kinetic" ] || [ "$ros_version" == "melodic" ]; then
        echo "$(t "ROS 版本为 kinetic 或 melodic。" "ROS version is either kinetic or melodic.")"
        sudo apt install -y python-rosdep python-rosinstall python-rosinstall-generator python-wstool
    else
        sudo apt install -y python3-rosdep python3-rosinstall python3-rosinstall-generator python3-wstool python3-vcstool python3-setuptools python3-pytest-cov 
    fi

    # ROS Distro
    # 手动模拟 rosdep init
    sudo mkdir -p /etc/ros/rosdep/sources.list.d/
    sudo cp $init_script_dir/Ros_Correlation/Ros_Distro/20-default.list /etc/ros/rosdep/sources.list.d/

    # 为 rosdep update 换源
    echo "" >> "$sys_user_dir/.bashrc"
    echo "# ROS Distro" >> "$sys_user_dir/.bashrc"
    echo "export ROSDISTRO_INDEX_URL=https://mirrors.ustc.edu.cn/rosdistro/index-v4.yaml" >> "$sys_user_dir/.bashrc"
    echo "" >> "$sys_user_dir/.bashrc"
    echo "" >> "$sys_user_dir/.bashrc"

    echo "$(t "rosdep 初始化完成！" "rosdep init done!")"
    if [ $? -eq 0 ]; then echo "$(t "ROS Distro初始化完成." "ROS Distro initialization completed.")"; else echo "$(t "ROS Distro初始化过程出现问题，请手动检查！！！" "ROS Distro initialization failed, please check manually!!!")" && exit 1; fi

    # 常用依赖包
    read -ep  "$(t "是否安装ROS基础依赖？(yes/no): " "Install ROS base dependencies? (yes/no): ")" letter
    if [ "$letter" == "yes" ]; then
        echo "$(t "ROS基础依赖安装中..." "Installing ROS base dependencies...")"
        source /opt/ros/$ros_version/setup.bash
        $init_script_dir/Ros_Correlation/install_add_pkgs.sh
    else
        echo "$(t "跳过安装ROS基础依赖." "Skipping ROS base dependencies installation.")"
    fi

}


function start_install(){
echo -e "$(t "————————————————————————————————————————————————————
  \033[1m       ROS_Install_Script\033[0m
  \033[32m   ROS环境安装脚本执行中......\033[0m
  \033[31m   请注意ROS1和ROS2区别！！！\033[0m
————————————————————————————————————————————————————
1. ◎ 一键自动安装ROS1
2. ◎ 一键自动安装ROS2
3. ◎ 手动安装ROS
q. ◎ 退出安装" "————————————————————————————————————————————————————
  \033[1m       ROS_Install_Script\033[0m
  \033[32m   ROS installation script is running...\033[0m
  \033[31m   Please note the difference between ROS1 and ROS2!!!\033[0m
————————————————————————————————————————————————————
1. ◎ One-click automatic ROS1 installation
2. ◎ One-click automatic ROS2 installation
3. ◎ Manual ROS installation
q. ◎ Exit")"
sleep 0.1
read -ep  "$(t "请输入序号并回车：" "Enter a number and press Enter: ")" num
case "$num" in
[1] ) (one_install "ROS1");;
[2] ) (one_install "ROS2");;
[3] ) (install_manually);;
[q] ) (exit);;
*) (clear; start_install);;
esac
}


start_install

