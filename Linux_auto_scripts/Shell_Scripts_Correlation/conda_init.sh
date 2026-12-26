#!/bin/bash
# @Author: 幸运的锦鲤
# @Date:   2024-11-08 22:31:06
# @Last Modified time: 
# anaconda3/miniconda3 环境初始化
##################################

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
#1.关闭默认base环境
#2.更换为清华源镜像
#3.安装补全插件
##################################


[ $(id -u) -eq 0 ] && echo "$(t "请不要使用 sudo 或 root 来执行此脚本！" "Please do not run this script with sudo or as root!")" && exit 1

read -ep "$(t "PS: 此脚本仅用于对Anaconda3/Miniconda3安装后的环境初始化，主要配置有以下：
1.禁止自动激活base环境
2.安装自动补全插件
3.配置加速下载源
确认输入'y'继续，输入'n'取消配置：" "PS: This script only initializes the Anaconda3/Miniconda3 environment after installation. Main configurations:
1. Disable auto-activation of the base environment
2. Install the auto-completion plugin
3. Configure a faster download mirror
Enter 'y' to continue, or 'n' to cancel: ")" input

case $input in
    [Yy]* )
        echo "$(t "开始配置..." "Starting configuration...")"
        ;;
    [Nn]* )
        echo "$(t "已取消配置" "Configuration cancelled")"
        exit 0
        ;;
    * )
        echo "$(t "无效输入，请输入 'y' 或 'n'" "Invalid input, please enter 'y' or 'n'")"
        exit 1
        ;;
esac

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# /auto_scripts_tools/xxxx
script_dir="$(dirname "$script_dir")"

CONDA_ROOT='$CONDA_ROOT'

# 检查 conda 环境
if ! command -v conda &> /dev/null; then
    echo "$(t "Conda 未安装。" "Conda is not installed.")"
    echo "$(t "请安装 Conda 后重试。" "Install conda and try again.")"
    exit 1
fi

cp ./conda_conf/condarc ~/.condarc

conda clean -i <<EOF
y
EOF

conda install -c conda-forge conda-bash-completion <<EOF
y
EOF

if [ $? -eq 0 ]; then echo "$(t "补全插件安装完成." "Completion plugin installed.")"; else echo "$(t "安装过程出现问题，请手动处理！！！" "Installation failed, please handle it manually!!!")" && exit 1; fi

conda_dir=$(conda info | grep "base environment")
conda_path=$(echo $conda_dir | awk '{print $4}')

echo '' >> ~/.bashrc
echo '# <- set to your Anaconda/Miniconda installation directory' >> ~/.bashrc
cat >> ~/.bashrc <<EOF
CONDA_ROOT=$conda_path
if [[ -r $CONDA_ROOT/etc/profile.d/bash_completion.sh ]]; then
    source $CONDA_ROOT/etc/profile.d/bash_completion.sh
else
    echo "WARNING: could not find conda-bash-completion setup script"
fi
EOF
echo '' >> ~/.bashrc

echo "$(t "conda_init.sh 执行完毕，请重启终端!" "conda_init.sh finished, please restart your terminal!")"
