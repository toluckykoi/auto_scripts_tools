#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-12-21 15:08:25
# @version     : bash
# @Update time :
# @Description : RustDesk 安装脚本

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


set -e

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}$(t "RustDesk 自动安装脚本." "RustDesk automatic installation script.")${NC}"
echo "----------------------------------------"

# 架构检测
ARCH=$(uname -m)
if [[ "$ARCH" == "x86_64" ]]; then
    DEB_URL1="http://web.808066.xyz:200/d/Linux_software/%E8%BF%9C%E7%A8%8B%E8%BD%AF%E4%BB%B6/rustdesk-1.2.7-x86_64.deb"
    DEB_URL2="https://pan.toluckykoi.com/f/3ysE/rustdesk-1.2.7-x86_64.deb"
    RPM_URL1="http://web.808066.xyz:200/d/Linux_software/%E8%BF%9C%E7%A8%8B%E8%BD%AF%E4%BB%B6/rustdesk-1.4.7-0.x86_64.rpm"
    RPM_URL2="https://pan.toluckykoi.com/f/YOUR_ID/rustdesk-1.4.7-0.x86_64.rpm"
    PKG_FILE="rustdesk-1.2.7-x86_64.deb"
    RPM_FILE="rustdesk-1.4.7-0.x86_64.rpm"
elif [[ "$ARCH" == "aarch64" ]]; then
    DEB_URL1="http://web.808066.xyz:200/d/Linux_software/%E8%BF%9C%E7%A8%8B%E8%BD%AF%E4%BB%B6/rustdesk-1.2.6-aarch64.deb"
    DEB_URL2="https://pan.toluckykoi.com/f/7at3/rustdesk-1.2.6-aarch64.deb"
    RPM_URL1="http://web.808066.xyz:200/d/Linux_software/%E8%BF%9C%E7%A8%8B%E8%BD%AF%E4%BB%B6/rustdesk-1.4.7-0.aarch64.rpm"
    RPM_URL2="https://pan.toluckykoi.com/f/YOUR_ID/rustdesk-1.4.7-0.aarch64.rpm"
    PKG_FILE="rustdesk-1.2.6-aarch64.deb"
    RPM_FILE="rustdesk-1.4.7-0.aarch64.rpm"
else
    echo -e "${RED}$(t "不支持的架构: $ARCH" "Unsupported architecture: $ARCH")${NC}"
    exit 1
fi

# 发行版检测
if [ -f /etc/os-release ]; then
    . /etc/os-release
    DISTRO=$ID
    VERSION_ID=${VERSION_ID:-""}
else
    echo -e "${RED}$(t "无法识别发行版" "Unable to identify distribution")${NC}"
    exit 1
fi

echo "$(t "系统: $DISTRO, 版本: ${VERSION_ID:-未知}, 架构: $ARCH" "System: $DISTRO, version: ${VERSION_ID:-unknown}, architecture: $ARCH")"

