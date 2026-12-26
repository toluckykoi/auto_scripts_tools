#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-12-23 22:43:49
# @version     : bash
# @Update time :
# @Description : 修复 CH340/CH341 设备被 brltty 占用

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

echo "$(t "🔍 检查 brltty 是否正在干扰 CH340/CH341 设备..." "🔍 Checking whether brltty is interfering with CH340/CH341 devices...")"

# 检查 brltty 服务状态
if systemctl is-active --quiet brltty; then
    echo "$(t "⚠️ brltty 服务正在运行，正在停止并禁用..." "⚠️ brltty service is running, stopping and disabling it...")"
else
    echo "$(t "✅ brltty 未在运行，但将继续确保其被屏蔽以防干扰。" "✅ brltty is not running, but it will still be masked to prevent interference.")"
fi

# 停止并屏蔽 brltty
sudo systemctl stop brltty brltty-udev 2>/dev/null || true
sudo systemctl disable brltty brltty-udev 2>/dev/null || true
sudo systemctl mask brltty brltty-udev

echo "$(t "🛡️ brltty 已被屏蔽，不会再占用 USB 串口设备。" "🛡️ brltty has been masked and will no longer occupy USB serial devices.")"

# 可选：卸载 brltty（取消注释下一行即可启用）
# sudo apt remove --purge -y brltty brltty-udev

# 提示用户操作
echo ""
echo "$(t "🔌 请拔下你的 CH340/CH341 设备（如 Arduino、ESP、USB转串口模块），然后重新插入。" "🔌 Please unplug your CH340/CH341 device (e.g. Arduino, ESP, USB-to-serial module) and plug it back in.")"
echo "$(t "📌 之后可通过以下命令确认设备是否识别：" "📌 Then verify whether the device is recognized with:")"
echo "   dmesg | tail"
echo "   ls /dev/ttyUSB*"
echo ""
echo "$(t "✅ 修复完成！" "✅ Fix complete!")"
