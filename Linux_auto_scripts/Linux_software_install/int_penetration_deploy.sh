#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-05-19 10:45:06
# @version     : bash
# @Update time : 
# @Description : 内网穿透程序部署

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


ARCH=$(uname -m)
case "$ARCH" in
    "x86_64")
        TARGET_ARCH="amd64"
        ;;
    "aarch64" | "arm64")
        TARGET_ARCH="arm64"
        ;;
    *)
        echo "$(t "不支持的架构: $ARCH" "Unsupported architecture: $ARCH")"
        exit 1
        ;;
esac

# ZeroTier
#########################################################
# 加入、离开和列出网络。请记住，ZeroTier 网络是 16 位 ID，如下所示8056c1221c000001 (200 人加入 OK)
# zerotier-cli join 8056c1221c000001
# 200 离开 OK
# zerotier-cli leave 8056c1221c000001
# 查询
# zerotier-cli listnetworks
#########################################################
function ZeroTier_Install(){
    if command -v apt >/dev/null 2>&1; then
        sudo apt update
        sudo apt install -y fonts-liberation libu2f-udev

    elif command -v yum >/dev/null 2>&1; then
        sudo yum install -y fonts-liberation libu2f-udev
    else
        echo "$(t "未检测到apt、yum或dnf, 请手动安装依赖" "apt, yum or dnf not detected, please install dependencies manually")"
        exit 1
    fi

    curl -s https://install.zerotier.com | sudo bash

    sleep 3
    read -ep "$(t "请输入ZeroTier网络16位ID: " "Enter the 16-character ZeroTier network ID: ")" idid
    sudo zerotier-cli join $idid
    sleep 2
    sudo zerotier-cli listnetworks
    echo "$(t "部署 ZeroTier 完成." "ZeroTier deployment completed.")"
}

# Tailscale
#########################################################
# 将您的计算机连接到 Tailscale 网络并在浏览器中进行身份验证：
# sudo tailscale up
# 您已连接！您可以通过运行以下命令找到您的尾鳞 IPv4 地址：
# tailscale ip -4
#########################################################
function Tailscale_Install(){
    curl -fsSL https://tailscale.com/install.sh | sh
    
    sleep 3
    sudo tailscale up
    sleep 2
    echo -n "$(t "Tailscale IP地址为: " "Tailscale IP address: ")" && tailscale ip -4
    echo "$(t "部署 Tailscale 完成." "Tailscale deployment completed.")"
}

# Frp
#########################################################
# https://github.com/fatedier/frp
# https://gofrp.org/zh-cn/docs/setup/
#########################################################
function Frp_Install_Deploy(){
case "$1" in
    1)
        SERVICE_NAME="frps"
        UNIT_DESC="frp server"
        ;;
    2)
        SERVICE_NAME="frpc"
        UNIT_DESC="frp client"
        ;;
    *)
        echo "$(t "参数错误." "Invalid argument.")"
        exit 1
        ;;
esac

# 写入服务文件
sudo tee "/etc/systemd/system/${SERVICE_NAME}.service" > /dev/null <<EOF
[Unit]
# 服务名称，可自定义
Description=$UNIT_DESC
After=network.target syslog.target
Wants=network.target

[Service]
Type=simple
# 启动frps的命令, 需修改为您的frps的安装路径
ExecStart=/opt/frp/$SERVICE_NAME -c /opt/frp/$SERVICE_NAME.toml

