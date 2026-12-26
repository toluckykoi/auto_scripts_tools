#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-11-08
# @version     : bash
# @Update time : 2026-11-08
# @Description : Flutter SDK 安装脚本 - 使用官方二进制包安装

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

set -euo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 默认配置
DEFAULT_FLUTTER_VERSION="3.47.9"          # 稳定版
FLUTTER_VERSION="${FLUTTER_VERSION:-$DEFAULT_FLUTTER_VERSION}"
CHANNEL="${FLUTTER_CHANNEL:-stable}"       # stable / beta / dev
ARCH="$(uname -m)"
INSTALL_DIR="/opt/flutter"
DOWNLOAD_DIR="/tmp/flutter_install_$$"

# 下载源配置（默认官方源，可切换镜像源）
FLUTTER_MIRROR="${FLUTTER_MIRROR:-official}"     # official / mirror_cn
OFFICIAL_BASE_URL="https://storage.googleapis.com/flutter_infra_release/releases"
MIRROR_BASE_URL="https://storage.flutter-io.cn/flutter_infra_release/releases"

# 日志函数
log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# 显示帮助信息
show_help() {
    cat << EOF
$(t "用法: $0 [选项]" "Usage: $0 [options]")

$(t "选项:" "Options:")
    -v, --version VERSION    $(t "指定 Flutter 版本 (默认: $DEFAULT_FLUTTER_VERSION)" "Specify Flutter version (default: $DEFAULT_FLUTTER_VERSION)")
    -c, --channel CHANNEL    $(t "指定发布渠道 stable/beta/dev (默认: stable)" "Specify release channel stable/beta/dev (default: stable)")
    -d, --dir DIR            $(t "指定安装目录 (默认: $INSTALL_DIR)" "Specify installation directory (default: $INSTALL_DIR)")
    -m, --mirror MIRROR      $(t "下载源 official/mirror_cn (默认: $FLUTTER_MIRROR)" "Download source official/mirror_cn (default: $FLUTTER_MIRROR)")
    --no-mirror             $(t "不使用镜像源（等价于 -m official）" "Do not use mirror (equivalent to -m official)")
    -y, --yes                $(t "跳过版本确认提示" "Skip version confirmation prompt")
    --dry-run               $(t "仅显示将要执行的操作，不实际执行" "Show actions to be performed only, do not execute")
    -h, --help              $(t "显示此帮助信息" "Show this help message")

$(t "示例:" "Examples:")
    $0                          $(t "# 安装最新稳定版到 /opt/flutter" "# Install latest stable version to /opt/flutter")
    $0 -v 3.32.0                $(t "# 安装指定版本" "# Install a specific version")
    $0 -c beta                  $(t "# 安装最新 beta 版" "# Install latest beta version")
    $0 -d ~/flutter             $(t "# 安装到指定目录" "# Install to a specific directory")
    $0 -m mirror_cn             $(t "# 使用国内镜像源 (storage.flutter-io.cn)" "# Use China mirror (storage.flutter-io.cn)")
    $0 --dry-run                $(t "# 预览安装步骤" "# Preview installation steps")

$(t "环境变量:" "Environment variables:")
    FLUTTER_VERSION      $(t "覆盖默认版本号" "Override the default version")
    FLUTTER_CHANNEL      $(t "覆盖默认渠道" "Override the default channel")
    FLUTTER_MIRROR       $(t "覆盖默认下载源" "Override the default download source")

$(t "说明:" "Notes:")
    $(t "- 仅支持 x86_64 架构 (官方 Linux 发布包仅提供 x64)" "- Only supports x86_64 architecture (official Linux releases only provide x64)")
    $(t "- 安装后自动配置 PUB_HOSTED_URL 与 FLUTTER_STORAGE_BASE_URL (国内镜像)" "- Automatically configures PUB_HOSTED_URL and FLUTTER_STORAGE_BASE_URL after installation (China mirror)")
    $(t "- 依赖的 Linux 构建工具（如 clang、cmake 等）需通过 flutter doctor 检测后安装" "- Required Linux build tools (such as clang, cmake, etc.) must be installed after checking with flutter doctor")
EOF
}

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--version)
            FLUTTER_VERSION="$2"
            shift 2
            ;;
        -c|--channel)
            CHANNEL="$2"
            shift 2
            ;;
        -d|--dir)
            INSTALL_DIR="$2"
            shift 2
            ;;
        -m|--mirror)
            FLUTTER_MIRROR="$2"
            shift 2
            ;;
        --no-mirror)
            FLUTTER_MIRROR="official"
            shift
            ;;
        -y|--yes)
            SKIP_CONFIRM=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            log_error "$(t "未知选项: $1" "Unknown option: $1")"
            show_help
            exit 1
            ;;
    esac
