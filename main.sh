#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-07-26 17:33:33
# @version     : bash
# @Update time : 2026-12-26
# @Description : Auto Scripts Tools 一键脚本主程序 (默认中文，系统不支持中文时自动显示英文)


# ═══════════════════════════════════════════════════════════════
#  全局配置区
# ═══════════════════════════════════════════════════════════════

ROOT_PPATH=$(cd "$(dirname "$0")" && pwd)
VERSION="v2.0.0"

# ---- 颜色定义 ----
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
BLUE=$'\033[0;34m'
PURPLE=$'\033[0;35m'
CYAN=$'\033[0;36m'
WHITE=$'\033[1;37m'
BOLD=$'\033[1m'
NC=$'\033[0m'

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

# ---- 环境检测 ----
if [ -n "$DISPLAY" ] && xset q &>/dev/null 2>&1; then
    ENV_TYPE="${GREEN}[Desktop]${NC}"
    ENV_WARN="${YELLOW}$(t "[!] 桌面环境，请谨慎使用一键脚本！" "[!] Desktop environment detected, use scripts with caution!")${NC}"
else
    ENV_TYPE="${CYAN}[Server]${NC}"
    ENV_WARN=""
fi

# ═══════════════════════════════════════════════════════════════
#  框绘制函数
#  右侧 ║ 用 ANSI 光标定位 (\033[75G)，让终端自己算列宽
#  不依赖 wc / tput / Python，所有终端 CJK 宽度都正确
# ═══════════════════════════════════════════════════════════════

# 非 UTF-8 终端下使用 ASCII 边框，避免制表符乱码
if is_utf8_locale; then
    readonly BOX_H="═"
    readonly BOX_V="║"
    readonly BOX_TL="╔"
    readonly BOX_TR="╗"
    readonly BOX_BL="╚"
    readonly BOX_BR="╝"
    readonly BOX_TE="╠"
    readonly BOX_BE="╣"
    readonly TREE_MARK="└──"
else
    readonly BOX_H="-"
    readonly BOX_V="|"
    readonly BOX_TL="+"
    readonly BOX_TR="+"
    readonly BOX_BL="+"
    readonly BOX_BR="+"
    readonly BOX_TE="+"
    readonly BOX_BE="+"
    readonly TREE_MARK="\\--"
fi

# 跳转到第 64 列的 ANSI 序列 (CHA: Cursor Horizontal Absolute)
readonly GOTO_75=$'\033[75G'

# 硬编码边框 (横线 73 列，加角符总宽 75)
BOX_HLINE=""
for ((_i = 0; _i < 73; _i++)); do
    BOX_HLINE+="$BOX_H"
done
readonly BOX_HLINE
readonly BORDER_TOP="${CYAN}${BOX_TL}${BOX_HLINE}${BOX_TR}${NC}"
readonly BORDER_SEP="${CYAN}${BOX_TE}${BOX_HLINE}${BOX_BE}${NC}"
readonly BORDER_BOT="${CYAN}${BOX_BL}${BOX_HLINE}${BOX_BR}${NC}"
unset _i

box_top()    { echo -e "$BORDER_TOP"; }
box_bottom() { echo -e "$BORDER_BOT"; }
box_sep()    { echo -e "$BORDER_SEP"; }

box_empty() {
    printf "${CYAN}${BOX_V}${NC}${GOTO_75}${CYAN}${BOX_V}${NC}\n"
}

box_line() {
    local content="$1"
    local border_color="${2:-${CYAN}}"
    printf "${border_color}${BOX_V}${NC} %s${GOTO_75}${border_color}${BOX_V}${NC}\n" "$content"
}

