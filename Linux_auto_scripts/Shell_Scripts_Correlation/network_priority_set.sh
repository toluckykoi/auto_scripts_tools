#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-12-20 23:48:26
# @version     : bash
# @Update time :
# @Description : Linux网络优先级设置
# 加载公共多语言支持库 Common_Lib/i18n.sh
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



set -e  # 遇错退出

if ! command -v sudo &> /dev/null; then
    echo "$(t "本脚本需要 sudo 权限，请安装 sudo 或以 root 身份运行。" "This script requires sudo privileges. Please install sudo or run as root.")"
    exit 1
fi

echo "$(t "网络优先级设置工具" "Network Priority Setting Tool")"
echo "===================="

echo -e "\n$(t "当前路由表: " "Current routing table: ")"
ip route show

echo -e "\n$(t "当前生效的默认路由及其优先级: " "Active default routes and their priorities: ")"
echo "$(t "(系统会优先使用 metric 最小的默认路由)" "(The system prefers the default route with the smallest metric)")"
echo "------------------------------------------"

default_routes=$(ip route show default)

if [[ -z "$default_routes" ]]; then
    echo "$(t "⚠️ 未检测到任何默认路由(default route)" "⚠️ No default route detected")"
else
    # 按行处理每个 default 路由
    echo "$default_routes" | while read -r line; do
        if [[ "$line" == default* ]]; then
            # 提取字段: 按空格分割
            fields=($line)
            # dev 索引: 找 "dev" 后一个字段
            for i in "${!fields[@]}"; do
                if [[ "${fields[i]}" == "dev" ]]; then
                    dev_index=$((i + 1))
                fi
                if [[ "${fields[i]}" == "metric" ]]; then
                    metric_index=$((i + 1))
                fi
            done
            dev="${fields[$dev_index]}"
            metric="${fields[$metric_index]}"
            printf "$(t "• 网卡: %-20s | metric: %-5s \n" "• Interface: %-20s | metric: %-5s \n")" "$dev" "$metric"
        fi
    done

    # 找出最优(metric 最小)的默认路由
    best_dev=$(echo "$default_routes" | awk '/^default/ {print $5, $NF}' | sort -k2,2n | head -n1 | awk '{print $1}')
    best_metric=$(echo "$default_routes" | awk '/^default/ {print $5, $NF}' | sort -k2,2n | head -n1 | awk '{print $2}')
    echo ""
    echo "$(t "当前生效的默认上网网卡: $best_dev (metric=$best_metric)" "Active default internet interface: $best_dev (metric=$best_metric)")"
fi


# 提取有线(ethernet)和无线(wifi)连接
wired_connections=($(nmcli -t -f NAME,TYPE connection show | awk -F: '$2=="802-3-ethernet" {print $1}'))
wifi_connections=($(nmcli -t -f NAME,TYPE connection show | awk -F: '$2=="802-11-wireless" {print $1}'))

echo -e "\n$(t "请选择要配置的网络类型: " "Select the network type to configure: ")"
PS3="$(t "请输入选项编号: " "Enter option number: ")"
select mode in "$(t "配置有线网络" "Configure wired network")" "$(t "配置无线网络" "Configure wireless network")"; do
    case $REPLY in
        1|2) break ;;
        *) echo "$(t "输入错误，请输入 1、2" "Invalid input, please enter 1 or 2")" ;;
    esac
done

wired=""
wifi=""

