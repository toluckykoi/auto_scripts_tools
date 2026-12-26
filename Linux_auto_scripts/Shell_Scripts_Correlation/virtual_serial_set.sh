#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-12-06 18:50:00
# @version     : bash
# @Update time :
# @Description : Linux 配置虚拟串口

# 加载公共多语言支持库 Common_Lib/i18n.sh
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



if [ "$(id -u)" -eq 0 ]; then
    echo "$(t "错误：该脚本禁止使用 sudo/root 权限运行！" "Error: this script must not be run with sudo/root privileges!")" >&2
    exit 1
fi

echo "$(t "=== 创建虚拟串口(使用 /dev/ttyCOM0 - /dev/ttyCOM1) ===" "=== Creating virtual serial ports (/dev/ttyCOM0 - /dev/ttyCOM1) ===")"

if ! command -v socat &> /dev/null; then
    echo "$(t "socat 未安装，尝试安装..." "socat is not installed, attempting to install...")"
    
    # 检测包管理器并安装
    if command -v apt &> /dev/null; then
        echo "$(t "检测到 apt 包管理器" "Detected apt package manager")"
        sudo apt update
        if sudo apt install -y socat; then
            echo "$(t "✓ socat 安装成功" "✓ socat installed successfully")"
        else
            echo "$(t "✗ socat 安装失败" "✗ Failed to install socat")"
            exit 1
        fi
    elif command -v yum &> /dev/null; then
        echo "$(t "检测到 yum 包管理器" "Detected yum package manager")"
        if sudo yum install -y socat; then
            echo "$(t "✓ socat 安装成功" "✓ socat installed successfully")"
        else
            echo "$(t "✗ socat 安装失败" "✗ Failed to install socat")"
            exit 1
        fi
    elif command -v dnf &> /dev/null; then
        echo "$(t "检测到 dnf 包管理器" "Detected dnf package manager")"
        if sudo dnf install -y socat; then
            echo "$(t "✓ socat 安装成功" "✓ socat installed successfully")"
        else
            echo "$(t "✗ socat 安装失败" "✗ Failed to install socat")"
            exit 1
        fi
    elif command -v pacman &> /dev/null; then
        echo "$(t "检测到 pacman 包管理器" "Detected pacman package manager")"
        if sudo pacman -Sy --noconfirm socat; then
            echo "$(t "✓ socat 安装成功" "✓ socat installed successfully")"
        else
            echo "$(t "✗ socat 安装失败" "✗ Failed to install socat")"
            exit 1
        fi
    elif command -v zypper &> /dev/null; then
        echo "$(t "检测到 zypper 包管理器" "Detected zypper package manager")"
        if sudo zypper install -y socat; then
            echo "$(t "✓ socat 安装成功" "✓ socat installed successfully")"
        else
            echo "$(t "✗ socat 安装失败" "✗ Failed to install socat")"
            exit 1
        fi
    else
        echo "$(t "无法识别的包管理器，请手动安装 socat：" "Unrecognized package manager, please install socat manually:")"
        echo "Ubuntu/Debian: sudo apt install socat"
        echo "$(t "RHEL/CentOS/Fedora: sudo yum install socat 或 sudo dnf install socat" "RHEL/CentOS/Fedora: sudo yum install socat or sudo dnf install socat")"
        echo "Arch Linux: sudo pacman -S socat"
        echo "openSUSE: sudo zypper install socat"
        exit 1
    fi
fi

# 1. 检查用户是否在dialout组
if ! groups "$USER" | grep -q dialout; then
    echo "$(t "将用户添加到dialout组..." "Adding user to the dialout group...")"
    sudo usermod -a -G dialout "$USER"
    echo "$(t "请重新登录使更改生效，或使用以下命令：" "Please log in again for the change to take effect, or run:")"
    echo "  newgrp dialout"
    read -p "$(t "是否继续？(y/n): " "Continue? (y/n): ")" -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# 2. 清理旧的虚拟串口（覆盖 /dev/ttyCOM0 到 /dev/ttyCOM100）
echo "$(t "清理旧的虚拟串口（/dev/ttyCOM*）..." "Cleaning up old virtual serial ports (/dev/ttyCOM*)...")"
sudo pkill -f "socat.*ttyCOM"
for i in {0..100}; do
    sudo rm -f "/dev/ttyCOM$i"