[Install]
WantedBy=multi-user.target
EOF

    sleep 2
    echo ""
    read -ep "$(t "是否设置Frp开机启动? (y/n): " "Enable Frp on boot? (y/n): ")" answer
    answer=$(echo "$answer" | tr '[:upper:]' '[:lower:]')
    if [[ $answer == "y" || $answer == "yes" ]]; then
        echo "$(t "Frp 添加开机启动." "Frp enabled on boot.")"
        sudo systemctl enable $SERVICE_NAME.service
    fi

    echo -e "$(t "\n# 启动frp\nsudo systemctl start $SERVICE_NAME.service\n# 停止frp\nsudo systemctl stop $SERVICE_NAME.service\n# 重启frp\nsudo systemctl restart $SERVICE_NAME.service\n# 查看frp状态\nsudo systemctl status $SERVICE_NAME.service\n" "\n# Start frp\nsudo systemctl start $SERVICE_NAME.service\n# Stop frp\nsudo systemctl stop $SERVICE_NAME.service\n# Restart frp\nsudo systemctl restart $SERVICE_NAME.service\n# Check frp status\nsudo systemctl status $SERVICE_NAME.service\n")"
    echo "$(t "Frp 安装路径: /opt/frp/" "Frp install path: /opt/frp/")"
    echo "$(t "Frp 配置文件路径: /opt/frp/ " "Frp config file path: /opt/frp/ ")"
    echo "$(t "systemd 配置文件路径: /etc/systemd/system/$SERVICE_NAME.service" "systemd service file: /etc/systemd/system/$SERVICE_NAME.service")"
    echo "$(t "Frp 部署完成, 具体请手动配置.toml文件, 参考: https://gofrp.org/zh-cn/docs/examples/" "Frp deployment completed. Please configure the .toml file manually, see: https://gofrp.org/zh-cn/docs/examples/")"
}