# 纯 bash 计算字符串终端显示宽度 (ASCII=1, CJK/全角=2)
# 只依赖 bash 内置，不调用 wc / tput 等外部命令
_str_width() {
    local str="$1" width=0 i len first_byte
    len=${#str}  # bash 按字符数 (非字节)
    for ((i = 0; i < len; i++)); do
        first_byte=$(LC_ALL=C printf '%d' "'${str:$i:1}")
        if [ "$first_byte" -lt 128 ]; then
            width=$((width + 1))       # ASCII
        elif [ "$first_byte" -lt 224 ]; then
            width=$((width + 1))       # 2-byte UTF-8 (Latin ext)
        elif [ "$first_byte" -lt 240 ]; then
            width=$((width + 2))       # 3-byte UTF-8 (CJK)
        else
            width=$((width + 2))       # 4-byte UTF-8 (emoji)
        fi
    done
    echo "$width"
}

# 居中内容行
# 纯 bash 算文字宽 + ANSI 绝对列定位起笔
# 公式: 起笔列 = 左边距 3 + (可用宽 72 - 文字宽) / 2
box_center() {
    local content="$1"
    local border_color="${2:-${CYAN}}"
    local esc cleaned text_width
    esc=$(printf '\033')
    cleaned=$(printf '%s' "$content" | sed "s/${esc}\[[0-9;]*m//g")
    text_width=$(_str_width "$cleaned")
    local start_col=$(( 3 + (72 - text_width) / 2 ))
    [ $start_col -lt 3 ] && start_col=3
    printf "${border_color}${BOX_V}${NC}\033[${start_col}G%s${GOTO_75}${border_color}${BOX_V}${NC}\n" "$content"
}

# ═══════════════════════════════════════════════════════════════
#  信号处理
# ═══════════════════════════════════════════════════════════════

on_sigint() {
    echo -e "\n${YELLOW}$(t "[!] 使用 q 键退出，不要用 Ctrl+C 哦~" "[!] Use q to quit instead of Ctrl+C")${NC}"
}
trap 'on_sigint' SIGINT SIGTERM

# ═══════════════════════════════════════════════════════════════
#  菜单公共渲染函数
# ═══════════════════════════════════════════════════════════════

print_menu_item() {
    local num="$1"
    local name="$2"
    local desc="$3"
    box_line "  ${GREEN}${num}${NC}   | ${WHITE}${name}${NC}"
    if [ -n "$desc" ]; then
        box_line "        ${TREE_MARK} ${CYAN}${desc}${NC}"
    fi
}

print_sub_menu_item() {
    local num="$1"
    local name="$2"
    box_line "  ${GREEN}${num}${NC}  | ${WHITE}${name}${NC}"
}

draw_footer() {
    box_sep
    box_line "${YELLOW}0${NC} / ${YELLOW}b${NC} = $(t "返回上级" "Back")    ${YELLOW}q${NC} = $(t "退出程序" "Quit")"
    box_bottom
}

draw_main_header() {
    clear
    box_top
    box_empty
    box_center "${BOLD}${GREEN}$(t "Auto Scripts Tools 一键脚本主界面" "Auto Scripts Tools Main Menu") ${WHITE}${VERSION}${NC}"
    box_empty
    box_sep
    box_line "$(t "检测到当前环境：" "Detected environment: ")${ENV_TYPE}"
    if [ -n "$ENV_WARN" ]; then
        box_line "${ENV_WARN}"
    fi
    box_sep
    box_line "${WHITE}$(t "编号 | 功能分类" "No. | Category")${NC}"
    box_sep
}

draw_section_header() {
    local title="$1"
    clear
    box_top
    box_center "${BOLD}${GREEN}Auto Scripts Tools${NC}"
    box_line "${WHITE}${title}${NC}"
    box_sep
    box_line "${WHITE}$(t "编号 | 功能说明" "No. | Description")${NC}"
    box_sep
}

# ═══════════════════════════════════════════════════════════════
#  脚本执行工具
# ═══════════════════════════════════════════════════════════════

press_any_key() {
    echo ""
    echo -ne "${YELLOW}>>> $(t "按任意键返回菜单..." "Press any key to return to menu...")${NC}"
    read -n 1 -s -r
    echo ""
}

run_script() {
    local dir="$1"
    local script="$2"
    local type="${3:-sh}"
    # 其余参数原样透传给目标脚本
    shift $(( $# < 3 ? $# : 3 ))

    clear
    box_top
    box_line "${BOLD}${PURPLE}=> $(t "正在启动: " "Running: ")${script}${NC}"
    box_bottom
    echo ""

    local script_path="$ROOT_PPATH/$dir/$script"

    if [ ! -f "$script_path" ]; then
        echo -e "${RED}[X] $(t "错误: 脚本不存在 -- " "Error: script not found -- ")${script_path}${NC}"
        echo ""
        echo -e "${YELLOW}$(t "请检查仓库文件是否完整。" "Please check that the repository files are complete.")${NC}"
        press_any_key
        return 1
    fi

    trap - SIGINT SIGTERM
    cd "$ROOT_PPATH/$dir"

    case "$type" in
        sudo) sudo bash "$script" "$@" ;;
        py)   python3 "$script" "$@" ;;
        *)    bash "$script" "$@" ;;
    esac

    local exit_code=$?
    cd "$ROOT_PPATH"
    trap 'on_sigint' SIGINT SIGTERM

    echo ""
    if [ $exit_code -eq 0 ] || [ $exit_code -eq 130 ]; then
        echo -e "${GREEN}[OK] $(t "脚本执行结束 (退出码: " "Script finished (exit code: ")${exit_code})${NC}"
    else
        echo -e "${RED}[X] $(t "脚本执行异常 (退出码: " "Script failed (exit code: ")${exit_code})${NC}"
    fi
    press_any_key
    return 0
}

# 启动系统初始化脚本(可选择是否自定义用户名/密码,不自定义则使用脚本内置默认值)
run_linux_init_script() {
    clear
    box_top
    box_line "${BOLD}${PURPLE}=> $(t "系统初始化参数设置" "System Init Parameters")${NC}"
    box_bottom
    echo ""
    echo -e "$(t "默认用户名: " "Default username: ")${GREEN}toluckykoi${NC} $(t "(默认密码为脚本内置密码)" "(default password is built into the script)")"
    read -ep "$(t "是否自定义初始化用户名/密码? [y/N]: " "Customize init username/password? [y/N]: ")" custom_choice
    case "$custom_choice" in
        [yY]|[yY][eE][sS])
            local init_user="" init_pass=""
            while [ -z "$init_user" ]; do
                read -ep "$(t "请输入初始化用户名: " "Enter init username: ")" init_user
                [ -z "$init_user" ] && echo -e "${YELLOW}$(t "用户名不能为空，请重新输入。" "Username cannot be empty, please try again.")${NC}"
            done
            read -rsp "$(t "请输入初始化密码 (直接回车使用默认密码): " "Enter init password (Enter to use default): ")" init_pass
            echo ""
            if [ -n "$init_pass" ]; then
                run_script "Linux_auto_scripts/System_Init_Scripts" "linux_init_script.sh" "sudo" "$init_user" "$init_pass"
            else
                run_script "Linux_auto_scripts/System_Init_Scripts" "linux_init_script.sh" "sudo" "$init_user"
            fi
            ;;
        *)
            run_script "Linux_auto_scripts/System_Init_Scripts" "linux_init_script.sh" "sudo"
            ;;
    esac
}

# ═══════════════════════════════════════════════════════════════
#  子菜单函数区 (大分类的子菜单)
# ═══════════════════════════════════════════════════════════════

# ---- 1. 系统信息查询 ----
menu_sys_info() {
    while true; do
        draw_section_header "$(t "[1] 系统信息查询" "[1] System Info")"
        print_sub_menu_item "1" "$(t "查看系统综合信息 (system_info)" "View full system info (system_info)")"
        print_sub_menu_item "2" "$(t "快速获取系统基本信息 (common_info)" "Quick system basic info (common_info)")"
        print_sub_menu_item "3" "$(t "实时性能监控 (performance_monitor)" "Live performance monitor (performance_monitor)")"
        box_sep
        print_sub_menu_item "s" "$(t "快速显示 neofetch 系统信息" "Quick neofetch system info")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "system_info.sh" "sh" ;;
            2) run_script "Linux_auto_scripts" "common_info_acquisition.sh" "sh" ;;
            3) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "performance_monitor.sh" "sh" ;;
            [sS]) clear; neofetch 2>/dev/null || echo -e "${YELLOW}$(t "neofetch 未安装，请先安装 neofetch" "neofetch is not installed, please install neofetch first")${NC}"; press_any_key ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 2. 系统管理工具 ----