done

SKIP_CONFIRM="${SKIP_CONFIRM:-false}"
DRY_RUN="${DRY_RUN:-false}"

# 架构检查（官方 Linux 发布包仅支持 x86_64）
check_arch() {
    case "$ARCH" in
        x86_64)
            log_success "$(t "架构支持: x86_64" "Supported architecture: x86_64")"
            ;;
        *)
            log_error "$(t "不支持的架构: $ARCH" "Unsupported architecture: $ARCH")"
            log_error "$(t "Flutter 官方 Linux 发布包仅提供 x86_64 架构" "Official Flutter Linux releases only provide x86_64 architecture")"
            log_info "$(t "如为 ARM64 设备，请参考官方文档从源码构建: https://github.com/flutter/flutter" "For ARM64 devices, please build from source as described in the official docs: https://github.com/flutter/flutter")"
            exit 1
            ;;
    esac
}

# 检查版本号格式（防止命令注入）
validate_version() {
    if [[ ! "$FLUTTER_VERSION" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?(-[0-9a-zA-Z.]+)*$ ]]; then
        log_error "$(t "无效的版本号格式: $FLUTTER_VERSION" "Invalid version format: $FLUTTER_VERSION")"
        exit 1
    fi
    if [[ ! "$CHANNEL" =~ ^(stable|beta|dev)$ ]]; then
        log_error "$(t "无效的渠道: $CHANNEL (可选: stable/beta/dev)" "Invalid channel: $CHANNEL (options: stable/beta/dev)")"
        exit 1
    fi
}

# 构建下载 URL
BUILD_TARBALL="flutter_linux_${FLUTTER_VERSION}-${CHANNEL}.tar.xz"
BUILD_URL=""
if [[ "$FLUTTER_MIRROR" == "mirror_cn" ]]; then
    BUILD_URL="${MIRROR_BASE_URL}/${CHANNEL}/linux/${BUILD_TARBALL}"
else
    BUILD_URL="${OFFICIAL_BASE_URL}/${CHANNEL}/linux/${BUILD_TARBALL}"
fi