done

# 3. 创建虚拟串口对：COM0 ↔ COM1
echo "$(t "创建虚拟串口 /dev/ttyCOM0 和 /dev/ttyCOM1 ..." "Creating virtual serial ports /dev/ttyCOM0 and /dev/ttyCOM1 ...")"
sudo socat -d -d pty,raw,echo=0,link=/dev/ttyCOM0,perm=666 pty,raw,echo=0,link=/dev/ttyCOM1,perm=666 > /tmp/socat.log 2>&1 &
SOCAT_PID=$!

sleep 2

# 5. 设置正确权限（即使link已设perm=666，仍显式设置更可靠）
echo "$(t "设置设备权限..." "Setting device permissions...")"
sudo chmod 666 /dev/ttyCOM0 /dev/ttyCOM1
sudo chown root:dialout /dev/ttyCOM0 /dev/ttyCOM1

# 4. 验证设备创建
echo "$(t "验证设备创建..." "Verifying device creation...")"
if [ -e /dev/ttyCOM0 ] && [ -e /dev/ttyCOM1 ]; then
    echo "$(t "✓ 虚拟串口创建成功：" "✓ Virtual serial ports created successfully:")"
    echo "  /dev/ttyCOM0 -> $(readlink -f /dev/ttyCOM0)"
    echo "  /dev/ttyCOM1 -> $(readlink -f /dev/ttyCOM1)"
else
    echo "$(t "✗ 设备创建失败，检查日志：" "✗ Failed to create devices, check the log:")"
    cat /tmp/socat.log
    exit 1
fi

# 6. 测试通信
echo -e "\n$(t "=== 测试虚拟串口通信 ===" "=== Testing virtual serial port communication ===")"
echo "$(t "在另一个终端执行以下命令进行测试：" "Run the following commands in another terminal to test:")"
echo "$(t "1. 监听端口： cat /dev/ttyCOM1" "1. Listen on a port: cat /dev/ttyCOM1")"
echo "$(t "2. 发送数据： echo 'Hello World' > /dev/ttyCOM0" "2. Send data: echo 'Hello World' > /dev/ttyCOM0")"
echo "$(t "3. 查看监听终端响应" "3. Check the response in the listening terminal")"

# 7. 保持后台运行
echo -e "\n$(t "虚拟串口正在后台运行, PID: $SOCAT_PID" "Virtual serial ports are running in the background, PID: $SOCAT_PID")"
echo "$(t "要停止虚拟串口，执行： sudo kill $SOCAT_PID" "To stop the virtual serial ports, run: sudo kill $SOCAT_PID")"
echo "$(t "日志文件： /tmp/socat.log" "Log file: /tmp/socat.log")"

# 8. 创建停止脚本
sudo rm -f /tmp/stop_virtual_serial.sh
cat > /tmp/stop_virtual_serial.sh << 'EOF'
#!/bin/bash
_stop_t() {
    if [ "$_STOP_LANG" = "en" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi
}
_STOP_LANG="zh"
case "${AST_LANG:-}" in
    en*|EN*) _STOP_LANG="en" ;;
    zh*|ZH*) _STOP_LANG="zh" ;;
    *)
        case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
            *zh_CN*|*zh_TW*|*zh_SG*) _STOP_LANG="zh" ;;
            *) _STOP_LANG="en" ;;
        esac
        ;;
esac
echo "$(_stop_t "停止虚拟串口（/dev/ttyCOM*）..." "Stopping virtual serial ports (/dev/ttyCOM*)...")"

# 终止当前用户的 socat 进程（匹配 ttyCOM）
sudo pkill -f "socat.*link=/dev/ttyCOM"

# 清理设备节点（普通用户可删自己创建的符号链接）
for i in {0..100}; do
    if [ -L "/dev/ttyCOM$i" ] || [ -e "/dev/ttyCOM$i" ]; then
        sudo rm -f "/dev/ttyCOM$i"
    fi
done

echo "$(_stop_t "已停止虚拟串口。" "Virtual serial ports stopped.")"
EOF

chmod +x /tmp/stop_virtual_serial.sh
echo "$(t "停止脚本： /tmp/stop_virtual_serial.sh" "Stop script: /tmp/stop_virtual_serial.sh")"
