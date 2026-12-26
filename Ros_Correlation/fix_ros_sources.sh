#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-25 15:18:17
# @version     : bash
# @Update time :
# @Description : 修复 ROS apt 更新源


GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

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

info()    { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# ============================================================
#  可配置变量（如需更换镜像站，只需修改此处）
# ============================================================
ROS_MIRROR="https://mirror.nju.edu.cn/ros/ubuntu"
# 其他可选镜像：
#   https://mirrors.tuna.tsinghua.edu.cn/ros/ubuntu   # 清华
#   https://mirrors.ustc.edu.cn/ros/ubuntu            # 中科大
#   http://packages.ros.org/ros/ubuntu                # 官方源

# ── 权限检查 ────────────────────────────────────────────────
if [[ $EUID -ne 0 ]]; then
    error "$(t "请使用 sudo 或以 root 身份运行此脚本：sudo bash $0" "Please run this script with sudo or as root: sudo bash $0")"
fi

# ── 1. 删除旧的 ROS sources.list 文件 ───────────────────────
info "$(t "检查 /etc/apt/sources.list.d/ 下的 ROS 源文件..." "Checking ROS source files under /etc/apt/sources.list.d/...")"

shopt -s nullglob
ros_files=(/etc/apt/sources.list.d/ros*.list)
shopt -u nullglob

if [[ ${#ros_files[@]} -eq 0 ]]; then
    info "$(t "未发现旧的 ROS 源文件，跳过删除步骤。" "No old ROS source files found; skipping removal.")"
else
    for f in "${ros_files[@]}"; do
        warn "$(t "删除旧源文件：$f" "Removing old source file: $f")"
        rm -f "$f"
    done
    info "$(t "旧源文件已全部删除。" "All old source files removed.")"
fi

# ── 2. 导入 GPG 密钥 ─────────────────────────────────────────
KEY_ID="C1CF6E31E6BADE8868B172B4F42ED6FBAB17C654"
KEYRING="/usr/share/keyrings/ros.gpg"

info "$(t "正在从 keyserver.ubuntu.com 获取 GPG 密钥（$KEY_ID）..." "Fetching GPG key from keyserver.ubuntu.com ($KEY_ID)...")"
gpg --keyserver 'hkp://keyserver.ubuntu.com:80' \
    --recv-key "$KEY_ID" \
    || error "$(t "GPG 密钥获取失败，请检查网络连接后重试。" "Failed to fetch GPG key. Please check your network connection and try again.")"

info "$(t "导出密钥到 $KEYRING ..." "Exporting key to $KEYRING ...")"
gpg --export "$KEY_ID" | tee "$KEYRING" > /dev/null
info "$(t "GPG 密钥已保存至 $KEYRING" "GPG key saved to $KEYRING")"

# ── 3. 写入新的 ROS 镜像源（南京大学镜像站）────────────────
CODENAME=$(lsb_release -sc)
SOURCE_FILE="/etc/apt/sources.list.d/ros-latest.list"
SOURCE_LINE="deb [signed-by=${KEYRING}] ${ROS_MIRROR} ${CODENAME} main"

info "$(t "写入新源文件：$SOURCE_FILE" "Writing new source file: $SOURCE_FILE")"
info "$(t "源地址：$SOURCE_LINE" "Source entry: $SOURCE_LINE")"
echo "$SOURCE_LINE" > "$SOURCE_FILE"

# ── 4. 更新 apt 索引 ─────────────────────────────────────────
info "$(t "执行 apt-get update ..." "Running apt-get update ...")"
apt-get update

echo ""
echo -e "${GREEN}============================================================${NC}"
echo -e "${GREEN}$(t "  ROS1 更新源修复完成！Ubuntu 代号：${CODENAME}" "  ROS1 apt sources fixed! Ubuntu codename: ${CODENAME}")${NC}"
echo -e "${GREEN}$(t "  镜像站：${ROS_MIRROR}" "  Mirror: ${ROS_MIRROR}")${NC}"
echo -e "${GREEN}============================================================${NC}"