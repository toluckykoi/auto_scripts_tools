#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-12-01 14:05:23
# @version     : bash
# @Update time :
# @Description : 禁用 nouveau + 安装编译依赖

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


set -e

BLACKLIST_FILE="/etc/modprobe.d/blacklist-nouveau.conf"

red()    { echo -e "\033[31m$*\033[0m"; }
green()  { echo -e "\033[32m$*\033[0m"; }
yellow() { echo -e "\033[33m$*\033[0m"; }

# 必须 root
if [[ $EUID -ne 0 ]]; then
    red "$(t "请使用 sudo 运行本脚本" "Please run this script with sudo")"
    exit 1
fi

#---------- 1. 安装编译依赖 ----------
green "$(t "==> [1/3] 安装编译依赖..." "==> [1/3] Installing build dependencies...")"
apt-get update -qq
apt-get install -y build-essential pkg-config libglvnd-dev \
    "linux-headers-$(uname -r)"

#---------- 2. 禁用 nouveau ----------
green "$(t "==> [2/3] 写入 nouveau 黑名单..." "==> [2/3] Writing nouveau blacklist...")"
cat > "$BLACKLIST_FILE" <<EOF
blacklist nouveau
options nouveau modeset=0
EOF
green "$(t "    已写入 $BLACKLIST_FILE" "    Written to $BLACKLIST_FILE")"

#---------- 3. 更新 initramfs ----------
green "$(t "==> [3/3] 更新 initramfs..." "==> [3/3] Updating initramfs...")"
update-initramfs -u

echo
green "$(t "==================== 完成 ====================" "==================== Done ====================")"
yellow "$(t "请重启系统使配置生效:  sudo reboot" "Please reboot to apply the changes:  sudo reboot")"
yellow "$(t "重启后验证 nouveau 是否禁用:  lsmod | grep nouveau" "Verify nouveau is disabled after reboot:  lsmod | grep nouveau")"
yellow "$(t "(无输出即表示已禁用，可继续安装 NVIDIA 驱动)" "(No output means it is disabled; you can now install the NVIDIA driver)")"
green "=============================================="
