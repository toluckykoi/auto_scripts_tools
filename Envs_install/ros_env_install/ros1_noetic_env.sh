#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-04-30 10:53:32
# @version     : bash
# @Update time :
# @Description : ros1 noetic 相关的环境依赖安装脚本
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


# noetic 上失去维护
# ros-$ROS_DISTRO-libuvc
# ros-$ROS_DISTRO-ar-track-alvar

echo "$(t "Ros 相关依赖安装..." "Installing ROS-related dependencies...")"

# ROS
sudo apt install -y ros-$ROS_DISTRO-cv-bridge
sudo apt install -y ros-$ROS_DISTRO-usb-cam
sudo apt install -y ros-$ROS_DISTRO-can-msgs
sudo apt install -y ros-$ROS_DISTRO-tf2-geometry-msgs
sudo apt install -y ros-$ROS_DISTRO-realsense2-camera
sudo apt install -y ros-$ROS_DISTRO-mbf-costmap-core
sudo apt install -y ros-$ROS_DISTRO-mbf-msgs
sudo apt install -y ros-$ROS_DISTRO-costmap-converter
sudo apt install -y ros-$ROS_DISTRO-rtabmap-ros
sudo apt install -y ros-$ROS_DISTRO-async-web-server-cpp
sudo apt install -y ros-$ROS_DISTRO-joy
sudo apt install -y ros-$ROS_DISTRO-ackermann-msgs
sudo apt install -y ros-$ROS_DISTRO-velocity-controllers
sudo apt install -y ros-$ROS_DISTRO-libg2o
sudo apt install -y ros-$ROS_DISTRO-move-base-msgs
sudo apt install -y ros-$ROS_DISTRO-tf2-sensor-msgs
sudo apt install -y ros-$ROS_DISTRO-realsense2-description
sudo apt install -y ros-$ROS_DISTRO-camera-info-manager
sudo apt install -y ros-$ROS_DISTRO-realsense2-camera
sudo apt install -y ros-$ROS_DISTRO-serial
sudo apt install -y ros-$ROS_DISTRO-uuid-msgs
sudo apt install -y ros-$ROS_DISTRO-libuvc-camera ros-$ROS_DISTRO-libuvc-ros
sudo apt install -y ros-$ROS_DISTRO-rgbd-launch
sudo apt install -y ros-$ROS_DISTRO-mavros
sudo apt install -y ros-$ROS_DISTRO-costmap*
sudo apt install -y ros-$ROS_DISTRO-gmapping*
sudo apt install -y ros-$ROS_DISTRO-hector*
sudo apt install -y ros-$ROS_DISTRO-slam-karto*
sudo apt install -y ros-$ROS_DISTRO-octomap*
sudo apt install -y ros-$ROS_DISTRO-cob-map-accessibility-analysis
sudo apt install -y ros-$ROS_DISTRO-rtcm-msgs
sudo apt install -y ros-$ROS_DISTRO-nmea-navsat-driver ros-noetic-geographic-info ros-noetic-gps-common
sudo apt install -y ros-$ROS_DISTRO-catkin-virtualenv ros-noetic-imu-tools
sudo apt install -y ros-$ROS_DISTRO-robot-pose-ekf
sudo apt install -y ros-${ROS_DISTRO}-image-view2
sudo apt install -y ros-${ROS_DISTRO}-rviz-visual-tools
sudo apt install -y ros-${ROS_DISTRO}-jsk-rviz-plugins
sudo apt install -y ros-${ROS_DISTRO}-hector-pose-estimation

# systeam
sudo apt-get install -y portaudio19-dev
sudo apt-get install -y libcrypto++-dev
sudo apt-get install -y libpcap-dev
sudo apt-get install -y libuvc-dev
sudo apt-get install -y libudev-dev
sudo apt-get install -y jstest-gtk
sudo apt-get install -y libsdl1.2-dev libsdl-image1.2-dev
sudo apt-get install -y v4l-utils
sudo apt-get install -y liborocos-bfl-dev libnetpbm10-dev 
sudo apt-get install -y libcoinutils-dev coinor-libclp-dev coinor-libosi-dev coinor-libcbc-dev
sudo apt-get install -y libgoogle-glog-dev libgflags-dev libeigen3-dev
