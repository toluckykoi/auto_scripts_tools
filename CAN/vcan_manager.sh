#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-02-24 23:57:14
# @version     : bash
# @Update time :
# @Description : 创建、管理和删除虚拟CAN接口，支持高级功能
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



DEFAULT_VCAN_NAME="vcan0"

# 函数: 加载vcan内核模块
load_vcan_module() {
  echo "$(t "加载vcan内核模块..." "Loading vcan kernel module...")"
  sudo modprobe vcan
  if [ $? -eq 0 ]; then
    echo "$(t "vcan内核模块加载成功" "vcan kernel module loaded successfully")"
  else
    echo "$(t "无法加载vcan内核模块" "Failed to load vcan kernel module")"
    exit 1
  fi
}

# 函数: 创建虚拟CAN接口
create_vcan_interface() {
  local interface_name=$1
  local mtu=$2
  echo "$(t "创建虚拟CAN接口: $interface_name" "Creating virtual CAN interface: $interface_name")"
  sudo ip link add dev $interface_name type vcan
  if [ $? -eq 0 ]; then
    echo "$(t "虚拟CAN接口 $interface_name 创建成功" "Virtual CAN interface $interface_name created successfully")"
    if [ -n "$mtu" ]; then
      echo "$(t "设置接口 $interface_name 的MTU为 $mtu" "Setting MTU of interface $interface_name to $mtu")"
      sudo ip link set $interface_name mtu $mtu
    fi
  else
    echo "$(t "无法创建虚拟CAN接口 $interface_name" "Failed to create virtual CAN interface $interface_name")"
    exit 1
  fi
}

# 函数: 启动虚拟CAN接口
bring_up_interface() {
  local interface_name=$1
  echo "$(t "启动虚拟CAN接口: $interface_name" "Bringing up virtual CAN interface: $interface_name")"
  sudo ip link set up $interface_name
  if [ $? -eq 0 ]; then
    echo "$(t "虚拟CAN接口 $interface_name 已启动" "Virtual CAN interface $interface_name is up")"
  else
    echo "$(t "无法启动虚拟CAN接口 $interface_name" "Failed to bring up virtual CAN interface $interface_name")"
    exit 1
  fi
}

# 函数: 检查并安装can-utils工具包
install_can_utils_if_needed() {
  echo "$(t "检查can-utils是否已安装..." "Checking whether can-utils is installed...")"
  if ! command -v candump &> /dev/null; then
    echo "$(t "can-utils未安装，正在安装..." "can-utils is not installed, installing...")"
    sudo apt-get update
    sudo apt-get install -y can-utils
    if [ $? -eq 0 ]; then
      echo "$(t "can-utils工具包安装成功" "can-utils installed successfully")"
    else
      echo "$(t "无法安装can-utils工具包" "Failed to install can-utils")"
      exit 1
    fi
  else
    echo "$(t "can-utils已安装，跳过安装步骤" "can-utils is already installed, skipping installation")"
  fi
}

# 函数: 删除虚拟CAN接口
delete_vcan_interface() {
  local interface_name=$1
  echo "$(t "删除虚拟CAN接口: $interface_name" "Deleting virtual CAN interface: $interface_name")"
  sudo ip link del $interface_name
  if [ $? -eq 0 ]; then
    echo "$(t "虚拟CAN接口 $interface_name 已删除" "Virtual CAN interface $interface_name deleted")"
  else
    echo "$(t "无法删除虚拟CAN接口 $interface_name" "Failed to delete virtual CAN interface $interface_name")"
    exit 1
  fi
}

# 函数: 检查虚拟CAN接口状态
check_interface_status() {
  local interface_name=$1
  echo "$(t "检查虚拟CAN接口 $interface_name 的状态..." "Checking status of virtual CAN interface $interface_name...")"
  sudo ip -s link show $interface_name
  if [ $? -ne 0 ]; then
    echo "$(t "虚拟CAN接口 $interface_name 不存在或无法访问" "Virtual CAN interface $interface_name does not exist or is inaccessible")"
  fi
}

