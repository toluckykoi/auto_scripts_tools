#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-04-01 00:49:00
# @version     : bash
# @Update time : 
# @Description : 安装字体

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


# 检测包管理器并安装 unzip 和 wget
if command -v apt &> /dev/null; then
    sudo apt update
    sudo apt install -y unzip wget
elif command -v yum &> /dev/null; then
    sudo yum install -y unzip wget
elif command -v dnf &> /dev/null; then
    sudo dnf install -y unzip wget
else
    echo "$(t "无法找到支持的包管理器 (apt, yum 或 dnf)" "No supported package manager found (apt, yum or dnf)")"
    exit 1
fi

mkdir ./my_Fonts
cd ./my_Fonts

wget -c http://web.808066.xyz:200/d/Fonts/CascadiaCode-2111.01.zip
wget -c http://web.808066.xyz:200/d/Fonts/JetBrainsMono-2.304.zip

mkdir ./fonts_CascadiaCode
mkdir ./fonts_JetBrainsMono

unzip CascadiaCode-2111.01.zip -d ./fonts_CascadiaCode/
unzip JetBrainsMono-2.304.zip -d ./fonts_JetBrainsMono/

sudo mkdir /usr/share/fonts/CascadiaCode
sudo mkdir /usr/share/fonts/JetBrainsMono

ls -la /usr/share/fonts/

sudo cp ./fonts_CascadiaCode/ttf/*.ttf /usr/share/fonts/CascadiaCode
ls -la /usr/share/fonts/CascadiaCode/
sudo cp ./fonts_JetBrainsMono/fonts/ttf/*.ttf /usr/share/fonts/JetBrainsMono
ls -la /usr/share/fonts/JetBrainsMono

sudo rm -rf ../my_Fonts

sudo fc-cache -fv
if [ $? -eq 0 ]; then echo "$(t "安装字体完成！" "Fonts installed successfully!")"; else echo "$(t "安装失败，系统缺少 fc-cache 命令，执行：sudo apt install fontconfig 或 sudo dnf install fontconfig" "Installation failed: fc-cache command not found. Run: sudo apt install fontconfig or sudo dnf install fontconfig")"; exit 1; fi

# fc-list | grep CascadiaCode

# 字体设置：
# 'Cascadia Code'
# 'JetBrains Mono'