# 预检查
preflight_check() {
    log_info "$(t "开始预检查..." "Starting preflight checks...")"

    # 检查是否为 root 或有 sudo 权限 (dry-run 模式跳过)
    # 注意：不能用 sudo -n 判定，普通用户的 sudo 需要密码，-n 会直接失败
    if [[ "$DRY_RUN" != "true" ]] && [[ $EUID -ne 0 ]]; then
        if ! command -v sudo &>/dev/null; then
            log_error "$(t "需要 root 权限或 sudo 才能安装到 $INSTALL_DIR" "root privileges or sudo are required to install to $INSTALL_DIR")"
            exit 1
        fi
        # 已有 sudo 凭据缓存则直接通过，否则交互式验证一次（会提示输入密码）
        if ! sudo -n true 2>/dev/null; then
            log_info "$(t "安装到 $INSTALL_DIR 需要 sudo 权限" "sudo permission is required to install to $INSTALL_DIR")"
            if ! sudo -v; then
                log_error "$(t "未获得 sudo 权限，无法安装到 $INSTALL_DIR" "sudo permission not granted, cannot install to $INSTALL_DIR")"
                exit 1
            fi
        fi
    fi

    # 检查必要工具
    for cmd in wget tar xz; do
        if ! command -v "$cmd" &>/dev/null; then
            log_error "$(t "缺少必要工具: $cmd" "Missing required tool: $cmd")"
            exit 1
        fi
    done

    # 检查是否已安装
    if [[ -x "$INSTALL_DIR/flutter/bin/flutter" ]] && command -v flutter &>/dev/null; then
        local current_version
        current_version=$(flutter --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
        log_warn "$(t "检测到已安装的 Flutter: $current_version" "Detected installed Flutter: $current_version")"
        if [[ "$current_version" == "$FLUTTER_VERSION" ]]; then
            log_info "$(t "版本相同，无需重复安装" "Same version, no need to reinstall")"
            exit 0
        fi
        if [[ "$SKIP_CONFIRM" == "true" ]]; then
            log_info "$(t "检测到 --yes 参数，自动覆盖安装" "--yes option detected, overwriting installation automatically")"
        else
            read -rp "$(t "是否覆盖安装? [y/N] " "Overwrite existing installation? [y/N] ")" -n 1
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log_info "$(t "取消安装" "Installation cancelled")"
                exit 0
            fi
        fi
    fi

    log_success "$(t "预检查通过" "Preflight checks passed")"
}

# 显示安装计划
show_plan() {
    cat << EOF
========================================
$(t "Flutter 安装计划" "Flutter Installation Plan")
========================================
$(t "版本:         ${FLUTTER_VERSION} (${CHANNEL})" "Version:      ${FLUTTER_VERSION} (${CHANNEL})")
$(t "架构:         ${ARCH}" "Architecture: ${ARCH}")
$(t "安装目录:     ${INSTALL_DIR}" "Install dir:  ${INSTALL_DIR}")
$(t "下载地址:     ${BUILD_URL}" "Download URL: ${BUILD_URL}")
$(t "下载源:       ${FLUTTER_MIRROR} (官方源/国内镜像)" "Source:       ${FLUTTER_MIRROR} (official/China mirror)")
$(t "模拟运行:     ${DRY_RUN}" "Dry run:      ${DRY_RUN}")
========================================
EOF
}

# 执行命令（支持 dry-run）
run_cmd() {
    if [[ "$DRY_RUN" == "true" ]]; then
        echo -e "${YELLOW}[DRY-RUN]${NC} $*"
    else
        eval "$@"
    fi
}

# 下载 Flutter SDK
download_flutter() {
    log_info "$(t "下载 Flutter ${FLUTTER_VERSION} (${CHANNEL})..." "Downloading Flutter ${FLUTTER_VERSION} (${CHANNEL})...")"

    run_cmd "mkdir -p \"$DOWNLOAD_DIR\""
    run_cmd "cd \"$DOWNLOAD_DIR\""

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY-RUN] wget -q --show-progress \"$BUILD_URL\""
        return
    fi

    if ! wget -q --show-progress "$BUILD_URL" -O "$BUILD_TARBALL"; then
        log_error "$(t "下载失败，请检查版本号和网络连接" "Download failed. Please check the version number and network connection")"
        if [[ "$FLUTTER_MIRROR" == "mirror_cn" ]]; then
            log_error "$(t "可尝试切换回官方源: -m official" "Try switching back to the official source: -m official")"
        else
            log_error "$(t "可尝试切换国内镜像源: -m mirror_cn" "Try switching to the China mirror: -m mirror_cn")"
        fi
        exit 1
    fi

    # 验证文件完整性
    if [[ ! -s "$BUILD_TARBALL" ]]; then
        log_error "$(t "下载的文件为空" "Downloaded file is empty")"
        exit 1
    fi

    log_success "$(t "下载完成: $BUILD_TARBALL" "Download complete: $BUILD_TARBALL")"
}

