#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-05-06 11:14:32
# @version     : bash
# @Update time : 2025-08-09 11:14:32
# @Description : 编译安装 opencv 默认安装版本为 4.1.1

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


read -ep "$(t "请输入需要编译安装 OpenCV 版本 (默认 4.1.1): " "Enter the OpenCV version to build (default 4.1.1): ")" input_version

if [ -z "$input_version" ]; then
    OPENCV_VERSION="4.1.1"
else
    OPENCV_VERSION="$input_version"
fi

echo "$(t "使用的 OpenCV 版本: $OPENCV_VERSION" "Using OpenCV version: $OPENCV_VERSION")"
sleep 2
PROJECT_NAME="opencv-${OPENCV_VERSION}"
ZIP_NAME="${PROJECT_NAME}.zip"
CLEAN_BUILD=false
REDOWNLOAD=false
JOBS=$(nproc)

echo "$(t "请选择 OpenCV 源码获取方式:" "Choose how to obtain the OpenCV source:")"
echo "$(t "  1) 在线下载 (默认)" "  1) Download online (default)")"
echo "$(t "  2) 使用本地文件" "  2) Use a local file")"
read -ep "$(t "请选择 [1/2] (默认 1): " "Select [1/2] (default 1): ")" source_choice

if [ "$source_choice" = "2" ]; then
    USE_LOCAL=true
else
    USE_LOCAL=false
fi

while [[ "$#" -gt 0 ]]; do
    case $1 in
        -j*)
            JOBS="${1#-j}"
            ;;
        --clean)
            CLEAN_BUILD=true
            ;;
        --redownload)
            REDOWNLOAD=true
            ;;
        -h|--help)
            echo "$(t "用法: $0 [-j<线程数>] [--clean] [--redownload]" "Usage: $0 [-j<jobs>] [--clean] [--redownload]")"
            echo "$(t "示例: $0 -j8 --clean" "Example: $0 -j8 --clean")"
            exit 0
            ;;
        *)
            echo "$(t "未知参数: $1" "Unknown argument: $1")"
            exit 1
            ;;
    esac
    shift
done

echo "$(t "更新 apt 包..." "Updating apt packages...")"
sudo apt update -y || { echo "$(t "apt update 失败" "apt update failed")"; exit 1; }

echo "$(t "安装 OpenCV 编译依赖..." "Installing OpenCV build dependencies...")"
sudo apt-get -y install \
    build-essential libgtk2.0-dev libjpeg-dev libtiff5-dev libopenexr-dev libtbb-dev \
    libavcodec-dev libavformat-dev libswscale-dev libgtk-3-dev \
    libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev pkg-config \
    || { echo "$(t "依赖安装失败" "Dependency installation failed")"; exit 1; }
sudo cp -r /usr/local/include/eigen3/* /usr/include/

cd $HOME || { echo "$(t "无法进入 \$HOME" "Cannot enter \$HOME")"; exit 1; }

if [ "$REDOWNLOAD" = true ]; then
    echo "$(t "正在清理已有源码和压缩包..." "Cleaning existing source and archive...")"
    rm -rf "$PROJECT_NAME"
    rm -f "$ZIP_NAME"
    exit 1
fi

if [ "$USE_LOCAL" = true ]; then
    echo "$(t "请输入本地 OpenCV 源码压缩包路径 (zip):" "Enter the local OpenCV source archive path (zip):")"
    read -ep "$(t "本地文件路径: " "Local file path: ")" local_file
    if [ -z "$local_file" ]; then
        echo "$(t "未输入文件路径，退出" "No file path entered, exiting")"
        exit 1
    fi
    if [ ! -f "$local_file" ]; then
        echo "$(t "本地文件不存在: $local_file" "Local file does not exist: $local_file")"
        exit 1
    fi
    echo "$(t "使用本地文件: $local_file" "Using local file: $local_file")"
    cp "$local_file" "$ZIP_NAME"
else
    REPO_ZIP_URL="http://github.808066.xyz:38000/https://github.com/opencv/opencv/archive/refs/tags/${OPENCV_VERSION}.zip"
    if [ ! -f "$ZIP_NAME" ]; then
        echo "$(t "正在下载 OpenCV $OPENCV_VERSION 源码..." "Downloading OpenCV $OPENCV_VERSION source...")"
        wget -O "$ZIP_NAME" "$REPO_ZIP_URL" || { echo "$(t "下载失败" "Download failed")"; exit 1; }
    else
        echo "$(t "OpenCV 压缩包已存在：$ZIP_NAME" "OpenCV archive already exists: $ZIP_NAME")"
    fi
fi

if [ -d "$PROJECT_NAME" ]; then
    echo "$(t "OpenCV 源码目录已存在：$PROJECT_NAME" "OpenCV source directory already exists: $PROJECT_NAME")"
else
    echo "$(t "正在解压 OpenCV 源码..." "Extracting OpenCV source...")"
    unzip "$ZIP_NAME" || { echo "$(t "解压失败" "Extraction failed")"; exit 1; }
fi

cd "$PROJECT_NAME" || { echo "$(t "无法进入 $PROJECT_NAME" "Cannot enter $PROJECT_NAME")"; exit 1; }

if [ ! -d "build" ]; then
    mkdir build || { echo "$(t "错误：无法创建 build 目录" "Error: cannot create build directory")"; exit 1; }
fi
cd build || { echo "$(t "错误：无法进入 build 目录" "Error: cannot enter build directory")"; exit 1; }

if [ "$CLEAN_BUILD" = true ]; then
    echo "$(t "清理 build 目录..." "Cleaning build directory...")"
    rm -rf ./*
    exit 0
fi

echo "$(t "运行 CMake 配置..." "Running CMake configuration...")"
cmake .. \
    -DWITH_GTK=ON \
    || { echo "$(t "CMake 配置失败" "CMake configuration failed")"; exit 1; }

echo "$(t "使用 $JOBS 个线程进行编译..." "Building with $JOBS threads...")"
make -j${JOBS} || { echo "$(t "编译失败" "Build failed")"; exit 1; }

echo "$(t "正在安装 OpenCV 到系统目录..." "Installing OpenCV to the system directory...")"
sudo make install || { echo "$(t "安装失败" "Installation failed")"; exit 1; }

echo "$(t "验证 OpenCV 版本..." "Verifying OpenCV version...")"
pkg-config opencv --modversion || echo "$(t "pkg-config 未找到 opencv，请检查环境变量或安装路径" "pkg-config could not find opencv; please check environment variables or install path")"

echo "$(t "✅ OpenCV $OPENCV_VERSION 安装完成！" "✅ OpenCV $OPENCV_VERSION installation complete!")"