menu_sys_mgmt() {
    while true; do
        draw_section_header "$(t "[2] 系统管理工具" "[2] System Management")"
        print_sub_menu_item "1"  "$(t "一键系统初始化 (完整配置新系统)" "One-click system init (full setup)")"
        print_sub_menu_item "2"  "$(t "虚拟内存 / swap 管理" "Swap / virtual memory management")"
        print_sub_menu_item "3"  "$(t "自动挂载未分区磁盘" "Auto-mount unpartitioned disks")"
        print_sub_menu_item "4"  "$(t "修改主机名" "Change hostname")"
        print_sub_menu_item "5"  "$(t "更换系统软件源镜像 (USTC/Tsinghua)" "Change apt mirror (USTC/Tsinghua)")"
        print_sub_menu_item "6"  "$(t "iptables 防火墙管理" "iptables firewall management")"
        print_sub_menu_item "7"  "$(t "Crontab 定时任务管理" "Crontab job management")"
        print_sub_menu_item "8"  "$(t "网络优先级设置 (多网卡路由)" "Network priority (multi-NIC routing)")"
        print_sub_menu_item "9"  "$(t "路由器连通性监控 (ping 日志)" "Router connectivity monitor (ping log)")"
        print_sub_menu_item "10" "$(t "SSH 登录监控 & 防暴力破解" "SSH login monitor & anti-brute-force")"
        print_sub_menu_item "11" "$(t "Debian 最小化安装 sudo 初始化" "Debian minimal install sudo init")"
        print_sub_menu_item "12" "$(t "中文目录名 -> 英文目录名" "Chinese dir names -> English dir names")"
        print_sub_menu_item "13" "$(t "修复 CH340/CH341 USB 串口驱动冲突" "Fix CH340/CH341 USB serial conflict")"
        print_sub_menu_item "14" "$(t "创建虚拟串口对 (socat)" "Create virtual serial pair (socat)")"
        print_sub_menu_item "15" "$(t "VMware 共享文件夹挂载" "Mount VMware shared folder")"
        print_sub_menu_item "16" "$(t "Conda 初始化 & 镜像配置" "Conda init & mirror config")"
        print_sub_menu_item "17" "$(t "GNOME 桌面壁纸自动切换" "GNOME wallpaper auto-switcher")"
        print_sub_menu_item "18" "$(t "Python 虚拟环境部署" "Python virtualenv deployment")"
        print_sub_menu_item "19" "$(t "更换系统软件源镜像 (root 直装版)" "Change apt mirror (root direct install)")"
        print_sub_menu_item "20" "$(t "禁用 nouveau & 安装编译依赖 (NVIDIA 前置)" "Disable nouveau & build deps (NVIDIA prep)")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1)  run_linux_init_script ;;
            2)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "swap_set.sh" "sudo" ;;
            3)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "auto_mount_disk.sh" "sudo" ;;
            4)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "change_hostname.sh" "sudo" ;;
            5)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "change_source_mirror.sh" "sudo" ;;
            6)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "iptables_manage.sh" "sudo" ;;
            7)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "crontab_helper.sh" "sh" ;;
            8)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "network_priority_set.sh" "sudo" ;;
            9)  run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "check_router.sh" "sh" ;;
            10) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "monitoring_ssh_login.sh" "sudo" ;;
            11) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "debian_mini_system_init.sh" "sudo" ;;
            12) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "change_home_dir_name.sh" "sh" ;;
            13) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "fix_ch34x_brltty.sh" "sudo" ;;
            14) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "virtual_serial_set.sh" "sh" ;;
            15) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "vm_mount_share_folder.sh" "sh" ;;
            16) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "conda_init.sh" "sh" ;;
            17) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "gnome_change_wallpaper.sh" "sh" ;;
            18) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "py_virtual_env_dep.sh" "sh" ;;
            19) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "root_change_source_mirror.sh" "sudo" ;;
            20) run_script "Linux_auto_scripts/Shell_Scripts_Correlation" "disable_nouveau.sh" "sudo" ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 3. 基础工具管理 ----