# 下载函数（带进度）
download_with_progress() {
    local url1="$1"
    local url2="$2"
    local outfile="$3"

    try_download() {
        local url="$1"
        local of="$2"
        if command -v curl >/dev/null 2>&1; then
            echo -e "${GREEN}$(t "使用 curl 下载..." "Downloading with curl...")${NC}"
            if curl -f -L --progress-bar -o "$of" "$url"; then
                return 0
            fi
        elif command -v wget >/dev/null 2>&1; then
            echo -e "${GREEN}$(t "使用 wget 下载..." "Downloading with wget...")${NC}"
            if wget -q --show-progress --progress=bar:force:noscroll -O "$of" "$url"; then
                return 0
            fi
        else
            echo -e "${RED}$(t "错误：缺少 curl 或 wget" "Error: curl or wget is missing")${NC}"
            exit 1
        fi
        return 1
    }

    # 尝试主链接
    if try_download "$url1" "$outfile"; then
        :
    else
        echo -e "${YELLOW}$(t "主链接失败，尝试备用链接..." "Primary link failed, trying backup link...")${NC}"
        if ! try_download "$url2" "$outfile"; then
            echo -e "${RED}$(t "备用链接也失败" "Backup link also failed")${NC}"
            exit 1
        fi
    fi

    # 验证文件是否有效
    local size
    size=$(stat -c%s "$outfile" 2>/dev/null || stat -f%z "$outfile" 2>/dev/null || echo 0)

    # 如果文件小于 100KB，极可能是错误页面（JSON/HTML）
    if [[ $size -lt 102400 ]]; then  # 100KB
        echo -e "${RED}$(t "警告：下载的文件过小（仅 ${size} 字节），疑似错误响应！" "Warning: downloaded file is too small (${size} bytes), possibly an error response!")${NC}"
        echo -e "${RED}$(t "内容预览：" "Content preview:")${NC}"
        head -n 5 "$outfile"
        echo ""
        rm -f "$outfile"
        exit 1
    fi

    echo -e "${GREEN}$(t "✓ 下载完成且文件有效" "✓ Download completed and file is valid")${NC}"
}

# Ubuntu 18.04 pipewire 处理
handle_ubuntu_pipewire() {
    if [[ "$DISTRO" == "ubuntu" ]] && [[ "$VERSION_ID" == "18.04" ]]; then
        echo -e "${YELLOW}$(t "检测到 Ubuntu 18.04，正在配置 PipeWire..." "Ubuntu 18.04 detected, configuring PipeWire...")${NC}"
        sudo apt update
        sudo apt install -y software-properties-common
        sudo add-apt-repository -y ppa:pipewire-debian/pipewire-upstream
        sudo apt update
    fi
}

# 用户确认函数
confirm_install() {
    while true; do
        read -rp "$(t "是否继续安装 RustDesk？[y/N]: " "Continue installing RustDesk? [y/N]: ")" yn
        case $yn in
            [Yy]* ) return 0;;
            [Nn]*|"") echo -e "${GREEN}$(t "安装已取消。" "Installation cancelled.")${NC}"; exit 0;;
            * ) echo "$(t "请输入 y 或 n。" "Please enter y or n.")";;
        esac
    done
}

# 根据发行版执行安装流程
install_by_distro() {
    case "$DISTRO" in
        ubuntu|debian|linuxmint|pop|kali)
            handle_ubuntu_pipewire
            download_with_progress "$DEB_URL1" "$DEB_URL2" "$PKG_FILE"
            confirm_install
            echo -e "${GREEN}$(t "正在安装 RustDesk..." "Installing RustDesk...")${NC}"
            sudo apt install -fy ./"$PKG_FILE"
            ;;
            
        centos|rhel|almalinux|rocky)
            if [[ $(echo "${VERSION_ID:-0} >= 7" | bc 2>/dev/null) -eq 1 ]]; then
                download_with_progress "$RPM_URL1" "$RPM_URL2" "$RPM_FILE"
                confirm_install
                echo -e "${GREEN}$(t "正在安装 RustDesk..." "Installing RustDesk...")${NC}"
                if command -v dnf >/dev/null 2>&1; then
                    sudo dnf install -y ./"$RPM_FILE"
                else
                    sudo yum localinstall -y ./"$RPM_FILE"
                fi
            else
                echo -e "${RED}$(t "系统版本过低，不支持安装" "System version is too old, installation not supported")${NC}"
                exit 1
            fi
            ;;
            
        fedora)
            download_with_progress "$RPM_URL1" "$RPM_URL2" "$RPM_FILE"
            confirm_install
            echo -e "${GREEN}$(t "正在安装 RustDesk..." "Installing RustDesk...")${NC}"
            sudo dnf install -y ./"$RPM_FILE"
            ;;

        arch|manjaro)
            echo -e "${YELLOW}$(t "Arch 系使用官方 AppImage..." "Arch-based systems use the official AppImage...")${NC}"
            APPIMAGE="rustdesk.AppImage"
            URL="https://github.com/rustdesk/rustdesk/releases/latest/download/rustdesk-${ARCH}.AppImage"
            if command -v curl >/dev/null; then
                curl -L --progress-bar -o "$APPIMAGE" "$URL"
            else
                wget --show-progress --progress=bar:force:noscroll -O "$APPIMAGE" "$URL"
            fi
            chmod +x "$APPIMAGE"
            confirm_install
            echo -e "${GREEN}$(t "AppImage 已就绪，直接运行即可：./$APPIMAGE" "AppImage is ready, run it directly: ./$APPIMAGE")${NC}"
            ;;

        opensuse*)
            echo -e "${YELLOW}$(t "openSUSE 使用官方 AppImage..." "openSUSE uses the official AppImage...")${NC}"
            APPIMAGE="rustdesk.AppImage"
            URL="https://github.com/rustdesk/rustdesk/releases/latest/download/rustdesk-${ARCH}.AppImage"
            if command -v curl >/dev/null; then
                curl -L --progress-bar -o "$APPIMAGE" "$URL"
            else
                wget --show-progress --progress=bar:force:noscroll -O "$APPIMAGE" "$URL"
            fi
            chmod +x "$APPIMAGE"
            confirm_install
            echo -e "${GREEN}$(t "AppImage 已就绪，直接运行即可：./$APPIMAGE" "AppImage is ready, run it directly: ./$APPIMAGE")${NC}"
            ;;

        *)
            echo -e "${RED}$(t "不支持的发行版: $DISTRO" "Unsupported distribution: $DISTRO")${NC}"
            exit 1
            ;;
    esac
}