# 安装 Flutter SDK
install_flutter() {
    log_info "$(t "安装 Flutter 到 ${INSTALL_DIR} ..." "Installing Flutter to ${INSTALL_DIR} ...")"

    # 创建安装目录
    run_cmd "sudo mkdir -p \"$INSTALL_DIR\""

    # 删除旧版本
    if [[ -d "$INSTALL_DIR/flutter" ]]; then
        log_warn "$(t "删除旧版本: $INSTALL_DIR/flutter" "Removing old version: $INSTALL_DIR/flutter")"
        run_cmd "sudo rm -rf \"$INSTALL_DIR/flutter\""
    fi

    # 解压新版本
    run_cmd "sudo tar -C \"$INSTALL_DIR\" -xf \"$DOWNLOAD_DIR/$BUILD_TARBALL\""

    # 验证安装
    if [[ "$DRY_RUN" != "true" ]]; then
        if [[ ! -x "$INSTALL_DIR/flutter/bin/flutter" ]]; then
            log_error "$(t "安装失败: 未找到 $INSTALL_DIR/flutter/bin/flutter" "Installation failed: $INSTALL_DIR/flutter/bin/flutter not found")"
            exit 1
        fi
    fi

    log_success "$(t "Flutter 安装完成" "Flutter installation complete")"
}

# 配置环境变量
configure_env() {
    log_info "$(t "配置环境变量..." "Configuring environment variables...")"

    # 获取真实用户（sudo 时为调用用户，非 sudo 为当前用户）
    local real_user="${SUDO_USER:-$(logname 2>/dev/null || echo "$USER")}"
    local real_home
    real_home=$(getent passwd "$real_user" | cut -d: -f6)

    local shell_rc=""
    # 检测用户的默认 shell
    local user_shell
    user_shell=$(getent passwd "$real_user" | cut -d: -f7 | xargs basename)
    case "$user_shell" in
        bash)   shell_rc="$real_home/.bashrc" ;;
        zsh)    shell_rc="$real_home/.zshrc" ;;
        *)      shell_rc="$real_home/.profile" ;;
    esac

    # 检查是否已配置 - 先清理旧配置
    if grep -q '^# Flutter 环境变量$' "$shell_rc" 2>/dev/null; then
        log_warn "$(t "检测到旧的 Flutter 环境变量配置，将替换为新配置" "Old Flutter environment configuration detected, replacing with new configuration")"
        # 删除旧的 Flutter 环境变量配置块（从注释标记到 FLUTTER_STORAGE_BASE_URL 行）
        sed -i '/^# Flutter 环境变量$/,/^export FLUTTER_STORAGE_BASE_URL=[^ ]*$/d' "$shell_rc"
    fi

    # 使用 heredoc 避免变量展开
    if [[ "$DRY_RUN" == "true" ]]; then
        echo -e "${YELLOW}[DRY-RUN]${NC} cat >> \"$shell_rc\" << 'EOF'"
        echo "# Flutter 环境变量"
        echo "export PATH=\$PATH:${INSTALL_DIR}/flutter/bin"
        echo
        echo "# Flutter 国内镜像加速 (如需可注释)"
        echo "export PUB_HOSTED_URL=${FLUTTER_MIRROR_PUB_URL}"
        echo "export FLUTTER_STORAGE_BASE_URL=${FLUTTER_MIRROR_STORAGE_URL}"
        echo -e "  ${YELLOW}EOF${NC}"
    else
        {
            echo "# Flutter 环境变量"
            echo "export PATH=\$PATH:${INSTALL_DIR}/flutter/bin"
            echo
            echo "# Flutter 国内镜像加速 (如需可注释)"
            echo "export PUB_HOSTED_URL=${FLUTTER_MIRROR_PUB_URL}"
            echo "export FLUTTER_STORAGE_BASE_URL=${FLUTTER_MIRROR_STORAGE_URL}"
        } >> "$shell_rc"
    fi

    log_success "$(t "环境变量已添加到 $shell_rc (用户: $real_user)" "Environment variables added to $shell_rc (user: $real_user)")"
}

