#!/bin/bash
# @Author: 蓝陌
# @Date:   2024-07-10 15:47:06
# @Last Modified time: 2025-03-23 22:58:06
# ROS rosdep 换源, 适用 ROS1 和 ROS2（不要使用sudo或者root运行）

# 原：
# sudo rosdep init
# rosdep update

# 更换：
# 手动模拟 rosdep init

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

sudo mkdir -p /etc/ros/rosdep/sources.list.d/
sudo cp ./Ros_Distro/20-default.list /etc/ros/rosdep/sources.list.d/

# 为 rosdep update 换源
export ROSDISTRO_INDEX_URL=https://mirrors.ustc.edu.cn/rosdistro/index-v4.yaml
rosdep update

# 每次 rosdep update 之前，均需要增加该环境变量
# 为了持久化该设定，可以将其写入 .bashrc 中，例如
echo '' >> ~/.bashrc
echo '' >> ~/.bashrc
echo "# ROS Distro" >> ~/.bashrc
echo 'export ROSDISTRO_INDEX_URL=https://mirrors.ustc.edu.cn/rosdistro/index-v4.yaml' >> ~/.bashrc
echo '' >> ~/.bashrc

echo "$(t "rosdep 初始化完成！" "rosdep init done!")"
