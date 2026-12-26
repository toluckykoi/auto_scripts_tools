#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-03-30 15:45:10
# @version     : bash
# @Update time : 
# @Description : 简化版Linux主机名修改脚本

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


if [ "$(id -u)" -ne 0 ]; then
    echo "$(t "错误：此脚本需要root权限执行，请使用sudo运行。" "Error: This script must be run as root. Please use sudo.")"
    exit 1
fi

generate_hostname() {
    DISTRO=$(grep '^NAME=' /etc/os-release | cut -d'"' -f2 | tr '[:upper:]' '[:lower:]' | tr -d ' ' | tr -cd '[:alnum:]-')
    
    RAND_CHARS=$(cat /dev/urandom | tr -dc 'a-z0-9' | fold -w 5 | head -n 1)
    
    echo "${DISTRO}-${RAND_CHARS}" | cut -c 1-63
}

validate_hostname() {
    local hostname=$1
    
    if [ -z "$hostname" ]; then
        echo "$(t "错误：主机名不能为空！" "Error: Hostname cannot be empty!")"
        return 1
    fi
    
    if [ "${#hostname}" -gt 63 ]; then
        echo "$(t "错误：主机名长度不能超过63个字符！" "Error: Hostname cannot exceed 63 characters!")"
        return 1
    fi
    
    if ! echo "$hostname" | grep -qE '^[a-zA-Z0-9-]+$'; then
        echo "$(t "错误：主机名只能包含字母、数字和连字符(-)！" "Error: Hostname may only contain letters, digits and hyphens (-)!")"
        return 1
    fi
    
    if [[ "$hostname" == -* || "$hostname" == *- ]]; then
        echo "$(t "错误：主机名不能以连字符开头或结尾！" "Error: Hostname cannot start or end with a hyphen!")"
        return 1
    fi
    
    return 0
}

change_hostname() {
    local old_hostname new_hostname
    
    old_hostname=$(hostname)
    new_hostname=$1
    
    echo "$(t "当前主机名: $old_hostname" "Current hostname: $old_hostname")"
    echo "$(t "新主机名: $new_hostname" "New hostname: $new_hostname")"
    
    echo "$(t "正在修改主机名..." "Changing hostname...")"
    
    if ! hostnamectl set-hostname "$new_hostname"; then
        echo "$(t "错误：hostnamectl设置失败！" "Error: hostnamectl failed!")"
        exit 1
    fi
    
    echo "$new_hostname" > /etc/hostname || {
        echo "$(t "错误：无法写入/etc/hostname文件！" "Error: Failed to write /etc/hostname!")"
        exit 1
    }
    
    if grep -q "127.0.1.1" /etc/hosts; then
        sed -i "s/127.0.1.1\s.*$/127.0.1.1 $new_hostname/g" /etc/hosts || {
            echo "$(t "错误：无法更新/etc/hosts文件！" "Error: Failed to update /etc/hosts!")"
            exit 1
        }
    else
        echo "127.0.1.1 $new_hostname" >> /etc/hosts || {
            echo "$(t "错误：无法追加到/etc/hosts文件！" "Error: Failed to append to /etc/hosts!")"
            exit 1
        }
    fi
    
    echo "$(t "主机名已成功修改为: $(hostname)" "Hostname changed successfully to: $(hostname)")"
    exit 0
}

# 主界面
clear
echo "$(t "Linux主机名修改工具" "Linux Hostname Tool")"
echo "===================="
echo "$(t "1. 手动输入新主机名" "1. Enter a new hostname manually")"
echo "$(t "2. 自动生成主机名" "2. Generate a hostname automatically")"
echo "===================="

read -ep "$(t "请选择操作[1-2]: " "Select an option [1-2]: ")" choice

case $choice in
    1)
        read -ep "$(t "请输入新的主机名: " "Enter the new hostname: ")" new_hostname
        if validate_hostname "$new_hostname"; then
            change_hostname "$new_hostname"
        else
            exit 1
        fi
        ;;
    2)
        new_hostname=$(generate_hostname)
        echo "$(t "自动生成的主机名: ${new_hostname}" "Generated hostname: ${new_hostname}")"
        change_hostname "$new_hostname"
        ;;
    *)
        echo "$(t "无效的选择！" "Invalid choice!")"
        exit 1
        ;;
esac
