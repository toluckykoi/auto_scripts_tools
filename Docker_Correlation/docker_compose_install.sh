#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-05-10 08:35:21
# @version     : bash
# @Update time :
# @Description : 安装 docker-compose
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

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 检查是否为 root 用户
check_root() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "${RED}$(t "[错误] 请使用 root 权限运行此脚本" "[Error] Please run this script as root")${NC}"
        exit 1
    fi
}

# 检查 Docker 是否安装
check_docker() {
    if command -v docker &> /dev/null; then
        local version=$(docker --version 2>/dev/null)
        echo -e "${GREEN}$(t "[检查] Docker 已安装: ${version}" "[Check] Docker is installed: ${version}")${NC}"
    else
        echo -e "${RED}$(t "[错误] Docker 未安装，请先安装 Docker" "[Error] Docker is not installed. Please install Docker first")${NC}"
        exit 1
    fi
}

# 检查 docker-compose 是否已安装
check_docker_compose() {
    if command -v docker-compose &> /dev/null; then
        local version=$(docker-compose --version 2>/dev/null)
        echo -e "${GREEN}$(t "[检查] docker-compose 已安装: ${version}" "[Check] docker-compose is installed: ${version}")${NC}"
        sleep 1
        read -p "$(t "是否重新安装？ [y/N]: " "Reinstall? [y/N]: ")" confirm
        if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
            echo "$(t "取消安装" "Installation cancelled")"
            exit 0
        fi
    fi
}

# 安装 docker-compose
install_docker_compose() {
    echo -e "${YELLOW}$(t "[安装] Docker-compose 开始安装..." "[Install] Starting docker-compose installation...")${NC}"

    local os=$(uname -s)
    local arch=$(uname -m)
    local url="http://github.808066.xyz:38000/https://github.com/docker/compose/releases/latest/download/docker-compose-${os}-${arch}"
    local dest="/usr/local/bin/docker-compose"

    echo "$(t "[下载] URL: $url" "[Download] URL: $url")"

    if curl -L --fail --progress-bar "$url" -o "$dest"; then
        chmod +x "$dest"
        ln -sf "$dest" /usr/bin/docker-compose
        echo -e "${GREEN}$(t "[成功] docker-compose 安装完成" "[Success] docker-compose installation complete")${NC}"
    else
        echo -e "${RED}$(t "[错误] 下载失败，请检查网络连接" "[Error] Download failed. Please check your network connection")${NC}"
        exit 1
    fi
}

# 验证安装
verify_install() {
    if command -v docker-compose &> /dev/null; then
        echo -e "${GREEN}$(t "[验证] docker-compose 版本:" "[Verify] docker-compose version:")${NC}"
        docker-compose --version
    else
        echo -e "${RED}$(t "[错误] 安装验证失败" "[Error] Installation verification failed")${NC}"
        exit 1
    fi
}

# 主流程
main() {
    echo "=========================================="
    echo "       $(t "Docker-Compose 安装脚本" "Docker-Compose Install Script")"
    echo "=========================================="
    echo ""

    check_root
    check_docker
    check_docker_compose
    install_docker_compose
    verify_install

    echo ""
    echo -e "${GREEN}=========================================="
    echo "       $(t "安装完成!" "Installation Complete!")"
    echo "=========================================="
}

main "$@"
