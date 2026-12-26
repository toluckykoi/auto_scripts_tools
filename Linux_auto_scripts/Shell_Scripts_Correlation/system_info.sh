#!/bin/bash
# @Author: 蓝陌
# @Date:   2024-07-14 15:22:06
# @Last Modified time: 2024-07-14 15:22:06
# 服务器信息脚本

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


clear

export LESSCHARSET=utf-8
current_script_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
current_script_path="$current_script_path/logs"
[ ! -d "$current_script_path" ] && mkdir -p "$current_script_path"
LogFileName="$current_script_path/System_Info-`date +%Y%m%d`.txt"
EchoFormat=$(for (( i=0;i<35;i++ ));do echo -n "=";done)

# 系统信息
SystemInfo(){
    printf "${EchoFormat} $(t "系统信息" "System Information") ${EchoFormat}\n"
    printf "$(t "系统类型" "System Type"): %-10s\n" $(uname -a| awk '{print $NF}')
    printf "$(t "系统版本" "OS Version"): %-10s\n" "$(cat /etc/os-release | grep "^PRETTY_NAME=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')"
    printf "$(t "内核信息" "Kernel"): %-10s\n" $(uname -r)
    printf "$(t "主机名" "Hostname"): %-10s\n" $(uname -n)
    printf "$(t "编码格式" "Locale"): %-10s\n" ${LANG}
    printf "$(t "系统当前时间" "Current Time"): %-10s %-10s\n" $(date +%F) $(date +%T)
    printf "$(t "系统运行负载" "Load Average"): %-4s %-1s\n" $(uptime | awk -F: '{print $5 }'|awk -F, '{print $1,"%"}')
    printf "$(t "系统运行天数" "Uptime Days"): %-10s\n" $(uptime |awk '{print $3}')
    printf "$(t "在线用户人数" "Online Users"): %-3s\n" $(w|tail -n +3|wc -l)

    if [ -f /etc/selinux/config ]; then
        printf "SELinux: %-10s\n" $(grep "SELINUX=[d|e|p]" /etc/selinux/config | awk -F= '{print $2}')
    else
        printf "SELinux: %-10s\n" "NULL"
    fi

    echo -e "$(t "最后一次修改时间" "Last Uptime"): $(uptime -p)"
    echo -e "$(t "IP地址" "IP Address"): $(hostname -I | cut -d' ' -f1)"
    echo -e "$(t "Cpu处理器" "CPU Model"): $(grep "model name" /proc/cpuinfo |awk -F: '{print $2}'|sort -u|cut -c 2-50)"
    echo -e "$(t "内存空间" "Memory"): $(free -h | awk '{ print $3 "/" $2 }' | awk 'NR==2')"
    echo -e "$(t "交换空间" "Swap"): $(free -h | awk '{ print $3 "/" $2 }' | awk 'NR==3')"
}


# CPU信息
CpuInfo(){
    MemonyId=$(top -b -n1|awk 'NR==3'|awk -F, '{print $4}'| cut -c 1-5)
    MemonyUse=$(echo "100-${MemonyId}" |bc)
    printf "${EchoFormat} $(t "CPU信息" "CPU Info") ${EchoFormat}\n"
    printf "$(t "逻辑CPU核数" "Logical CPUs"): %-3s\n" $(grep "processor" /proc/cpuinfo|sort -u|wc -l)
    printf "$(t "物理CPU核数" "Physical CPUs"): %-3s\n" $(grep "physical id" /proc/cpuinfo |sort -u|wc -l)
    printf "$(t "CPU架构" "CPU Architecture"): %-3s\n" $(uname -m)
    printf "$(t "CPU设置型号" "CPU Model"): %-3s\n" "$(grep "model name" /proc/cpuinfo |awk -F: '{print $2}'|sort -u|cut -c 2-50)"
    echo -e "$(t "CPU 1分钟负载" "CPU 1-min load"): `awk  '{printf "%15s",$1}' /proc/loadavg`"
    echo -e "$(t "CPU 5分钟负载" "CPU 5-min load"): `awk  '{printf "%15s",$2}' /proc/loadavg`"
    echo -e "$(t "CPU10分钟负载" "CPU 10-min load"): `awk  '{printf "%15s",$3}' /proc/loadavg`"
    printf "$(t "使用CPU占比" "CPU Usage"): %-1s %-1s\n" ${MemonyUse} %
    printf "$(t "空闲CPU占比" "CPU Idle"): %-1s %-1s\n" ${MemonyId} %
    printf "$(t "占用CPU Top10信息" "Top 10 CPU Processes"):\n\n"
    ps -eo user,pid,pcpu,pmem,args --sort=-pcpu  |head -n 10
}


