#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-12-01 14:05:23
# @version     : bash
# @Update time :
# @Description : 禁用 nouveau + 安装编译依赖


set -e

BLACKLIST_FILE="/etc/modprobe.d/blacklist-nouveau.conf"

red()    { echo -e "\033[31m$*\033[0m"; }
green()  { echo -e "\033[32m$*\033[0m"; }
yellow() { echo -e "\033[33m$*\033[0m"; }

# 必须 root
if [[ $EUID -ne 0 ]]; then
    red "请使用 sudo 运行本脚本"
    exit 1
fi

#---------- 1. 安装编译依赖 ----------
green "==> [1/3] 安装编译依赖..."
apt-get update -qq
apt-get install -y build-essential pkg-config libglvnd-dev \
    "linux-headers-$(uname -r)"

#---------- 2. 禁用 nouveau ----------
green "==> [2/3] 写入 nouveau 黑名单..."
cat > "$BLACKLIST_FILE" <<EOF
blacklist nouveau
options nouveau modeset=0
EOF
green "    已写入 $BLACKLIST_FILE"

#---------- 3. 更新 initramfs ----------
green "==> [3/3] 更新 initramfs..."
update-initramfs -u

echo
green "==================== 完成 ===================="
yellow "请重启系统使配置生效:  sudo reboot"
yellow "重启后验证 nouveau 是否禁用:  lsmod | grep nouveau"
yellow "(无输出即表示已禁用，可继续安装 NVIDIA 驱动)"
green "=============================================="