menu_basic_tools() {
    while true; do
        draw_section_header "$(t "[3] 基础工具管理 (apt / 源码编译安装)" "[3] Basic Tools (apt / source build)")"
        print_sub_menu_item "1"  "$(t "Node.js (NVM) 安装 & 镜像加速" "Node.js (NVM) install & mirror")"
        print_sub_menu_item "2"  "$(t "PM2 进程管理器安装" "PM2 process manager install")"
        print_sub_menu_item "3"  "$(t "Python 源码编译安装 (2.7 / 3.8)" "Python build from source (2.7 / 3.8)")"
        print_sub_menu_item "4"  "$(t "Python virtualenvwrapper 安装配置" "Python virtualenvwrapper setup")"
        print_sub_menu_item "5"  "$(t "Python pip 镜像源初始化" "Python pip mirror init")"
        print_sub_menu_item "6"  "$(t "Jupyter 安装 / 卸载 (虚拟环境)" "Jupyter install / uninstall (venv)")"
        print_sub_menu_item "7"  "$(t "Protobuf 源码编译安装" "Protobuf build from source")"
        print_sub_menu_item "8"  "$(t "Nginx + Nginx UI 面板安装" "Nginx + Nginx UI panel install")"
        print_sub_menu_item "9"  "$(t "Boot-Repair 启动修复工具" "Boot-Repair boot fix tool")"
        print_sub_menu_item "10" "$(t "内网穿透工具部署 (ZeroTier / Tailscale / Frp)" "NAT traversal deploy (ZeroTier/Tailscale/Frp)")"
        print_sub_menu_item "11" "$(t "NPS 内网穿透服务端安装" "NPS NAT server install")"
        print_sub_menu_item "12" "$(t "编程字体安装 (CascadiaCode / JetBrainsMono)" "Coding fonts (CascadiaCode / JetBrainsMono)")"
        print_sub_menu_item "13" "$(t "Windows 兼容字体安装" "Windows compatible fonts install")"
        print_sub_menu_item "14" "$(t "WPS Office 符号字体修复" "WPS Office symbol fonts repair")"
        print_sub_menu_item "15" "$(t "Go 语言安装 (官方二进制包)" "Go install (official binary)")"
        print_sub_menu_item "16" "$(t "Flutter SDK 安装 (官方二进制包)" "Flutter SDK install (official binary)")"
        print_sub_menu_item "17" "$(t "Rust 安装 (rustup 官方工具链)" "Rust install (rustup toolchain)")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1)  run_script "Linux_auto_scripts/Linux_software_install" "nvm_nodejs_install.sh" "sh" ;;
            2)  run_script "Linux_auto_scripts/Linux_software_install" "install_pm2.sh" "sh" ;;
            3)  run_script "Linux_auto_scripts/Linux_software_install" "python_install.sh" "sh" ;;
            4)  run_script "Linux_auto_scripts/Linux_software_install" "py_virtualenv_install.sh" "sh" ;;
            5)  run_script "Python_Correlation" "pip_initialize.sh" "sh" ;;
            6)  run_script "Linux_auto_scripts/Linux_software_install" "jupyter_install.sh" "sh" ;;
            7)  run_script "Linux_auto_scripts/Linux_software_install" "protobuf_build_install.sh" "sh" ;;
            8)  run_script "Linux_auto_scripts/Linux_software_install" "nginx_ui_install.sh" "sh" ;;
            9)  run_script "Linux_auto_scripts/Linux_software_install" "boot-repair_install.sh" "sh" ;;
            10) run_script "Linux_auto_scripts/Linux_software_install" "int_penetration_deploy.sh" "sh" ;;
            11) run_script "Linux_auto_scripts/Linux_software_install" "nps_install.sh" "sh" ;;
            12) run_script "Linux_auto_scripts/Shell_Scripts_Correlation/linux_fonts" "linux_fonts_install.sh" "sh" ;;
            13) run_script "Linux_auto_scripts/Shell_Scripts_Correlation/linux_fonts" "windows_fonts_install.sh" "sh" ;;
            14) run_script "Linux_auto_scripts/Shell_Scripts_Correlation/linux_fonts" "wps_fonts_repair.sh" "sh" ;;
            15) run_script "Linux_auto_scripts/Linux_software_install" "go_install.sh" "sh" ;;
            16) run_script "Linux_auto_scripts/Linux_software_install" "flutter_install.sh" "sh" ;;
            17) run_script "Linux_auto_scripts/Linux_software_install" "rust_install.sh" "sh" ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 4. Docker 管理专栏 ----