# Memory信息
MemoryInfo(){
    printf "${EchoFormat} $(t "内存信息" "Memory Info") ${EchoFormat}\n"
    printf "$(t "总共内存" "Total Memory"): %-1s\n" $(free -mh|awk "NR==2"|awk '{print $2}')
    printf "$(t "使用内存" "Used Memory"): %-1s\n" $(free -mh|awk "NR==2"|awk '{print $3}')
    printf "$(t "剩余内存" "Free Memory"): %-1s\n" $(free -mh|awk "NR==2"|awk '{print $4}')
    printf "$(t "内存使用占比" "Memory Usage"): %-1s %-1s\n" $(free | grep -i mem |awk '{print $6/$2*100}'|cut -c1-5) %
    printf "$(t "占用内存排名前10的soft" "Top 10 Memory Processes"):\n\n"
    ps -eo user,pid,pcpu,pmem,args --sort=-pmem  |head -n 10
}


# 磁盘使用量排序：
Disk_Info() {
    printf "${EchoFormat} $(t "各分区使用率" "Disk Usage") ${EchoFormat}\n"
    df -h
    echo
}


# Swap信息
SwapInfo(){
    printf "${EchoFormat} $(t "Swap信息" "Swap Info") ${EchoFormat}\n"
    printf "$(t "Swap总大小" "Total Swap"): %-1s\n" $(free -mh|awk "NR==3"|awk '{print $2}')
    printf "$(t "已用Swap" "Used Swap"): %-1s\n" $(free -mh|awk "NR==3"|awk '{print $3}')
    printf "$(t "可用Swap" "Free Swap"): %-1s\n" $(free -mh|awk "NR==3"|awk '{print $4}')
}


# 网络信息
NetworkInfo(){
    printf "${EchoFormat} $(t "网络信息" "Network Info") ${EchoFormat}\n"
    printf "$(t "IP地址" "IP Address"): %-1s %-1s %-1s %-1s\n" $(ifconfig -a|grep inet|grep -v 127.0.0.1|grep -v inet6|awk '{print $2}'|tr -d "addr:")
    printf "$(t "网关" "Gateway"): %-1s %-1s %-1s %-1s\n" $(ifconfig -a|grep "netmask"|grep -v 127.0.0.1|awk '{print $4}') 
    printf "DNS: %-1s %-1s %-1s %-1s %-1s\n" $(grep "nameserver" /etc/resolv.conf | awk '{print $2}')
    if (ping -c2 -w2 www.baidu.com &>/dev/null);then
        printf "$(t "网络是否连通" "Connectivity"): %s\n" "$(t "是" "Yes")"
    else
        printf "$(t "网络是否连通" "Connectivity"): %s\n" "$(t "否" "No")"
    fi
}


# docker检查
DockerInfo(){
    if command -v docker >/dev/null 2>&1; then
        printf "${EchoFormat} $(t "docker运行情况" "Docker Status") ${EchoFormat}\n"
        printf "$(t "当前正在运行的容器：" "Running containers:")\n $(docker ps --format "{{.Names}}")\n"
        printf "$(t "当前没有运行的容器：" "Stopped containers:")\n $(docker ps --format "{{.Names}}"|grep Exited)\n"
    fi
}


#直接打印
# SystemInfo 
# CpuInfo
# MemoryInfo
# Disk_Info
# SwapInfo
# NetworkInfo
# DockerInfo


All(){
    SystemInfo 
    CpuInfo
    MemoryInfo
    Disk_Info
    SwapInfo
    NetworkInfo
    DockerInfo
}

All >${LogFileName};less ${LogFileName}