function Frp_Install(){
    # 获取 frp 最新版本号 (优先直连 GitHub API, 失败则走加速代理)
    FRP_VERSION=$(curl -fsSL --connect-timeout 10 "https://api.github.com/repos/fatedier/frp/releases/latest" 2>/dev/null | sed -n 's/.*"tag_name": *"v\{0,1\}\([^"]*\)".*/\1/p' | head -n 1)
    if [ -z "$FRP_VERSION" ]; then
        FRP_VERSION=$(curl -fsSL --connect-timeout 10 "http://github.808066.xyz:38000/https://api.github.com/repos/fatedier/frp/releases/latest" 2>/dev/null | sed -n 's/.*"tag_name": *"v\{0,1\}\([^"]*\)".*/\1/p' | head -n 1)
    fi
    if [ -z "$FRP_VERSION" ]; then
        echo "$(t "获取 Frp 最新版本失败, 使用默认版本 0.70.0" "Failed to get the latest Frp version, using default version 0.70.0")"
        FRP_VERSION="0.70.0"
    fi
    echo "$(t "当前 Frp 最新版本: v${FRP_VERSION}" "Latest Frp version: v${FRP_VERSION}")"

    sudo mkdir -p /opt/frp
    cd /opt/frp/
    FRP_URL="http://github.808066.xyz:38000/https://github.com/fatedier/frp/releases/download/v${FRP_VERSION}/frp_${FRP_VERSION}_linux_${TARGET_ARCH}.tar.gz"
    sudo wget -c "$FRP_URL" -O "frp_${FRP_VERSION}_linux_${TARGET_ARCH}.tar.gz"
    
    if [ $? -eq 0 ]; then echo "$(t "下载完成." "Download completed.")"; else echo "$(t "下载失败，请重新执行脚本！" "Download failed, please rerun the script!")"; exit 1; fi
    
    sudo tar -zxvf "frp_${FRP_VERSION}_linux_${TARGET_ARCH}.tar.gz"
    cd "frp_${FRP_VERSION}_linux_${TARGET_ARCH}"
    sudo cp -r ./* /opt/frp/

    sudo rm -rf "/opt/frp/frp_${FRP_VERSION}_linux_${TARGET_ARCH}.tar.gz" "/opt/frp/frp_${FRP_VERSION}_linux_${TARGET_ARCH}"
    read -ep "$(t "请选项部署的方式 (1):服务端, (2):客户端: " "Select deployment mode (1): server, (2): client: ")" frp_deploy
    case $frp_deploy in
        1)
            echo "$(t "正在安装部署 Frp 服务端..." "Installing and deploying Frp server...")"
            sudo touch /etc/systemd/system/frps.service
            Frp_Install_Deploy 1
            ;;
        2)
            echo "$(t "正在安装部署 Frp 客户端..." "Installing and deploying Frp client...")"
            sudo touch /etc/systemd/system/frpc.service
            Frp_Install_Deploy 2
            ;;
        *)
            echo "$(t "无效选项。" "Invalid option.")"
            exit 1
            ;;
    esac
}


echo "$(t "内网穿透程序部署，请选择操作：" "Intranet penetration deployment, please select an option:")"
echo "$(t "1. 部署 ZeroTier" "1. Deploy ZeroTier")"
echo "$(t "2. 部署 Tailscale" "2. Deploy Tailscale")"
echo "$(t "3. 部署 Frp 服务端/客户端" "3. Deploy Frp server/client")"
echo "$(t "4. ZeroTier/Tailscale/Frp卸载操作" "4. Uninstall ZeroTier/Tailscale/Frp")"
read -ep "$(t "请输入选项: " "Please enter an option: ")" option

case $option in
    1)
        echo "$(t "正在安装部署 ZeroTier..." "Installing and deploying ZeroTier...")"
        ZeroTier_Install
        ;;
    2)
        echo "$(t "正在安装部署 Tailscale..." "Installing and deploying Tailscale...")"
        Tailscale_Install
        ;;
    3)
        echo "$(t "正在下载安装 Frp..." "Downloading and installing Frp...")"
        Frp_Install
        ;;
    4)
        echo "$(t "请选择要卸载的服务：" "Please select the service to uninstall:")"
        echo "1. ZeroTier"
        echo "2. Tailscale"
        echo "3. Frp"
        read -ep "$(t "请输入选项 (1/2/3): " "Please enter an option (1/2/3): ")" uninstall_choice

        case $uninstall_choice in
            1)
                echo "$(t "正在卸载 ZeroTier..." "Uninstalling ZeroTier...")"
                if command -v zerotier-cli &>/dev/null; then
                    NETWORKS=$(sudo zerotier-cli listnetworks | awk '/^200 listnetworks [a-f0-9]+/ {print $3}')
                    sudo zerotier-cli leave $NETWORKS
                    sudo systemctl stop zerotier-one
                    sudo systemctl disable zerotier-one
                    if command -v apt &>/dev/null; then
                        sudo apt purge -y zerotier-one
                    elif command -v yum &>/dev/null; then
                        sudo yum remove -y zerotier-one
                    else
                        echo "$(t "未识别的包管理器，请手动卸载 ZeroTier。" "Unrecognized package manager, please uninstall ZeroTier manually.")"
                        exit 1
                    fi
                    sudo rm -rf /var/lib/zerotier-one/
                    echo "$(t "ZeroTier 卸载完成。" "ZeroTier uninstalled.")"
                else
                    echo "$(t "未检测到 ZeroTier, 跳过卸载。" "ZeroTier not detected, skipping uninstall.")"
                fi
                ;;
            2)
                echo "$(t "正在卸载 Tailscale..." "Uninstalling Tailscale...")"
                if command -v tailscale &>/dev/null; then
                    sudo tailscale down
                    if command -v apt &>/dev/null; then
                        sudo apt purge -y tailscale
                    elif command -v yum &>/dev/null; then
                        sudo yum remove -y tailscale
                    else
                        echo "$(t "未识别的包管理器，请手动卸载 Tailscale。" "Unrecognized package manager, please uninstall Tailscale manually.")"
                        exit 1
                    fi
                    sudo rm -rf /var/lib/tailscale/
                    echo "$(t "Tailscale 卸载完成。" "Tailscale uninstalled.")"
                else
                    echo "$(t "未检测到 Tailscale, 跳过卸载。" "Tailscale not detected, skipping uninstall.")"
                fi
                ;;
            3)
                echo "$(t "正在卸载 Frp..." "Uninstalling Frp...")"
                if [ -d "/opt/frp" ]; then
                    sudo rm -rf /opt/frp/
                fi
                if [ -f "/etc/systemd/system/frps.service" ]; then
                    sudo systemctl stop frps
                    sudo systemctl disable frps
                    sudo rm -f /etc/systemd/system/frps.service
                fi
                if [ -f "/etc/systemd/system/frpc.service" ]; then
                    sudo systemctl stop frpc
                    sudo systemctl disable frpc
                    sudo rm -f /etc/systemd/system/frpc.service
                fi
                sudo systemctl daemon-reload
                echo "$(t "Frp 卸载完成。" "Frp uninstalled.")"
                ;;
            *)
                echo "$(t "无效选项。" "Invalid option.")"
                exit 1
                ;;
        esac
        ;;
    *)
        echo "$(t "无效选项。" "Invalid option.")"
        ;;
esac