# 执行安装流程
install_by_distro

# 安装后提示
echo
echo -e "${GREEN}$(t "✓ RustDesk 安装/配置完成！" "✓ RustDesk installation/configuration completed!")${NC}"

# Wayland 登录屏提示
if [[ -f /etc/gdm3/custom.conf ]] || [[ -f /etc/gdm/custom.conf ]]; then
    echo
    echo -e "${YELLOW}$(t "提示：如需远程访问登录界面，请禁用 Wayland：" "Tip: to access the login screen remotely, disable Wayland:")${NC}"
    echo "  $(t "编辑 /etc/gdm3/custom.conf（Ubuntu）或 /etc/gdm/custom.conf（Fedora）" "Edit /etc/gdm3/custom.conf (Ubuntu) or /etc/gdm/custom.conf (Fedora)")"
    echo "  $(t "取消注释并设置：WaylandEnable=false" "Uncomment and set: WaylandEnable=false")"
    echo "  $(t "然后重启系统。" "Then reboot the system.")"
fi

# SELinux 检查
if command -v getenforce >/dev/null 2>&1 && [[ $(getenforce 2>/dev/null) == "Enforcing" ]]; then
    echo
    echo -e "${RED}$(t "⚠️  警告：SELinux 处于 Enforcing 模式，RustDesk 可能无法正常工作！" "⚠️  Warning: SELinux is in Enforcing mode, RustDesk may not work properly!")${NC}"
    echo "  $(t "建议临时设为 permissive：sudo setenforce 0" "Temporarily set to permissive: sudo setenforce 0")"
    echo "  $(t "或创建策略：" "Or create a policy: ")sudo grep 'comm=\"rustdesk\"' /var/log/audit/audit.log | audit2allow -M rustdesk && sudo semodule -i rustdesk.pp"
fi

echo
echo -e "${GREEN}$(t "启动方式：" "How to start:")${NC}"
if [[ "$DISTRO" == "arch" || "$DISTRO" == "manjaro" || "$DISTRO" == "opensuse"* ]]; then
    echo "  $(t "运行：./rustdesk.AppImage" "Run: ./rustdesk.AppImage")"
else
    echo "  $(t "终端输入：rustdesk" "Type in terminal: rustdesk")"
    echo "  $(t "或从应用程序菜单启动" "Or launch from the application menu")"
fi