menu_docker() {
    while true; do
        draw_section_header "$(t "[4] Docker 管理专栏" "[4] Docker Management")"
        print_sub_menu_item "1" "$(t "一键安装 Docker + Docker Compose" "One-click Docker + Docker Compose")"
        print_sub_menu_item "2" "$(t "单独安装 Docker Compose" "Install Docker Compose only")"
        print_sub_menu_item "3" "$(t "交互式 Dockerfile 生成器" "Interactive Dockerfile generator")"
        print_sub_menu_item "4" "$(t "NVIDIA Container Toolkit 安装" "NVIDIA Container Toolkit install")"
        print_sub_menu_item "5" "$(t "Docker ROS Melodic 容器初始化" "Docker ROS Melodic container init")"
        print_sub_menu_item "6" "$(t "Docker ROS Noetic 容器初始化" "Docker ROS Noetic container init")"
        print_sub_menu_item "7" "$(t "Docker ROS 安装 (Python 脚本)" "Docker ROS install (Python script)")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1) run_script "Docker_Correlation" "docker_install.sh" "sudo" ;;
            2) run_script "Docker_Correlation" "docker_compose_install.sh" "sudo" ;;
            3) run_script "Docker_Correlation" "create_dockerfile.sh" "sh" ;;
            4) run_script "Linux_auto_scripts/nvidia-container-toolkit-install" "nvidia-container-toolkit-script.sh" "sudo" ;;
            5) run_script "Ros_Correlation" "docker_melodic_init.sh" "sh" ;;
            6) run_script "Ros_Correlation" "docker_noetic_init.sh" "sh" ;;
            7) run_script "Ros_Correlation/fishros_mod" "install_ros_with_docker.py" "py" ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 5. ROS 管理专栏 ----
menu_ros() {
    while true; do
        draw_section_header "$(t "[5] ROS 管理专栏" "[5] ROS Management")"
        print_sub_menu_item "1"  "$(t "一键安装 ROS (Kinetic/Melodic/Noetic/Foxy/Galactic/Humble/Jazzy)" "ROS install (Kinetic/Melodic/Noetic/Foxy/Galactic/Humble/Jazzy)")"
        print_sub_menu_item "2"  "$(t "rosdep 初始化 (USTC 镜像加速)" "rosdep init (USTC mirror)")"
        print_sub_menu_item "3"  "$(t "修复 ROS APT 源 (NJU/Tsinghua/USTC)" "Fix ROS APT sources (NJU/Tsinghua/USTC)")"
        print_sub_menu_item "4"  "$(t "安装 ROS 常用依赖包" "Install common ROS dependency packages")"
        print_sub_menu_item "5"  "$(t "编译安装 cJSON (C JSON 库)" "Build cJSON (C JSON library)")"
        print_sub_menu_item "6"  "$(t "编译安装 OpenCV (可自定义版本)" "Build OpenCV (custom version)")"
        print_sub_menu_item "7"  "$(t "安装 Mapviz 依赖" "Install Mapviz dependencies")"
        print_sub_menu_item "8"  "$(t "ROS1 Melodic 批量依赖安装" "ROS1 Melodic bulk dependency install")"
        print_sub_menu_item "9"  "$(t "ROS1 Noetic 批量依赖安装" "ROS1 Noetic bulk dependency install")"
        print_sub_menu_item "10" "$(t "ROS2 Humble 批量依赖安装" "ROS2 Humble bulk dependency install")"
        print_sub_menu_item "11" "$(t "虚拟 CAN 接口管理 (VCAN)" "Virtual CAN interface management (VCAN)")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1)  run_script "Ros_Correlation" "install_ros.sh" "sudo" ;;
            2)  run_script "Ros_Correlation" "rosdistro_init.sh" "sh" ;;
            3)  run_script "Ros_Correlation" "fix_ros_sources.sh" "sudo" ;;
            4)  run_script "Ros_Correlation" "install_add_pkgs.sh" "sh" ;;
            5)  run_script "Ros_Correlation" "build_cJSON.sh" "sh" ;;
            6)  run_script "Ros_Correlation" "build_opencv_xxx.sh" "sh" ;;
            7)  run_script "Ros_Correlation" "mapviz_depend.sh" "sh" ;;
            8)  run_script "Envs_install/ros_env_install" "ros1_melodic_env.sh" "sh" ;;
            9)  run_script "Envs_install/ros_env_install" "ros1_noetic_env.sh" "sh" ;;
            10) run_script "Envs_install/ros_env_install" "ros2_humble_env.sh" "sh" ;;
            11) run_script "CAN" "vcan_manager.sh" "sh" ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 6. 服务器专栏 ----