# 函数: 发送CAN消息（支持CAN FD和分段发送）
send_can_message() {
  local interface_name=$1
  local can_id=$2
  local data=$3
  echo "$(t "向接口 $interface_name 发送CAN消息: ID=$can_id, 数据=$data" "Sending CAN message to interface $interface_name: ID=$can_id, data=$data")"

  # 检查数据长度
  data_length=${#data}
  if [ $data_length -le 16 ]; then
    # 标准CAN帧（最多8字节）
    formatted_data=$(echo $data | sed 's/\(..\)/\1./g' | sed 's/\.$//')
    cansend $interface_name "$can_id#$formatted_data"
  else
    # CAN FD帧（最多64字节）
    if [ $data_length -le 128 ]; then
      formatted_data=$(echo $data | sed 's/\(..\)/\1./g' | sed 's/\.$//')
      cansend $interface_name "$can_id##1$formatted_data"
    else
      # 分段发送（超过64字节）
      segment_size=16  # 每段8字节（16个字符）
      total_segments=$(( (data_length + segment_size - 1) / segment_size ))
      for (( i=0; i<total_segments; i++ )); do
        start=$(( i * segment_size ))
        end=$(( start + segment_size ))
        segment=${data:start:segment_size}
        formatted_data=$(echo $segment | sed 's/\(..\)/\1./g' | sed 's/\.$//')
        cansend $interface_name "$can_id#$formatted_data"
        if [ $? -ne 0 ]; then
          echo "$(t "分段发送失败" "Segmented sending failed")"
          exit 1
        fi
        echo "$(t "分段 $((i+1))/$total_segments 发送成功: $segment" "Segment $((i+1))/$total_segments sent successfully: $segment")"
      done
    fi
  fi

  if [ $? -eq 0 ]; then
    echo "$(t "CAN消息发送成功" "CAN message sent successfully")"
  else
    echo "$(t "无法发送CAN消息" "Failed to send CAN message")"
    exit 1
  fi
}

# 函数: 接收CAN消息
receive_can_message() {
  local interface_name=$1
  echo "$(t "从接口 $interface_name 接收CAN消息..." "Receiving CAN messages from interface $interface_name...")"
  candump $interface_name
}

# 函数: 清理所有虚拟CAN接口
cleanup_all_vcan_interfaces() {
  echo "$(t "清理所有虚拟CAN接口..." "Cleaning up all virtual CAN interfaces...")"
  for interface in $(ip link show | grep vcan | awk -F: '{print $2}'); do
    delete_vcan_interface $interface
  done
}

# 函数: 设置cansend和candump的权限
set_can_tools_permissions() {
  echo "$(t "设置cansend和candump的权限..." "Setting permissions for cansend and candump...")"
  for tool in cansend candump; do
    if [ -f "$(which $tool)" ]; then
      sudo setcap 'cap_net_admin,cap_net_raw+ep' "$(which $tool)"
      if [ $? -eq 0 ]; then
        echo "$(t "$tool 权限设置成功" "Permissions set successfully for $tool")"
      else
        echo "$(t "$tool 权限设置失败" "Failed to set permissions for $tool")"
        exit 1
      fi
    else
      echo "$(t "$tool 未找到，请确保can-utils已安装" "$tool not found. Please make sure can-utils is installed")"
      exit 1
    fi
  done
}

# 主程序
if [ "$1" == "create" ]; then
  # 获取接口名称，如果未指定则使用默认值
  VCAN_NAME=${2:-$DEFAULT_VCAN_NAME}
  MTU=$3
  load_vcan_module
  create_vcan_interface $VCAN_NAME $MTU
  bring_up_interface $VCAN_NAME
  install_can_utils_if_needed
elif [ "$1" == "delete" ]; then
  # 获取接口名称，如果未指定则使用默认值
  VCAN_NAME=${2:-$DEFAULT_VCAN_NAME}
  delete_vcan_interface $VCAN_NAME
elif [ "$1" == "status" ]; then
  # 获取接口名称，如果未指定则使用默认值
  VCAN_NAME=${2:-$DEFAULT_VCAN_NAME}
  check_interface_status $VCAN_NAME
elif [ "$1" == "send" ]; then
  # 发送CAN消息
  VCAN_NAME=${2:-$DEFAULT_VCAN_NAME}
  CAN_ID=$3
  DATA=$4
  if [ -z "$CAN_ID" ] || [ -z "$DATA" ]; then
    echo "$(t "错误: 发送CAN消息时需要提供CAN ID和数据" "Error: CAN ID and data are required when sending a CAN message")"
    echo "$(t "示例: $0 send vcan0 123 DEADBEEF" "Example: $0 send vcan0 123 DEADBEEF")"
    exit 1
  fi
  send_can_message $VCAN_NAME $CAN_ID $DATA
elif [ "$1" == "receive" ]; then
  # 接收CAN消息
  VCAN_NAME=${2:-$DEFAULT_VCAN_NAME}
  receive_can_message $VCAN_NAME
elif [ "$1" == "cleanup" ]; then
  # 清理所有虚拟CAN接口
  cleanup_all_vcan_interfaces
elif [ "$1" == "set-permissions" ]; then
  # 设置cansend和candump的权限
  set_can_tools_permissions
else
  echo "$(t "用法: $0 {create [接口名称] [MTU]|delete [接口名称]|status [接口名称]|send [接口名称] [CAN ID] [数据]|receive [接口名称]|cleanup|set-permissions}" "Usage: $0 {create [interface] [MTU]|delete [interface]|status [interface]|send [interface] [CAN ID] [data]|receive [interface]|cleanup|set-permissions}")"
  echo "$(t "示例:" "Examples:")"
  echo "  $0 create           # $(t "创建默认的vcan0接口" "Create the default vcan0 interface")"
  echo "  $0 create vcan1 128 # $(t "创建自定义的vcan1接口并设置MTU为128" "Create a custom vcan1 interface with MTU 128")"
  echo "  $0 delete           # $(t "删除默认的vcan0接口" "Delete the default vcan0 interface")"
  echo "  $0 delete vcan1     # $(t "删除自定义的vcan1接口" "Delete the custom vcan1 interface")"
  echo "  $0 status           # $(t "检查默认的vcan0接口状态" "Check the status of the default vcan0 interface")"
  echo "  $0 status vcan1     # $(t "检查自定义的vcan1接口状态" "Check the status of the custom vcan1 interface")"
  echo "  $0 send vcan0 123 DEADBEEF # $(t "向vcan0发送CAN消息，ID=123, 数据=DEADBEEF" "Send a CAN message to vcan0, ID=123, data=DEADBEEF")"
  echo "  $0 send vcan0 123 DEADBEEFDDFFAACCAAZZ # $(t "发送超过8字节的数据（支持CAN FD和分段发送）" "Send data longer than 8 bytes (supports CAN FD and segmented sending)")"
  echo "  $0 receive vcan0    # $(t "从vcan0接收CAN消息" "Receive CAN messages from vcan0")"
  echo "  $0 cleanup          # $(t "删除所有虚拟CAN接口" "Delete all virtual CAN interfaces")"
  echo "  $0 set-permissions  # $(t "设置cansend和candump的权限" "Set permissions for cansend and candump")"
  exit 1
fi

exit 0
