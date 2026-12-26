#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-04-25 10:59:52
# @version     : bash
# @Update time :
# @Description : 编译安装ProtoBuf程序脚本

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

# 获取系统信息
get_system_info() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        OS_NAME="${NAME}"
        OS_VERSION="${VERSION_ID}"
    elif [ -f /etc/redhat-release ]; then
        OS_NAME=$(cat /etc/redhat-release | awk '{print $1}')
        OS_VERSION=$(cat /etc/redhat-release | awk '{print $4}')
    else
        OS_NAME="Unknown"
        OS_VERSION="Unknown"
    fi
    echo "$(t "检测到系统: ${OS_NAME} ${OS_VERSION}" "Detected system: ${OS_NAME} ${OS_VERSION}")"
}

# 获取总内存（MB）
get_total_memory_mb() {
    local mem_kb=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    echo $((mem_kb / 1024))
}

# 获取总Swap（MB）
get_total_swap_mb() {
    local swap_kb=$(grep SwapTotal /proc/meminfo | awk '{print $2}')
    echo $((swap_kb / 1024))
}

# 检查是否有Swap
has_swap() {
    local swap_mb=$(get_total_swap_mb)
    if [ "$swap_mb" -gt 0 ]; then
        return 0  # 有Swap
    else
        return 1  # 无Swap
    fi
}

# 检查总内存是否小于4GB
is_low_memory() {
    local mem_mb=$(get_total_memory_mb)
    local swap_mb=$(get_total_swap_mb)
    local total_mb=$((mem_mb + swap_mb))
    echo "$(t "总内存: ${total_mb} MB (内存: ${mem_mb} MB + Swap: ${swap_mb} MB)" "Total memory: ${total_mb} MB (RAM: ${mem_mb} MB + Swap: ${swap_mb} MB)")"
    if [ "$total_mb" -lt 4096 ]; then
        return 0  # 内存不足4G
    else
        return 1  # 内存充足
    fi
}

# 安装依赖
install_dependencies() {
    echo "$(t "========== 安装系统依赖 ==========" "========== Installing system dependencies ==========")"
    get_system_info

    case "${OS_NAME}" in
        *Ubuntu*|*Debian*)
            sudo apt-get update
            sudo apt-get install autoconf automake libtool curl make g++ unzip -y
            ;;
        *CentOS*|*Red*|*Rocky*|*Alma*)
            sudo yum install -y autoconf automake libtool curl make gcc-c++ unzip
            ;;
        *Fedora*)
            sudo dnf install -y autoconf automake libtool curl make gcc-c++ unzip
            ;;
        *Alibaba*)
            sudo dnf install -y autoconf automake libtool curl make gcc-c++ unzip || \
            sudo yum install -y autoconf automake libtool curl make gcc-c++ unzip
            ;;
        *)
            echo "$(t "不支持的系统: ${OS_NAME}, 尝试使用 apt-get 安装依赖..." "Unsupported system: ${OS_NAME}, trying to install dependencies with apt-get...")"
            sudo apt-get install autoconf automake libtool curl make g++ unzip -y 2>/dev/null || \
            sudo yum install -y autoconf automake libtool curl make gcc-c++ unzip 2>/dev/null
            ;;
    esac
    echo "$(t "依赖安装完成" "Dependencies installed")"
}

# 下载并检查文件
download_protobuf() {
    local url="http://github.808066.xyz:38000/https://github.com/protocolbuffers/protobuf/releases/download/v21.11/protobuf-all-21.11.zip"
    local filename="protobuf-all-21.11.zip"
    local target_dir="~"

    echo "$(t "========== 下载 ProtoBuf 源码 ==========" "========== Downloading ProtoBuf source ==========")"

    # 解析 ~ 为实际路径
    target_dir=$(eval echo "$target_dir")
    cd "$target_dir" || { echo "$(t "无法进入目录: $target_dir" "Cannot enter directory: $target_dir")"; return 1; }

    echo "$(t "下载目录: $(pwd)" "Download directory: $(pwd)")"

    # 检查文件是否已存在且完整
    if [ -f "$filename" ]; then
        local existing_size=$(stat -c%s "$filename" 2>/dev/null || stat -f%z "$filename" 2>/dev/null)
        echo "$(t "文件已存在: $filename (${existing_size} bytes)" "File already exists: $filename (${existing_size} bytes)")"
        read -p "$(t "是否重新下载? (y/N): " "Download again? (y/N): ")" confirm
        if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
            echo "$(t "使用现有文件" "Using existing file")"
        else
            echo "$(t "重新下载..." "Downloading again...")"
            rm -f "$filename"
            wget -c "$url" || { echo "$(t "下载失败" "Download failed")"; return 1; }
        fi
    else
        wget -c "$url" || { echo "$(t "下载失败" "Download failed")"; return 1; }
    fi

    # 检查文件是否存在
    if [ ! -f "$filename" ]; then
        echo "$(t "错误: 文件下载失败" "Error: file download failed")"
        return 1
    fi

    # 检查文件大小是否合理（至少大于1MB）
    local file_size=$(stat -c%s "$filename" 2>/dev/null || stat -f%z "$filename" 2>/dev/null)
    if [ "$file_size" -lt 1048576 ]; then
        echo "$(t "错误: 文件大小异常 (${file_size} bytes)，可能下载不完整" "Error: abnormal file size (${file_size} bytes), download may be incomplete")"
        return 1
    fi

    echo "$(t "文件检查通过: ${file_size} bytes" "File check passed: ${file_size} bytes")"
    return 0
}

# 主函数
main() {
    local make_j_flag="-j$(nproc)"

    echo "$(t "========== 开始编译安装 ProtoBuf ==========" "========== Starting ProtoBuf build and installation ==========")"
    echo "$(t "开始时间: $(date)" "Start time: $(date)")"

    # 检查内存并设置编译参数
    if is_low_memory; then
        echo "$(t "检测到内存不足 4GB，使用单线程编译: -j1" "Less than 4GB memory detected, using single-threaded build: -j1")"
        make_j_flag="-j1"
    else
        echo "$(t "使用多线程编译: ${make_j_flag}" "Using multi-threaded build: ${make_j_flag}")"
    fi

    # 安装依赖
    install_dependencies

    # 下载源码
    download_protobuf || exit 1

    # 解压
    echo "$(t "========== 解压源码 ==========" "========== Extracting source ==========")"
    cd "$(eval echo ~)" || exit 1
    rm -rf protobuf-21.11
    unzip -o protobuf-all-21.11.zip

    cd protobuf-21.11

    # 编译
    echo "$(t "========== 编译 ProtoBuf ==========" "========== Building ProtoBuf ==========")"
    ./autogen.sh
    ./configure

    make ${make_j_flag}

    # 检查Swap，决定是否运行测试
    echo "$(t "========== 运行测试 ==========" "========== Running tests ==========")"
    if has_swap; then
        echo "$(t "检测到Swap内存，运行测试..." "Swap memory detected, running tests...")"
        make ${make_j_flag} check
    else
        echo "$(t "未检测到Swap内存，跳过测试 (make check)" "No swap memory detected, skipping tests (make check)")"
    fi

    # 安装
    echo "$(t "========== 安装 ProtoBuf ==========" "========== Installing ProtoBuf ==========")"
    sudo make install
    sudo ldconfig

    # 验证
    echo "$(t "========== 验证安装 ==========" "========== Verifying installation ==========")"
    protoc --version

    echo "$(t "完成时间: $(date)" "Finish time: $(date)")"
    echo "$(t "========== ProtoBuf 安装完成 ==========" "========== ProtoBuf installation completed ==========")"
}

main "$@"