menu_server() {
    while true; do
        draw_section_header "$(t "[6] 服务器专栏" "[6] Server Tools")"
        print_sub_menu_item "1" "$(t "服务器巡检 (健康检查报告)" "Server patrol (health check report)")"
        print_sub_menu_item "2" "$(t "MySQL 8.0 安装 (Debian)" "MySQL 8.0 install (Debian)")"
        print_sub_menu_item "3" "$(t "Ubuntu 18.04 常用依赖一键安装" "Ubuntu 18.04 common deps one-click install")"
        print_sub_menu_item "4" "$(t "Hexo 博客环境部署" "Hexo blog environment setup")"
        print_sub_menu_item "5" "$(t "宝塔面板 + Docker 系统初始化" "BT Panel + Docker system init")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1) run_script "Server_Patrol_Script" "server_patrol.sh" "sh" ;;
            2) run_script "Mysql" "mysql8.0_install.sh" "sh" ;;
            3) run_script "Envs_install/system_env_install" "ubuntu18_common.sh" "sh" ;;
            4) run_script "Linux_auto_scripts/System_Init_Scripts" "setup_hexo.sh" "sh" ;;
            5) run_linux_init_script ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 7. 应用市场 ----
menu_app_store() {
    while true; do
        draw_section_header "$(t "[7] 应用市场" "[7] App Store")"
        print_sub_menu_item "1"  "$(t "Claude Code CLI 安装" "Claude Code CLI install")"
        print_sub_menu_item "2"  "$(t "OpenClaw AI 安装" "OpenClaw AI install")"
        print_sub_menu_item "3"  "$(t "CoPAW (阿里龙虾) 安装" "CoPAW install")"
        print_sub_menu_item "4"  "$(t "Google Chrome 浏览器安装" "Google Chrome browser install")"
        print_sub_menu_item "5"  "$(t "Microsoft Edge 浏览器安装" "Microsoft Edge browser install")"
        print_sub_menu_item "6"  "$(t "RustDesk 远程软件安装" "RustDesk remote desktop install")"
        print_sub_menu_item "7"  "$(t "X-UI (Xray 面板) 安装" "X-UI (Xray panel) install")"
        print_sub_menu_item "8"  "$(t "Kangle Web 服务器面板" "Kangle Web server panel")"
        print_sub_menu_item "9"  "$(t "云锁安全 Agent 安装" "Yunsuo security agent install")"
        print_sub_menu_item "10" "$(t "Synology ABB Agent 安装" "Synology ABB Agent install")"
        print_sub_menu_item "11" "$(t "EMQX MQTT Broker 安装 (Debian)" "EMQX MQTT Broker install (Debian)")"
        print_sub_menu_item "12" "$(t "mkfile_manager -- 创建/管理脚本文件模板" "mkfile_manager -- script template manager")"
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1)  run_script "AI_platform" "claude_code_install.sh" "sh" ;;
            2)  run_script "AI_platform" "openclaw_install.sh" "sh" ;;
            3)  run_script "AI_platform" "copaw_install.sh" "sh" ;;
            4)  run_script "Linux_auto_scripts/Linux_software_install" "install-chrome.sh" "sh" ;;
            5)  run_script "Linux_auto_scripts/Linux_software_install" "install-edge.sh" "sh" ;;
            6)  run_script "Linux_auto_scripts/Linux_software_install" "rustdesk_install.sh" "sh" ;;
            7)  run_script "Linux_auto_scripts/Linux_software_install" "x-ui_install.sh" "sh" ;;
            8)  run_script "Linux_auto_scripts/Linux_software_install" "Kangle_install.sh" "sh" ;;
            9)  run_script "Linux_auto_scripts/Linux_software_install" "yunsuo_install.sh" "sh" ;;
            10) run_script "Linux_auto_scripts/Linux_software_install" "synology_abb_install.sh" "sh" ;;
            11) run_script "Linux_auto_scripts/Linux_software_install" "install-emqx-deb.sh" "sh" ;;
            12) run_script "Linux_auto_scripts" "mkfile_manager.sh" "sh" ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ---- 8. SSH 后台工作区 ----
