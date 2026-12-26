#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-04-22 11:21:36
# @version     : bash
# @Update time :
# @Description : cJSON 编译安装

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


REPO_URL="https://gitee.com/inacceleration/cJSON.git"
PROJECT_NAME="cJSON"
CLEAN_BUILD=false
RECLONE=false
JOBS=$(nproc)  # 默认使用所有 CPU 核心

while [[ "$#" -gt 0 ]]; do
    case $1 in
        -j*)
            JOBS="${1#-j}"
            ;;
        --clean)
            CLEAN_BUILD=true
            ;;
        --reclone)
            RECLONE=true
            ;;
        -h|--help)
            echo "$(t "用法: $0 [-j<线程数>] [--clean] [--reclone]" "Usage: $0 [-j<jobs>] [--clean] [--reclone]")"
            echo "$(t "示例: $0 -j1 --clean" "Example: $0 -j1 --clean")"
            exit 0
            ;;
        *)
            echo "$(t "未知参数: $1" "Unknown argument: $1")"
            exit 1
            ;;
    esac
    shift
done

cd $HOME || { echo "$(t "无法进入 \$HOME" "Cannot enter \$HOME")"; exit 1; }

if [ "$RECLONE" = true ]; then
    echo "$(t "正在强制重新克隆 $PROJECT_NAME..." "Force recloning $PROJECT_NAME...")"
    rm -rf "$PROJECT_NAME"
fi

if [ ! -d "$PROJECT_NAME" ]; then
    echo "$(t "正在克隆仓库..." "Cloning repository...")"
    git clone "$REPO_URL" "$PROJECT_NAME" || { echo "$(t "克隆失败" "Clone failed")"; exit 1; }
else
    echo "$(t "项目已存在: $PROJECT_NAME" "Project already exists: $PROJECT_NAME")"
fi

cd "$PROJECT_NAME" || { echo "$(t "无法进入 $PROJECT_NAME" "Cannot enter $PROJECT_NAME")"; exit 1; }

if [ "$CLEAN_BUILD" = true ]; then
    echo "$(t "正在清理 build 目录..." "Cleaning build directory...")"
    sudo rm -rf build
    exit 1
fi

mkdir -p build && cd build || { echo "$(t "无法创建 build 目录" "Cannot create build directory")"; exit 1; }

echo "$(t "运行 CMake 配置..." "Running CMake configuration...")"
cmake .. || { echo "$(t "CMake 配置失败" "CMake configuration failed")"; exit 1; }

echo "$(t "使用 $JOBS 个线程进行编译..." "Building with $JOBS threads...")"
make -j$JOBS || { echo "$(t "编译失败" "Build failed")"; exit 1; }

echo "$(t "正在安装 cJSON..." "Installing cJSON...")"
sudo make install || { echo "$(t "安装失败" "Installation failed")"; exit 1; }

echo "$(t "查找 cJSON.h 的安装位置..." "Locating installed cJSON.h...")"
sudo find /usr -name "cJSON.h"

echo "$(t "✅ cJSON 编译完成..." "✅ cJSON build complete...")"