# 配置有线
if [ "$REPLY" == "1" ]; then
    if [ ${#wired_connections[@]} -eq 0 ]; then
        echo "$(t "⚠️ 未检测到有线网络连接！请确保已插入网线并通过 NetworkManager 配置。" "⚠️ No wired connection detected! Make sure the Ethernet cable is plugged in and configured via NetworkManager.")"
        exit 1
    fi
    
    # 让用户选择有线连接
    echo -e "\n$(t "将配置有线网络优先级为高,请选择要用于本地通信的有线连接: " "Setting wired network priority high. Select the wired connection for local communication: ")"
    select wired in "${wired_connections[@]}"; do
        if [[ -n "$wired" ]]; then
            echo "$(t "已选择有线连接: $wired" "Selected wired connection: $wired")"
            echo -e "\n$(t "正在配置路由优先级..." "Configuring route priority...")"
            while true; do
                read -p "$(t "请输入有线连接 '$wired' 的路由优先级数值(范围100-3500, 数值越小优先级越高): " "Enter route metric for wired connection '$wired' (100-3500, smaller is higher priority): ")" wired_metric
                if [[ "$wired_metric" =~ ^[0-9]+$ ]] && [ "$wired_metric" -ge 0 ] && [ "$wired_metric" -le 9999 ]; then
                    break
                else
                    echo "$(t "[ERROR] 请输入一个 0 到 9999 之间的整数。" "[ERROR] Please enter an integer between 0 and 9999.")"
                fi
            done
            sudo nmcli connection modify "$wired" ipv4.route-metric "$wired_metric"
            echo "$(t "有线连接 '$wired' 的 route-metric 已设为 $wired_metric" "Wired connection '$wired' route-metric set to $wired_metric")"            
            echo -e "\n$(t "正在重启网络连接..." "Restarting network connection...")"
            sudo nmcli connection down "$wired" >/dev/null 2>&1 || true
            sleep 2
            sudo nmcli connection up "$wired" >/dev/null 2>&1 || true
            break
        else
            echo "$(t "无效选择，请重试。" "Invalid selection, please try again.")"
        fi
    done
fi

# 配置无线
if [ "$REPLY" == "2" ]; then
    if [ ${#wifi_connections[@]} -eq 0 ]; then
        echo "$(t "⚠️ 未检测到无线网络连接！请先连接 WiFi。" "⚠️ No wireless connection detected! Please connect to WiFi first.")"
        exit 1
    fi
    
    # 让用户选择无线连接
    echo -e "\n$(t "配置无线网络优先级为高,请选择要用于访问外网的无线连接: " "Setting wireless network priority high. Select the wireless connection for internet access: ")"
    select wifi in "${wifi_connections[@]}"; do
        if [[ -n "$wifi" ]]; then
            echo "$(t "已选择无线连接: $wifi" "Selected wireless connection: $wifi")"
            echo -e "\n$(t "正在配置路由优先级..." "Configuring route priority...")"
            while true; do
                read -p "$(t "请输入无线连接 '$wifi' 的路由优先级数值(范围100-3500, 数值越小优先级越高): " "Enter route metric for wireless connection '$wifi' (100-3500, smaller is higher priority): ")" wifi_metric
                if [[ "$wifi_metric" =~ ^[0-9]+$ ]] && [ "$wifi_metric" -ge 0 ] && [ "$wifi_metric" -le 9999 ]; then
                    break
                else
                    echo "$(t "[ERROR] 请输入一个 0 到 9999 之间的整数。" "[ERROR] Please enter an integer between 0 and 9999.")"
                fi
            done
            sudo nmcli connection modify "$wifi" ipv4.route-metric "$wifi_metric"
            echo "$(t "无线连接 '$wifi' 的 route-metric 已设为 $wifi_metric" "Wireless connection '$wifi' route-metric set to $wifi_metric")"
            echo -e "\n$(t "正在重启网络连接..." "Restarting network connection...")"
            sudo nmcli connection down "$wifi" >/dev/null 2>&1 || true
            sleep 2
            sudo nmcli connection up "$wifi" >/dev/null 2>&1 || true
            break
        else
            echo "$(t "无效选择，请重试。" "Invalid selection, please try again.")"
        fi
    done
fi

# 验证结果
echo -e "\n$(t "新的路由表: " "New routing table: ")"
sleep 3
ip route show

echo -e "\n$(t "正在测试外网连通性 (ping baidu.com)..." "Testing internet connectivity (ping baidu.com)...")"
if timeout 5 ping -c 2 baidu.com &>/dev/null; then
    echo "$(t "外网访问正常！" "Internet access is working!")"
else
    echo "$(t "无法访问外网!" "Unable to access the internet!")"
fi

echo -e "\n$(t "配置完成!" "Configuration complete!")"