# 配置国内镜像加速
configure_proxy() {
    if [[ "$FLUTTER_MIRROR" == "mirror_cn" ]]; then
        log_info "$(t "配置国内镜像加速 (storage.flutter-io.cn)..." "Configuring China mirror acceleration (storage.flutter-io.cn)...")"
        FLUTTER_MIRROR_PUB_URL="https://pub.flutter-io.cn"
        FLUTTER_MIRROR_STORAGE_URL="https://storage.flutter-io.cn"
    else
        log_info "$(t "使用官方源，不配置镜像加速" "Using official source, not configuring mirror acceleration")"
        FLUTTER_MIRROR_PUB_URL="https://pub.dev"
        FLUTTER_MIRROR_STORAGE_URL="https://storage.googleapis.com"
    fi

    # 验证
    if [[ "$DRY_RUN" != "true" ]]; then
        run_cmd "export PUB_HOSTED_URL=\"$FLUTTER_MIRROR_PUB_URL\""
        run_cmd "export FLUTTER_STORAGE_BASE_URL=\"$FLUTTER_MIRROR_STORAGE_URL\""
    fi
    log_success "$(t "镜像配置完成: PUB_HOSTED_URL=$FLUTTER_MIRROR_PUB_URL" "Mirror configuration complete: PUB_HOSTED_URL=$FLUTTER_MIRROR_PUB_URL")"
}

# 验证安装
verify_installation() {
    log_info "$(t "验证安装..." "Verifying installation...")"

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "[DRY-RUN] flutter --version"
        log_info "[DRY-RUN] flutter doctor"
        return
    fi

    # 设置环境变量以便当前会话验证
    export PATH="$PATH:${INSTALL_DIR}/flutter/bin"
    export PUB_HOSTED_URL="$FLUTTER_MIRROR_PUB_URL"
    export FLUTTER_STORAGE_BASE_URL="$FLUTTER_MIRROR_STORAGE_URL"

    local version_output
    version_output=$("${INSTALL_DIR}/flutter/bin/flutter" --version 2>&1 || true)
    if [[ -z "$version_output" ]]; then
        log_error "$(t "Flutter 验证失败，请检查安装" "Flutter verification failed. Please check the installation")"
        exit 1
    fi
    log_success "$(t "Flutter 版本: $version_output" "Flutter version: $version_output")"

    log_info "$(t "运行 flutter doctor 检查依赖环境 (可能需要数分钟)..." "Running flutter doctor to check dependencies (may take several minutes)...")"
    "${INSTALL_DIR}/flutter/bin/flutter" doctor 2>&1 | head -30 || true
}

# 清理函数
cleanup() {
    if [[ -d "$DOWNLOAD_DIR" ]]; then
        run_cmd "rm -rf \"$DOWNLOAD_DIR\""
        log_info "$(t "临时文件已清理" "Temporary files cleaned up")"
    fi
}

# 主函数
main() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}     $(t "Flutter SDK 安装脚本 (官方二进制包)" "Flutter SDK Installation Script (Official Binary Package)")${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo

    check_arch
    validate_version
    preflight_check
    configure_proxy
    show_plan

    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "$(t "模拟运行模式，不执行实际操作" "Dry-run mode, no actual operations will be performed")"
        echo
    fi

    download_flutter
    install_flutter
    configure_env
    verify_installation
    cleanup

    echo
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}     $(t "安装完成！" "Installation complete!")${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo
    echo -e "$(t "请运行以下命令使环境变量立即生效:" "Run the following command to apply environment variables immediately:")"
    echo -e "  ${YELLOW}source ~/.bashrc${NC}  $(t "(或对应的 shell 配置文件)" "(or the corresponding shell config file)")"
    echo
    echo -e "$(t "验证安装:" "Verify installation:")"
    echo -e "  ${YELLOW}flutter --version${NC}"
    echo
    echo -e "$(t "创建新项目:" "Create a new project:")"
    echo -e "  ${YELLOW}flutter create my_app${NC}"
    echo -e "  ${YELLOW}cd my_app && flutter run${NC}"
    echo
    echo -e "$(t "检查开发环境依赖:" "Check development environment dependencies:")"
    echo -e "  ${YELLOW}flutter doctor${NC}"
}

# 捕获中断信号
trap cleanup EXIT INT TERM

# 运行主函数
main "$@"