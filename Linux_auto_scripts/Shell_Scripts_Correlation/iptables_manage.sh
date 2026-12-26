#!/bin/bash
# @Author: 幸运的锦鲤
# @Date:   2024-11-13 22:14:06
# @Last Modified time: 
# 管理iptables防火墙基础规则的shell脚本
# 主要功能：
# 1. 查看当前iptables的规则。
# 2. 清空所有iptables的规则。
# 3. 放行指定IP访问。
# 4. 封堵常见端口。
# 5. 自定义规则。
# 6. 删除单条iptables规则。
# 7. 关闭selinux。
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



[ $(id -u) -gt 0 ] && echo "$(t "请用root用户执行此脚本，Ubuntu请使用 sudo xxx." "Please run this script as root. On Ubuntu, use: sudo xxx.")" && exit 1


tables(){
while true
do
echo "$(t "
(1) 查看iptables
(2) 清空所有规则
(3) 放行指定IP访问
(4) 封堵常见端口
(5) 自定义规则
(6) 删除单条规则
(7) 关闭selinux
(0) 退出" "
(1) View iptables rules
(2) Flush all rules
(3) Allow access from a specified IP
(4) Block common ports
(5) Custom rules
(6) Delete a single rule
(7) Disable SELinux
(0) Exit")"
read -p "$(t "选择要执行的项:  " "Select an option:  ")" put
case $put in

1)
echo "************************************************************************"
iptables -nvL
echo "************************************************************************"
echo "*************************************NAT********************************"
iptables -nL -t nat
echo "*************************************NAT********************************"
;;
2)
iptables -F
iptables -t nat -F
;;
3)
read -p "$(t "请输入要放行的IP: " "Enter the IP to allow: ")" a 
#ipadd=$(ifconfig |grep "broadcast"|awk '{print $2}')
iptables -I INPUT -s $a   -j ACCEPT
[ $? -eq 0 ]
    echo "$(t "已放行$a" "Allowed $a")"
    sleep 2
;;
4)
read -p "$(t "请务必先放行IP再执行此操作，否则会导致ssh无法登录设备yes/exit：" "Make sure you have allowed your IP before continuing, otherwise SSH will be blocked (yes/exit): ")" waring
if [ "$waring" = "yes" ];then
    iptables -A INPUT -p tcp -m multiport  --dport 22,23 -j DROP
[ $? -eq 0 ]
    echo "$(t "ssh,telnet端口已禁止所有IP连接" "SSH and Telnet ports are now blocked for all IPs")"
    sleep 2       
    iptables -A INPUT -p tcp --dport 3306 -j DROP
[ $? -eq 0 ]   
    echo "$(t "mysql端口已禁止所有IP连接" "MySQL port is now blocked for all IPs")"
    sleep 2
    iptables -A INPUT -p tcp -m multiport  --dport 21,20 -j DROP #-m multiport  同时封堵多个端口
[ $? -eq 0 ] 
    echo "$(t "ftp端口已禁用所有IP连接" "FTP ports are now blocked for all IPs")"
    sleep 2     
    iptables -A INPUT -p tcp -m multiport  --dport 445,139,135,137,138,1434  -j DROP
  [ $? -eq 0 ]
    echo "$(t "共享服务端口已禁用所有IP连接" "SMB/sharing service ports are now blocked for all IPs")"
    iptables -A INPUT -p tcp -m multiport --dport 25,53
[ $? -eq 0 ]
    echo "$(t "邮件传输协议端口已禁用所有IP连接" "Mail transfer protocol ports are now blocked for all IPs")"
elif [ "waring" = "exit" ];then
    exit 0
fi
;;
5)
#IP=$(ifconfig |grep "broadcast"|awk '{print $2}')
echo "$(t "输入1禁止访问所有端口，输入2指定端口禁止访问,exit退出" "Enter 1 to block all ports, 2 to block specified ports, exit to quit")"
read -p "$(t "输入策略写入方式：" "Choose policy mode: ")" A
if [ "$A" = 1 ];then
    read -p "$(t "请输入要放行的IP：" "Enter the IP to allow: ")" IP
    iptables -A INPUT -j DROP
    echo "$(t "已禁止所有连接" "All connections have been blocked")"
    iptables -I INPUT -s $IP -j ACCEPT
    echo "$(t "允许$IP访问" "Allowed access from $IP")"
elif [ "$A" = 2 ];then
    read -p "$(t "请输入放行的IP：" "Enter the IP to allow: ")" IPADD
    read -p "$(t "请输入端口协议(tcp/udp): " "Enter the protocol (tcp/udp): ")" TCP
    #read -p "请输入允许访问的端口：" PORT
    read -p "$(t "请输入禁止访问的端口：" "Enter the port(s) to block: ")" DRPORT
    iptables -A INPUT -p $TCP -m multiport  --dport $DRPORT -j DROP       
    echo "$(t "$DRPORT已禁止所有连接" "Port(s) $DRPORT are now blocked for all connections")"
    iptables -I INPUT -s $IPADD   -j ACCEPT   
    echo "$(t "允许$IPADD访问" "Allowed access from $IPADD")"
elif [ "$A" = "exit" ];then
    continue    
fi
;;
6)
iptables -L -n --line-number              
read -p "$(t "请输入要删除的规则序号：" "Enter the rule number to delete: ")" A
iptables -D INPUT $A
;;
7)
echo -e "\033[34m $(t "输入1临时关闭firewalld和selinux，输入2永久关闭" "Enter 1 to temporarily stop firewalld and SELinux, 2 to disable them permanently") \033[0m"
read -p "$(t "请输入要操作的功能：" "Enter the action to perform: ")" PUT
if [ "$PUT" = 1 ];then
    systemctl stop firewalld.service
    setenforce 0
    echo -e "\033[31m $(t "已临时关闭firewalld和selinux" "firewalld and SELinux have been temporarily stopped") \033[0m"
elif [ "$PUT" = 2 ];then
    systemctl stop firewalld.service
    systemctl disable firewalld.service
    sed -i "s/SELINUX=enforcing/SELINUX=disabled/" /etc/selinux/config    
    echo -e "\033[31m $(t "已永久关闭firewalld和selinux,需重启系统生效" "firewalld and SELinux have been permanently disabled; reboot to take effect") \033[0m"
fi
sleep 3
echo -e "\033[34m $(t "重新启用firewalld输入1/启用selinux输入2/查看状态请输入status" "Enter 1 to re-enable firewalld / 2 to enable SELinux / status to check status") \033[0m"
read -p "$(t "请输入你的选择:  " "Enter your choice:  ")" input

if [ "$input" = 1 ];then
    systemctl start firewalld.service
    systemctl enable firewalld.service
    echo "$(t "已启用firewalld" "firewalld has been enabled")"

elif [ "$input" = 2 ];then
    setenforce 1
    sed -i "s/SELINUX=disabled/SELINUX=enforcing/" /etc/selinux/config
    echo "$(t "已启用selinux" "SELinux has been enabled")"

elif [ "$input" = "status" ];then
    echo -e "\033[34m $(t "查看firewalld状态: " "firewalld status: ") \033[0m"
    echo ""
    firewall-cmd --state
    echo ""
    echo -e "\033[34m $(t "查看selinux状态: " "SELinux status: ") \033[0m"
    echo ""
    /usr/sbin/sestatus -v
fi
;;
0)
break
exit 0
;;
*)
echo -e "\033[31m $(t "您的输入有误,请重新输入[0~7]的数字" "Invalid input, please enter a number between 0 and 7") \033[0m"
;;
esac
done
}

tables