menu_ssh_workspace() {
    while true; do
        local screen_installed=true
        if ! command -v screen &>/dev/null; then
            screen_installed=false
        fi

        draw_section_header "$(t "[8] SSH 后台工作区 (Screen 会话管理)" "[8] SSH Workspace (Screen Session)")"
        box_line "${CYAN}$(t "当前 Screen 会话列表:" "Current Screen sessions:")${NC}"

        if $screen_installed; then
            local sessions
            sessions=$(screen -ls 2>/dev/null | grep -E '^\s+[0-9]+\.' || true)
            if [ -z "$sessions" ]; then
                box_line "  ${YELLOW}$(t "(暂无运行中的会话)" "(No running sessions)")${NC}"
            else
                while IFS= read -r line; do
                    local sess_info
                    sess_info=$(echo "$line" | awk '{print $1, $NF}')
                    box_line "  ${GREEN}- ${sess_info}${NC}"
                done <<< "$sessions"
            fi
        else
            box_line "  ${RED}[X] $(t "screen 未安装" "screen is not installed")${NC}"
        fi

        box_sep
        print_sub_menu_item "1" "$(t "创建新的 Screen 后台会话" "Create new Screen session")"
        print_sub_menu_item "2" "$(t "查看所有 Screen 会话" "List all Screen sessions")"
        print_sub_menu_item "3" "$(t "接入 (Attach) 已有会话" "Attach to existing session")"
        print_sub_menu_item "4" "$(t "删除 (Kill) 指定会话" "Kill a session")"
        if ! $screen_installed; then
            print_sub_menu_item "i" "$(t "安装 screen 工具" "Install screen")"
        fi
        draw_footer

        read -ep "$(t "请输入序号: " "Enter number: ")" choice
        case "$choice" in
            1)
                if ! $screen_installed; then
                    echo -e "${RED}[X] $(t "screen 未安装，请先选择 [i] 安装 screen" "screen is not installed, choose [i] to install it first")${NC}"
                    press_any_key
                    continue
                fi
                echo ""
                echo -ne "${GREEN}$(t "请输入新会话名称: " "Enter new session name: ")${NC}"
                read -r sess_name
                if [ -z "$sess_name" ]; then
                    echo -e "${RED}[X] $(t "会话名称不能为空" "Session name cannot be empty")${NC}"
                    press_any_key
                    continue
                fi
                clear
                echo -e "${GREEN}[OK] $(t "正在创建 Screen 会话: " "Creating Screen session: ")${sess_name}${NC}"
                echo -e "${YELLOW}$(t "提示: 使用 Ctrl+A 再按 D 可分离会话（后台运行）" "Tip: Press Ctrl+A then D to detach (run in background)")${NC}"
                echo ""
                sleep 1
                screen -S "$sess_name"
                ;;
            2)
                if ! $screen_installed; then
                    echo -e "${RED}[X] $(t "screen 未安装，请先选择 [i] 安装 screen" "screen is not installed, choose [i] to install it first")${NC}"
                    press_any_key
                    continue
                fi
                clear
                echo -e "${CYAN}========== $(t "Screen 会话列表" "Screen Sessions") ==========${NC}"
                screen -ls 2>/dev/null || echo -e "${YELLOW}$(t "暂无运行中的 Screen 会话" "No running Screen sessions")${NC}"
                echo ""
                press_any_key
                ;;
            3)
                if ! $screen_installed; then
                    echo -e "${RED}[X] $(t "screen 未安装，请先选择 [i] 安装 screen" "screen is not installed, choose [i] to install it first")${NC}"
                    press_any_key
                    continue
                fi
                echo ""
                local sess_list
                sess_list=$(screen -ls 2>/dev/null | grep -E '^\s+[0-9]+\.' | awk '{print $1}' || true)
                if [ -z "$sess_list" ]; then
                    echo -e "${YELLOW}$(t "暂无运行中的 Screen 会话" "No running Screen sessions")${NC}"
                    press_any_key
                    continue
                fi
                echo -e "${GREEN}$(t "可用的会话:" "Available sessions:")${NC}"
                local i=1
                local sess_array=()
                while IFS= read -r s; do
                    echo -e "  ${GREEN}$i${NC}. $s"
                    sess_array+=("$s")
                    ((i++))
                done <<< "$sess_list"
                echo ""
                echo -ne "${GREEN}$(t "请选择要接入的会话编号 (或直接输入会话ID): " "Select session number to attach (or enter session ID): ")${NC}"
                read -r sess_choice
                local target
                if [[ "$sess_choice" =~ ^[0-9]+$ ]] && [ "$sess_choice" -ge 1 ] 2>/dev/null && [ "$sess_choice" -le "${#sess_array[@]}" ]; then
                    target="${sess_array[$((sess_choice - 1))]}"
                else
                    target="$sess_choice"
                fi
                clear
                echo -e "${GREEN}[OK] $(t "正在接入会话: " "Attaching to session: ")${target}${NC}"
                echo -e "${YELLOW}$(t "提示: 使用 Ctrl+A 再按 D 可分离会话" "Tip: Press Ctrl+A then D to detach")${NC}"
                echo ""
                sleep 0.5
                screen -r "$target" 2>&1 || {
                    echo ""
                    echo -e "${RED}[X] $(t "接入失败，请检查会话ID是否正确" "Attach failed, please check the session ID")${NC}"
                    press_any_key
                }
                ;;
            4)
                if ! $screen_installed; then
                    echo -e "${RED}[X] $(t "screen 未安装，请先选择 [i] 安装 screen" "screen is not installed, choose [i] to install it first")${NC}"
                    press_any_key
                    continue
                fi
                echo ""
                local sess_list
                sess_list=$(screen -ls 2>/dev/null | grep -E '^\s+[0-9]+\.' | awk '{print $1}' || true)
                if [ -z "$sess_list" ]; then
                    echo -e "${YELLOW}$(t "暂无运行中的 Screen 会话" "No running Screen sessions")${NC}"
                    press_any_key
                    continue
                fi
                echo -e "${GREEN}$(t "可用的会话:" "Available sessions:")${NC}"
                local i=1
                local sess_array=()
                while IFS= read -r s; do
                    echo -e "  ${GREEN}$i${NC}. $s"
                    sess_array+=("$s")
                    ((i++))
                done <<< "$sess_list"
                echo ""
                echo -ne "${RED}$(t "请选择要删除的会话编号 (或直接输入会话ID): " "Select session number to kill (or enter session ID): ")${NC}"
                read -r sess_choice
                local target
                if [[ "$sess_choice" =~ ^[0-9]+$ ]] && [ "$sess_choice" -ge 1 ] 2>/dev/null && [ "$sess_choice" -le "${#sess_array[@]}" ]; then
                    target="${sess_array[$((sess_choice - 1))]}"
                else
                    target="$sess_choice"
                fi
                echo -ne "${RED}$(t "确认删除会话 " "Kill session ")${target}? (y/N): ${NC}"
                read -r confirm
                if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
                    screen -S "$target" -X quit 2>/dev/null
                    echo -e "${GREEN}[OK] $(t "会话已删除" "Session removed")${NC}"
                else
                    echo -e "${YELLOW}$(t "已取消删除" "Cancelled")${NC}"
                fi
                press_any_key
                ;;
            [iI])
                echo ""
                echo -e "${GREEN}$(t "正在安装 screen..." "Installing screen...")${NC}"
                sudo apt-get update -qq && sudo apt-get install -y screen
                if command -v screen &>/dev/null; then
                    echo -e "${GREEN}[OK] $(t "screen 安装成功！" "screen installed successfully!")${NC}"
                else
                    echo -e "${RED}[X] $(t "screen 安装失败，请手动安装" "screen installation failed, please install manually")${NC}"
                fi
                press_any_key
                ;;
            [bB]|0) return ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ═══════════════════════════════════════════════════════════════
