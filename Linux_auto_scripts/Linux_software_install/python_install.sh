#!/bin/bash
# Author: 蓝陌
# VERSION="2022-04-19"
# Date:   2022-04-9 14:59:26
# Modify: 2022-4-21 01:02:50
# 以编译的方式安装 Python
# centos_7 是自带Python 2.7.5
# ubuntu_18 是自带Python 2.7.5
# ubuntu_20 是自带Python 3.8
# 以上都没有安装 pip
# 需要提前安装好 make gcc ！！！
# 需要使用 source 运行此脚本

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

# 安装前需要检查的是否安装有 wget make gcc !!!!

echo " "
echo "$(t "注意：请使用soure命令执行此脚本" "Note: please run this script with the source command")"
echo " "
echo "$(t "1：安装Python2.7.15" "1: Install Python 2.7.15")"
echo "$(t "2：安装Python3.8.8" "2: Install Python 3.8.8")"
echo "$(t "3：取消" "3: Cancel")"
echo " "
read -p "$(t "请选择需要安装的 python 程序：" "Please select the Python version to install: ")" pythonx

# Python 2.x (2.7.)安装脚本：
if ((pythonx==1)); then
    echo "$(t "----------Python 2.7.5 开始安装----------" "----------Starting Python 2.7.5 installation----------")"
    sleep 3
    wget https://www.python.org/ftp/python/2.7.15/Python-2.7.15.tgz
    tar zxvf Python-2.7.15.tgz
    cd Python-2.7.15
    ./configure --prefix=/usr/local/python2
    make && make install
    ln -s /usr/local/python2/bin/python2.7 /usr/bin/python2


# Python 3.x (3.8.8)安装脚本：
elif ((pythonx==2)); then
    echo "$(t "----------Python 3.8.8 开始安装----------" "----------Starting Python 3.8.8 installation----------")"
    sleep 3
    wget https://www.python.org/ftp/python/3.8.8/Python-3.8.8.tgz
    tar zxvf Python-3.8.8.tgz
    cd Python-3.8.8
    ./configure --prefix=/usr/local/python3
    make && make install
    ln -s /usr/local/python3/bin/python3.8 /usr/bin/python3
fi


# python pip 安装脚本
# 1 是 Ubuntu 系统
# 2 是 centos 系统
echo "$(t "##########-pip开始安装-##########" "##########-Starting pip installation-##########")"
echo " "
echo "$(t "1：Ubuntu_20" "1: Ubuntu_20")"
echo "$(t "2：Centos_7" "2: Centos_7")"
echo "$(t "3：取消" "3: Cancel")"
echo "$(t "4：本脚本不适应于ubuntu_18" "4: This script does not apply to ubuntu_18")"
echo " "
read -p "$(t "请选择本机系统：" "Please select your system: ")" system

if ((system==1)); then
    echo "$(t "----------Python pip 开始安装----------" "----------Starting Python pip installation----------")"
    sleep 3
    apt-get update
    apt-get -y install python3-pip --fix-missing
    rm /usr/bin/pip

# Ubuntu 20 弃用 pip
# Ubuntu 20已经无法通过apt来安装python2的pip2了，只能安装python3的pip
# 同时使用 get-pip.py 也无法安装，暂时无法解决

elif ((system==2)); then
  yum -y install epel-release

  ln -s /usr/local/python3/bin/pip3 /usr/bin/pip3
  pip3 install --upgrade pip


fi