#  主菜单
# ═══════════════════════════════════════════════════════════════

main_menu() {
    while true; do
        draw_main_header
        print_menu_item "1" "$(t "系统信息查询" "System Info")"       "$(t "系统综合信息、实时性能监控、快速基本信息" "System info, live performance monitor, quick info")"
        print_menu_item "2" "$(t "系统管理工具" "System Management")" "$(t "一键初始化、磁盘挂载、虚拟内存、网络、环境部署等工具" "Init, disk mount, swap, network, env deployment, etc.")"
        print_menu_item "3" "$(t "基础工具管理" "Basic Tools")"       "$(t "Node.js / Python / Jupyter / Nginx / 内网穿透等工具" "Node.js / Python / Jupyter / Nginx / NAT tools")"
        print_menu_item "4" "$(t "Docker 管理专栏" "Docker Management")" "$(t "Docker 安装 / Compose / Dockerfile / GPU Toolkit 等工具" "Docker install / Compose / Dockerfile / GPU Toolkit")"
        print_menu_item "5" "$(t "ROS 管理专栏" "ROS Management")"    "$(t "ROS 安装、依赖、cJSON/OpenCV 编译、VCAN 管理等工具" "ROS install, deps, cJSON/OpenCV build, VCAN, etc.")"
        print_menu_item "6" "$(t "服务器专栏" "Server Tools")"        "$(t "服务器巡检、MySQL、系统初始化、Hexo 部署等工具" "Server patrol, MySQL, system init, Hexo deploy, etc.")"
        print_menu_item "7" "$(t "应用市场" "App Store")"             "$(t "浏览器、远程桌面、AI 工具、服务器面板等应用软件安装" "Browsers, remote desktop, AI tools, server panels, etc.")"
        print_menu_item "8" "$(t "SSH 后台工作区" "SSH Workspace")"   "$(t "Screen 会话管理，后台运行不中断" "Screen session management, run in background")"
        box_sep
        box_line "  ${RED}q${NC}   | ${RED}$(t "退出程序" "Quit")${NC}"
        box_bottom
        echo ""

        read -ep "$(t "请输入序号进入: " "Enter menu number: ")" choice
        case "$choice" in
            1) menu_sys_info ;;
            2) menu_sys_mgmt ;;
            3) menu_basic_tools ;;
            4) menu_docker ;;
            5) menu_ros ;;
            6) menu_server ;;
            7) menu_app_store ;;
            8) menu_ssh_workspace ;;
            [qQ]) safe_exit ;;
            *) ;;
        esac
    done
}

# ═══════════════════════════════════════════════════════════════
#  退出
# ═══════════════════════════════════════════════════════════════

safe_exit() {
    clear
    box_top
    box_empty
    box_center "${BOLD}$(t "感谢使用 Auto Scripts Tools，再见！" "Thank you for using Auto Scripts Tools, goodbye!")${NC}"
    box_empty
    box_bottom
    echo ""
    exit 0
}

main_menu
