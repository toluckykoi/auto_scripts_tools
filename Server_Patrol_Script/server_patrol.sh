#!/bin/bash
# @Author: 蓝陌
# @Date:   2020-03-16 09:56:57
# @Last Modified by:   蓝陌
# @Last Modified time: 2024-07-14 01:06:31
# @E-mail: sityliu@163.com
#!/bin/bash
#主机信息每日巡检修改版，支持多发行版 Linux

# 定义变量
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

# 脚本版本信息
VERSION="2024-07-14 | 2024-07-14 update"

clear
# IPADDR=$(curl -s https://ipinfo.io/ip)
#环境变量PATH没设好，在cron里执行时有很多命令会找不到
export PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin:/root/bin
source /etc/profile

[ $(id -u) -gt 0 ] && echo "$(t "请用root用户执行此脚本！" "Please run this script as root!")" && exit 1
systemVersion=$(cat /etc/os-release | grep "^VERSION_ID=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')

#日志相关
PROGPATH=`echo $0 | sed -e 's,[\\/][^\\/][^\\/]*$,,'`
[ -f $PROGPATH ] && PROGPATH="."
LOGPATH="$PROGPATH/logs"
[ -e $LOGPATH ] || mkdir $LOGPATH
RESULTFILE="$LOGPATH/Host_Daily_Check-`date +%Y%m%d`.txt"


#定义报表的全局变量
report_DateTime="" #日期 ok
report_Hostname="" #主机名 ok
report_OSRelease="" #发行版本 ok
report_Kernel="" #内核 ok
report_Language="" #语言/编码 ok
report_LastReboot="" #最近启动时间 ok
report_Uptime="" #运行时间（天） ok
report_CPUs="" #CPU数量 ok
report_CPUType="" #CPU类型 ok
report_Arch="" #CPU架构 ok
report_MemTotal="" #内存总容量(MB) ok
report_MemFree="" #内存剩余(MB) ok
report_MemUsedPercent="" #内存使用率% ok
report_DiskTotal="" #硬盘总容量(GB) ok
report_DiskFree="" #硬盘剩余(GB) ok
report_DiskUsedPercent="" #硬盘使用率% ok
report_InodeTotal="" #Inode总量 ok
report_InodeFree="" #Inode剩余 ok
report_InodeUsedPercent="" #Inode使用率 ok
report_IP="" #IP地址 ok
report_MAC="" #MAC地址 ok
report_Gateway="" #默认网关 ok
report_DNS="" #DNS ok
report_Listen="" #监听 ok
report_Selinux="" #Selinux ok
report_Firewall="" #防火墙 ok
report_USERs="" #用户 ok
report_USEREmptyPassword="" #空密码用户 ok
report_USERTheSameUID="" #相同ID的用户 ok 
report_PasswordExpiry="" #密码过期（天） ok
report_RootUser="" #root用户 ok
report_Sudoers="" #sudo授权 ok
report_SSHAuthorized="" #SSH信任主机 ok
report_SSHDProtocolVersion="" #SSH协议版本 ok
report_SSHDPermitRootLogin="" #允许root远程登录 ok
report_DefunctProsess="" #僵尸进程数量 ok
report_SelfInitiatedService="" #自启动服务数量 ok
report_SelfInitiatedProgram="" #自启动程序数量 ok
report_RuningService="" #运行中服务数 ok
report_Crontab="" #计划任务数 ok
report_Syslog="" #日志服务 ok
report_SNMP="" #SNMP OK
report_NTP="" #NTP ok
report_JDK="" #JDK版本 ok
function version(){
echo ""
echo ""
echo "$(t "系统巡检脚本：Version $VERSION" "System Inspection Script: Version $VERSION")"
}

function getCpuStatus(){
    echo ""
    echo ""
    echo "$(t "############################ CPU检查 #############################" "############################ CPU Check #############################")"
    Physical_CPUs=$(grep "physical id" /proc/cpuinfo| sort | uniq | wc -l)
    Virt_CPUs=$(grep "processor" /proc/cpuinfo | wc -l)
    CPU_Kernels=$(grep "cores" /proc/cpuinfo|uniq| awk -F ': ' '{print $2}')
    CPU_Type=$(grep "model name" /proc/cpuinfo | awk -F ': ' '{print $2}' | sort | uniq)
    CPU_Arch=$(uname -m)
    echo "$(t "物理CPU个数: $Physical_CPUs" "Physical CPUs: $Physical_CPUs")"
    echo "$(t "逻辑CPU个数: $Virt_CPUs" "Logical CPUs: $Virt_CPUs")"
    echo "$(t "每CPU核心数: $CPU_Kernels" "Cores per CPU: $CPU_Kernels")"
    echo "$(t "CPU型号: $CPU_Type" "CPU model: $CPU_Type")"
    echo "$(t "CPU架构: $CPU_Arch" "CPU architecture: $CPU_Arch")"
    #报表信息
    report_CPUs=$Virt_CPUs #CPU数量
    report_CPUType=$CPU_Type #CPU类型
    report_Arch=$CPU_Arch #CPU架构
}


function getMemStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 内存检查 ############################" "############################ Memory Check ############################")"
    free -h
    #报表信息
    MemTotal=$(grep MemTotal /proc/meminfo| awk '{print $2}') #KB
    MemFree=$(grep MemFree /proc/meminfo| awk '{print $2}') #KB
    let MemUsed=MemTotal-MemFree
    MemPercent=$(awk "BEGIN {if($MemTotal==0){printf 100}else{printf \"%.2f\",$MemUsed*100/$MemTotal}}")
    report_MemTotal="$((MemTotal/1024))""MB" #内存总容量(MB)
    report_MemFree="$((MemFree/1024))""MB" #内存剩余(MB)
    report_MemUsedPercent="$(awk "BEGIN {if($MemTotal==0){printf 100}else{printf \"%.2f\",$MemUsed*100/$MemTotal}}")""%" #内存使用率%
}


function getDiskStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 磁盘检查 ############################" "############################ Disk Check ############################")"
    df -hiP | sed 's/Mounted on/Mounted/'> /tmp/inode
    df -hTP | sed 's/Mounted on/Mounted/'> /tmp/disk 
    join /tmp/disk /tmp/inode | awk '{print $1,$2,"|",$3,$4,$5,$6,"|",$8,$9,$10,$11,"|",$12}'| column -t
    #报表信息
    diskdata=$(df -TP | sed '1d' | awk '$2!="tmpfs"{print}') #KB
    disktotal=$(echo "$diskdata" | awk '{total+=$3}END{print total}') #KB
    diskused=$(echo "$diskdata" | awk '{total+=$4}END{print total}') #KB
    diskfree=$((disktotal-diskused)) #KB
    diskusedpercent=$(echo $disktotal $diskused | awk '{if($1==0){printf 100}else{printf "%.2f",$2*100/$1}}') 
    inodedata=$(df -iTP | sed '1d' | awk '$2!="tmpfs"{print}')
    inodetotal=$(echo "$inodedata" | awk '{total+=$3}END{print total}')
    inodeused=$(echo "$inodedata" | awk '{total+=$4}END{print total}')
    inodefree=$((inodetotal-inodeused))
    inodeusedpercent=$(echo $inodetotal $inodeused | awk '{if($1==0){printf 100}else{printf "%.2f",$2*100/$1}}')
    report_DiskTotal=$((disktotal/1024/1024))"GB" #硬盘总容量(GB)
    report_DiskFree=$((diskfree/1024/1024))"GB" #硬盘剩余(GB)
    report_DiskUsedPercent="$diskusedpercent""%" #硬盘使用率%
    report_InodeTotal=$((inodetotal/1000))"K" #Inode总量
    report_InodeFree=$((inodefree/1000))"K" #Inode剩余
    report_InodeUsedPercent="$inodeusedpercent""%" #Inode使用率%
}


function getSystemStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 系统检查 ############################" "############################ System Check ############################")"
    if [ -e /etc/sysconfig/i18n ];then
    default_LANG="$(grep "LANG=" /etc/sysconfig/i18n | grep -v "^#" | awk -F '"' '{print $2}')"
    else
    default_LANG=$LANG
    fi
    export LANG="en_US.UTF-8"
    Release=$(cat /etc/os-release | grep "^PRETTY_NAME=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')
    Kernel=$(uname -r)
    OS=$(uname -o)
    Hostname=$(uname -n)
    if [ -f /etc/selinux/config ]; then
        SELinux=$(/usr/sbin/sestatus | grep "SELinux status: " | awk '{print $3}')
    else
        SELinux="NULL"
    fi
    LastReboot=$(who -b | awk '{print $3,$4}')
    uptime=$(uptime | sed 's/.*up \([^,]*\), .*/\1/')
    echo "$(t "系统：$OS" "OS: $OS")"
    echo "$(t "发行版本：$Release" "Release: $Release")"
    echo "$(t "内核：$Kernel" "Kernel: $Kernel")"
    echo "$(t "主机名：$Hostname" "Hostname: $Hostname")"
    echo "SELinux：$SELinux"
    echo "$(t "语言/编码：$default_LANG" "Language/Encoding: $default_LANG")"
    echo "$(t "当前时间：$(date +'%F %T')" "Current time: $(date +'%F %T')")"
    echo "$(t "最后启动：$LastReboot" "Last boot: $LastReboot")"
    echo "$(t "运行时间：$uptime" "Uptime: $uptime")"
    #报表信息
    report_DateTime=$(date +"%F %T") #日期
    report_Hostname="$Hostname" #主机名
    report_OSRelease="$Release" #发行版本
    report_Kernel="$Kernel" #内核
    report_Language="$default_LANG" #语言/编码
    report_LastReboot="$LastReboot" #最近启动时间
    report_Uptime="$uptime" #运行时间（天）
    report_Selinux="$SELinux"
    export LANG="$default_LANG"
}

function getServiceStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 服务检查 ############################" "############################ Service Check ############################")"
    echo ""
    conf=$(systemctl list-unit-files --type=service --state=enabled --no-pager | grep "enabled")
    process=$(systemctl list-units --type=service --state=running --no-pager | grep ".service")
    #报表信息
    report_SelfInitiatedService="$(echo "$conf" | wc -l)" #自启动服务数量
    report_RuningService="$(echo "$process" | wc -l)" #运行中服务数量

    # conf=$(/sbin/chkconfig | grep -E ":on|:启用")
    # process=$(/sbin/service --status-all 2>/dev/null | grep -E "is running|正在运行")
    # #报表信息
    # report_SelfInitiatedService="$(echo "$conf" | wc -l)" #自启动服务数量
    # report_RuningService="$(echo "$process" | wc -l)" #运行中服务数量
    echo "$(t "服务配置" "Service configuration")"
    echo "--------"
    echo "$conf" | column -t
    echo ""
    echo "$(t "正在运行的服务" "Running services")"
    echo "--------------"
    echo "$process"
}


function getAutoStartStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 自启动检查 ##########################" "############################ Startup Check ##########################")"
    conf=$(systemctl list-unit-files --type=service --state=enabled)
    echo "$conf"
    #报表信息
    report_SelfInitiatedProgram="$(echo $conf | wc -l)" #自启动程序数量
}


function getLoginStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 登录检查 ############################" "############################ Login Check ############################")"
    last | head
}



function getNetworkStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 网络检查 ############################" "############################ Network Check ############################")"

    for i in $(ip link | grep BROADCAST | awk -F: '{print $2}');do ip add show $i | grep -E "BROADCAST|global"| awk '{print $2}' | tr '\n' ' ' ;echo "" ;done

    GATEWAY=$(ip route | grep default | awk '{print $3}')
    DNS=$(grep nameserver /etc/resolv.conf| grep -v "#" | awk '{print $2}' | tr '\n' ',' | sed 's/,$//')
    echo ""
    echo "$(t "网关：$GATEWAY " "Gateway: $GATEWAY ")"
    echo "DNS：$DNS"
    #报表信息
    IP=$(ip -f inet addr | grep -v 127.0.0.1 | grep inet | awk '{print $NF,$2}' | tr '\n' ',' | sed 's/,$//')
    MAC=$(ip link | grep -v "LOOPBACK\|loopback" | awk '{print $2}' | sed 'N;s/\n//' | tr '\n' ',' | sed 's/,$//')
    report_IP="$IP" #IP地址
    report_MAC=$MAC #MAC地址
    report_Gateway="$GATEWAY" #默认网关
    report_DNS="$DNS" #DNS
}

function getListenStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 监听检查 ############################" "############################ Listen Check ############################")"
    TCPListen=$(ss -ntul | column -t)
    echo "$TCPListen"
    #报表信息
    report_Listen="$(echo "$TCPListen"| sed '1d' | awk '/tcp/ {print $5}' | awk -F: '{print $NF}' | sort | uniq | wc -l)"
    }


function getCronStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 计划任务检查 ########################" "############################ Crontab Check ########################")"
    Crontab=0
    for shell in $(grep -v "/sbin/nologin" /etc/shells);do
        for user in $(grep "$shell" /etc/passwd| awk -F: '{print $1}');do
            crontab -l -u $user >/dev/null 2>&1
            status=$?
            if [ $status -eq 0 ];then
                echo "$user"
                echo "--------"
                crontab -l -u $user
                let Crontab=Crontab+$(crontab -l -u $user | wc -l)
                echo ""
            fi
        done
    done
    #计划任务
    find /etc/cron* -type f | xargs -i ls -l {} | column -t
    let Crontab=Crontab+$(find /etc/cron* -type f | wc -l)
    #报表信息
    report_Crontab="$Crontab" #计划任务数
}


function getHowLongAgo(){
    # 计算一个时间戳离现在有多久了
    datetime="$*"
    [ -z "$datetime" ] && echo "$(t "错误的参数：getHowLongAgo() $*" "Invalid argument: getHowLongAgo() $*")"
    Timestamp=$(date +%s -d "$datetime") #转化为时间戳
    Now_Timestamp=$(date +%s)
    Difference_Timestamp=$(($Now_Timestamp-$Timestamp))
    days=0;hours=0;minutes=0;
    sec_in_day=$((60*60*24));
    sec_in_hour=$((60*60));
    sec_in_minute=60
    while (( $(($Difference_Timestamp-$sec_in_day)) > 1 ))
    do
    let Difference_Timestamp=Difference_Timestamp-sec_in_day
    let days++
    done
    while (( $(($Difference_Timestamp-$sec_in_hour)) > 1 ))
    do
    let Difference_Timestamp=Difference_Timestamp-sec_in_hour
    let hours++
    done
    echo "$(t "$days 天 $hours 小时前" "$days day(s) $hours hour(s) ago")"
}

function getUserLastLogin(){
    # 获取用户最近一次登录的时间，含年份
    # 很遗憾last命令不支持显示年份，只有"last -t YYYYMMDDHHMMSS"表示某个时间之间的登录，我
    # 们只能用最笨的方法了，对比今天之前和今年元旦之前（或者去年之前和前年之前……）某个用户
    # 登录次数，如果登录统计次数有变化，则说明最近一次登录是今年。
    username=$1
    : ${username:="`whoami`"}
    thisYear=$(date +%Y)
    oldesYear=$(last | tail -n1 | awk '{print $NF}')
    while(( $thisYear >= $oldesYear));do
    loginBeforeToday=$(last $username | grep $username | wc -l)
    loginBeforeNewYearsDayOfThisYear=$(last $username -t $thisYear"0101000000" | grep $username | wc -l)
    if [ $loginBeforeToday -eq 0 ];then
    echo "$(t "从未登录过" "Never logged in")"
    break
    elif [ $loginBeforeToday -gt $loginBeforeNewYearsDayOfThisYear ];then
    lastDateTime=$(last -i $username | head -n1 | awk '{for(i=4;i<(NF-2);i++)printf"%s ",$i}')" $thisYear" #格式如: Sat Nov 2 20:33 2015
    lastDateTime=$(date "+%Y-%m-%d %H:%M:%S" -d "$lastDateTime")
    echo "$lastDateTime"
    break
    else
    thisYear=$((thisYear-1))
    fi
    done
}

function getUserStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 用户检查 ############################" "############################ User Check ############################")"
    #/etc/passwd 最后修改时间
    pwdfile="$(cat /etc/passwd)"
    Modify=$(stat -c %y /etc/passwd | tr '.' " " | awk '{print $1,$2}')
    Modify2=$(stat -c %y /etc/shadow | tr '.' " " | awk '{print $1,$2}')

    echo "$(t "/etc/passwd 最后修改时间：$Modify ($(getHowLongAgo $Modify))" "/etc/passwd last modified: $Modify ($(getHowLongAgo $Modify))")"
    echo "$(t "/etc/shadow 最后修改时间：$Modify2 ($(getHowLongAgo $Modify2))" "/etc/shadow last modified: $Modify2 ($(getHowLongAgo $Modify2))")"
    echo ""
    echo "$(t "特权用户" "Privileged users")"
    echo "--------"
    RootUser=""
    for user in $(echo "$pwdfile" | awk -F: '{print $1}');do
    if [ $(id -u $user) -eq 0 ];then
    echo "$user"
    RootUser="$RootUser,$user"
    fi
    done
    echo ""
    echo "$(t "用户列表" "User list")"
    echo "--------"
    USERs=0
    echo "$(
    echo "$(t "用户名 UID GID HOME SHELL 最后一次登录" "Username UID GID HOME SHELL Last login")"
    for shell in $(grep -v "/sbin/nologin" /etc/shells);do
    for username in $(grep "$shell" /etc/passwd| awk -F: '{print $1}');do
    userLastLogin="$(getUserLastLogin $username)"
    echo "$pwdfile" | grep -w "$username" |grep -w "$shell"| awk -F: -v lastlogin="$(echo "$userLastLogin" | tr ' ' '_')" '{print $1,$3,$4,$6,$7,lastlogin}'
    done
    let USERs=USERs+$(echo "$pwdfile" | grep "$shell"| wc -l)
    done
    )" | column -t
    echo ""
    echo "$(t "空密码用户" "Users with empty password")"
    echo "----------"
    USEREmptyPassword=""
    for shell in $(grep -v "/sbin/nologin" /etc/shells);do
    for user in $(echo "$pwdfile" | grep "$shell" | cut -d: -f1);do
    r=$(awk -F: '$2=="!!"{print $1}' /etc/shadow | grep -w $user)
    if [ ! -z $r ];then
    echo $r
    USEREmptyPassword="$USEREmptyPassword,"$r
    fi
    done 
    done
    echo ""
    echo "$(t "相同ID的用户" "Users with duplicate UID")"
    echo "------------"
    USERTheSameUID=""
    UIDs=$(cut -d: -f3 /etc/passwd | sort | uniq -c | awk '$1>1{print $2}')
    for uid in $UIDs;do
    echo -n "$uid";
    USERTheSameUID="$uid"
    r=$(awk -F: 'ORS="";$3=='"$uid"'{print ":",$1}' /etc/passwd)
    echo "$r"
    echo ""
    USERTheSameUID="$USERTheSameUID $r,"
    done
    #报表信息
    report_USERs="$USERs" #用户
    report_USEREmptyPassword=$(echo $USEREmptyPassword | sed 's/^,//') 
    report_USERTheSameUID=$(echo $USERTheSameUID | sed 's/,$//') 
    report_RootUser=$(echo $RootUser | sed 's/^,//') #特权用户
}


function getPasswordStatus {
    echo ""
    echo ""
    echo "$(t "############################ 密码检查 ############################" "############################ Password Check ############################")"
    pwdfile="$(cat /etc/passwd)"
    echo ""
    echo "$(t "密码过期检查" "Password expiry check")"
    echo "------------"
    result=""
    for shell in $(grep -v "/sbin/nologin" /etc/shells);do
    for user in $(echo "$pwdfile" | grep "$shell" | cut -d: -f1);do
    get_expiry_date=$(/usr/bin/chage -l $user | grep 'Password expires' | cut -d: -f2)
    if [[ $get_expiry_date = ' never' || $get_expiry_date = 'never' ]];then
    printf "$(t "%-15s 永不过期\n" "%-15s never expires\n")" $user
    result="$result,$user:never"
    else
    password_expiry_date=$(date -d "$get_expiry_date" "+%s")
    current_date=$(date "+%s")
    diff=$(($password_expiry_date-$current_date))
    let DAYS=$(($diff/(60*60*24)))
    printf "$(t "%-15s %s天后过期\n" "%-15s expires in %s days\n")" $user $DAYS
    result="$result,$user:$DAYS days"
    fi
    done
    done
    report_PasswordExpiry=$(echo $result | sed 's/^,//')

    echo ""
    echo "$(t "密码策略检查" "Password policy check")"
    echo "------------"
    grep -v "#" /etc/login.defs | grep -E "PASS_MAX_DAYS|PASS_MIN_DAYS|PASS_MIN_LEN|PASS_WARN_AGE"
}


function getSudoersStatus(){
    echo ""
    echo ""
    echo "$(t "############################ Sudoers检查 #########################" "############################ Sudoers Check #########################")"
    conf=$(grep -v "^#" /etc/sudoers| grep -v "^Defaults" | sed '/^$/d')
    echo "$conf"
    echo ""
    #报表信息
    report_Sudoers="$(echo $conf | wc -l)"
}

function getInstalledStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 软件检查 ############################" "############################ Software Check ############################")"
    if command -v apt >/dev/null 2>&1; then
        apt list --upgradable 2>/dev/null | head -n 20 | awk '{print $1, $2}' | column -t
    elif command -v yum >/dev/null 2>&1; then
        rpm -qa --last | head -n 20 | column -t
    fi
}


function getProcessStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 进程检查 ############################" "############################ Process Check ############################")"
    if [ $(ps -ef | grep defunct | grep -v grep | wc -l) -ge 1 ];then
    echo ""
    echo "$(t "僵尸进程" "Zombie processes")";
    echo "--------"
    ps -ef | head -n1
    ps -ef | grep defunct | grep -v grep
    fi
    echo ""
    echo "$(t "内存占用TOP10" "Top 10 by memory usage")"
    echo "-------------"
    echo -e "PID %MEM RSS COMMAND
    $(ps aux | awk '{print $2, $4, $6, $11}' | sort -k3rn | head -n 10 )"| column -t 
    echo ""
    echo "$(t "CPU占用TOP10" "Top 10 by CPU usage")"
    echo "------------"
    top b -n1 | head -17 | tail -11
    #报表信息
    report_DefunctProsess="$(ps -ef | grep defunct | grep -v grep|wc -l)"
}


function getJDKStatus(){
    echo ""
    echo ""
    echo "$(t "############################ java_JDK检查 #############################" "############################ Java_JDK Check #############################")"
    java -version 2>/dev/null
    if [ $? -eq 0 ];then
        java -version 2>&1
    fi
    echo "JAVA_HOME=\"$JAVA_HOME\""
    #报表信息
    report_JDK="$(java -version 2>&1 | grep version | awk '{print $1,$3}' | tr -d '"')"
}


function getSyslogStatus(){
    echo ""
    echo ""
    echo "$(t "############################ syslog检查 ##########################" "############################ syslog Check ##########################")"
    echo "$(t "服务状态：$(getState rsyslog)" "Service status: $(getState rsyslog)")"
    echo ""
    echo "/etc/rsyslog.conf"
    echo "-----------------"
    cat /etc/rsyslog.conf 2>/dev/null | grep -v "^#" | grep -v "^\\$" | sed '/^$/d' | column -t
    #报表信息
    report_Syslog="$(getState rsyslog)"
}


function getFirewallStatus(){
    echo ""
    echo ""
    echo "$(t "############################ 防火墙检查 ##########################" "############################ Firewall Check ##########################")"
    #防火墙状态，策略等
    if command -v ufw >/dev/null 2>&1; then
        ufw_status=$(sudo ufw status verbose)
        echo "$ufw_status"
        echo ""
        echo "$(t "UFW 策略：" "UFW policy:")"
        echo "-----------------------"
        sudo ufw status
        echo ""
        echo "/etc/default/ufw"
        echo "-----------------------"
        cat /etc/default/ufw 2>/dev/null | grep -v "^#" | sed '/^$/d'
        #报表信息
        report_Firewall="$ufw_status"

    elif command -v iptables >/dev/null 2>&1; then
        iptables_status="$(systemctl status iptables | grep Active| head -n 1 | awk '{print $2,$3}')"
        echo "iptables: $iptables_status"
        echo ""
        echo "$(t "iptables 策略：" "iptables policy:")"
        echo "-----------------------"
        iptables -L
        echo ""
        echo "/etc/sysconfig/iptables"
        echo "-----------------------"
        cat /etc/sysconfig/iptables 2>/dev/null | grep -v "^#" | sed '/^$/d'
        report_Firewall="$iptables_status"

    elif command -v firewall >/dev/null 2>&1; then
        firewall_status=$(firewall-cmd --state)
        echo "firewall: $firewall_status"
        echo ""
        echo "$(t "firewall 策略：" "firewall policy:")"
        echo "-----------------------"
        firewall-cmd --list-all
        echo ""
        echo "/etc/firewalld/firewalld.conf"
        echo "-----------------------"
        cat /etc/firewalld/firewalld.conf 2>/dev/null | grep -v "^#" | sed '/^$/d'
        report_Firewall="$firewall_status"

    else
        echo "$(t "未知防火墙软件" "Unknown firewall software")"
    fi



}


function getSNMPStatus(){
    #SNMP服务状态，配置等
    echo ""
    echo ""
    echo "$(t "############################ SNMP检查 ############################" "############################ SNMP Check ############################")"
    if [ -e /etc/snmp/snmpd.conf ];then
        status="$(getState snmpd)"
        echo "$(t "服务状态：$status" "Service status: $status")"
        echo ""
        echo "/etc/snmp/snmpd.conf"
        echo "--------------------"
        cat /etc/snmp/snmpd.conf 2>/dev/null | grep -v "^#" | sed '/^$/d'
        report_SNMP="$(getState snmpd)"
    else
        echo "$(t "不存在SNMP服务！" "SNMP service not found!")"
        report_SNMP="$(t "服务状态：NULL" "Status: NULL")"
    fi
}



function getState(){
    r="$(systemctl is-active $1 2>&1)"
    echo "$r"
}


function getSSHStatus(){
    #SSHD服务状态，配置,受信任主机等
    echo ""
    echo ""
    echo "$(t "############################ SSH检查 #############################" "############################ SSH Check #############################")"
    #检查受信任主机
    pwdfile="$(cat /etc/passwd)"
    echo "$(t "服务状态：$(systemctl status sshd | grep Active| head -n 1 | awk '{print $2,$3}')" "Service status: $(systemctl status sshd | grep Active| head -n 1 | awk '{print $2,$3}')")"
    Protocol_Version=$(ssh -V |& grep 'OpenSSH')
    echo "$(t "SSH协议版本：$Protocol_Version" "SSH protocol version: $Protocol_Version")"
    echo ""
    echo "$(t "信任主机" "Trusted hosts")"
    echo "--------"
    authorized=0
    for user in $(echo "$pwdfile" | grep /bin/bash | awk -F: '{print $1}');do
        authorize_file=$(echo "$pwdfile" | grep -w $user | awk -F: '{printf $6"/.ssh/authorized_keys"}')
        authorized_host=$(cat $authorize_file 2>/dev/null | awk '{print $3}' | tr '\n' ',' | sed 's/,$//')
        if [ ! -z $authorized_host ];then
        echo "$(t "$user 授权 \"$authorized_host\" 无密码访问" "$user authorized \"$authorized_host\" for passwordless access")"
        fi
        let authorized=authorized+$(cat $authorize_file 2>/dev/null | awk '{print $3}'|wc -l)
    done

    echo ""
    echo "$(t "是否允许ROOT远程登录" "Permit root remote login")"
    echo "--------------------"
    config=$(cat /etc/ssh/sshd_config | grep PermitRootLogin)
    PermitRootLogin=$(echo $config | awk '{print $2}')
    echo "PermitRootLogin $PermitRootLogin"

    echo ""
    echo "/etc/ssh/sshd_config"
    echo "--------------------"
    cat /etc/ssh/sshd_config | grep -v "^#" | sed '/^$/d'

    #报表信息
    report_SSHAuthorized="$authorized" #SSH信任主机
    report_SSHDProtocolVersion="$Protocol_Version" #SSH协议版本
    report_SSHDPermitRootLogin="$PermitRootLogin" #允许root远程登录
}


function getNTPStatus(){
    #NTP服务状态，当前时间，配置等
    echo ""
    echo ""
    echo "$(t "############################ NTP检查 #############################" "############################ NTP Check #############################")"
    if [ -e /etc/ntp.conf ];then
        echo "$(t "服务状态：$(getState ntpd)" "Service status: $(getState ntpd)")"
        echo ""
        echo "/etc/ntp.conf"
        echo "-------------"
        cat /etc/ntp.conf 2>/dev/null | grep -v "^#" | sed '/^$/d'
        report_NTP="$(t "服务状态：$(getState ntpd)" "Status: $(getState ntpd)")"
    else
        echo "$(t "不存在 ntpd 服务！" "ntpd service not found!")"
        report_NTP="$(t "服务状态：NULL" "Status: NULL")"
    fi
}


function uploadHostDailyCheckReport(){
json="{
\"DateTime\":\"$report_DateTime\",
\"Hostname\":\"$report_Hostname\",
\"OSRelease\":\"$report_OSRelease\",
\"Kernel\":\"$report_Kernel\",
\"Language\":\"$report_Language\",
\"LastReboot\":\"$report_LastReboot\",
\"Uptime\":\"$report_Uptime\",
\"CPUs\":\"$report_CPUs\",
\"CPUType\":\"$report_CPUType\",
\"Arch\":\"$report_Arch\",
\"MemTotal\":\"$report_MemTotal\",
\"MemFree\":\"$report_MemFree\",
\"MemUsedPercent\":\"$report_MemUsedPercent\",
\"DiskTotal\":\"$report_DiskTotal\",
\"DiskFree\":\"$report_DiskFree\",
\"DiskUsedPercent\":\"$report_DiskUsedPercent\",
\"InodeTotal\":\"$report_InodeTotal\",
\"InodeFree\":\"$report_InodeFree\",
\"InodeUsedPercent\":\"$report_InodeUsedPercent\",
\"IP\":\"$report_IP\",
\"MAC\":\"$report_MAC\",
\"Gateway\":\"$report_Gateway\",
\"DNS\":\"$report_DNS\",
\"Listen\":\"$report_Listen\",
\"Selinux\":\"$report_Selinux\",
\"Firewall\":\"$report_Firewall\",
\"USERs\":\"$report_USERs\",
\"USEREmptyPassword\":\"$report_USEREmptyPassword\",
\"USERTheSameUID\":\"$report_USERTheSameUID\",
\"PasswordExpiry\":\"$report_PasswordExpiry\",
\"RootUser\":\"$report_RootUser\",
\"Sudoers\":\"$report_Sudoers\",
\"SSHAuthorized\":\"$report_SSHAuthorized\",
\"SSHDProtocolVersion\":\"$report_SSHDProtocolVersion\",
\"SSHDPermitRootLogin\":\"$report_SSHDPermitRootLogin\",
\"DefunctProsess\":\"$report_DefunctProsess\",
\"SelfInitiatedService\":\"$report_SelfInitiatedService\",
\"SelfInitiatedProgram\":\"$report_SelfInitiatedProgram\",
\"RuningService\":\"$report_RuningService\",
\"Crontab\":\"$report_Crontab\",
\"Syslog\":\"$report_Syslog\",
\"SNMP\":\"$report_SNMP\",
\"NTP\":\"$report_NTP\",
\"JDK\":\"$report_JDK\"
}"
#echo "$json" 
curl -l -H "Content-type: application/json" -X POST -d "$json" "$uploadHostDailyCheckReportApi" 2>/dev/null
}

function getchage_file_24h()
{
    echo ""
    echo ""
    echo "$(t "############################ 文件检查 #############################" "############################ File Check #############################")"
    check20=$(find / -name '*.sh' -mtime -1)
    check21=$(find / -name '*.asp' -mtime -1)
    check22=$(find / -name '*.php' -mtime -1)
    check23=$(find / -name '*.aspx' -mtime -1)
    check24=$(find / -name '*.jsp' -mtime -1)
    check25=$(find / -name '*.html' -mtime -1)
    check26=$(find / -name '*.htm' -mtime -1)

    # check9=$(find / -name core -exec ls -l {} \;)

    check10=$(cat /etc/crontab)

    check12=$(ls -alt /usr/bin | head -10)

    cat <<EOF
$(t "############################查看所有被修改过的文件返回最近24小时内的############################" "############################Files modified in the last 24 hours############################")
${check20}
${check21}
${check22}
${check23}
${check24}
${check25}
${check26}


$(t "############################检查定时文件的完整性############################" "############################Check crontab file integrity############################")
${check10}


$(t "############################查看系统命令是否被替换############################" "############################Check whether system commands were replaced############################")
${check12}

EOF
}

function check(){
    version
    getSystemStatus
    getCpuStatus
    getMemStatus
    getDiskStatus
    getNetworkStatus
    getListenStatus
    getProcessStatus
    getServiceStatus
    getAutoStartStatus
    getLoginStatus
    getCronStatus
    getUserStatus
    getPasswordStatus
    getSudoersStatus
    getJDKStatus
    getFirewallStatus
    getSSHStatus
    getSyslogStatus
    getSNMPStatus
    getNTPStatus
    getInstalledStatus
    getchage_file_24h
}


# 执行检查并保存检查结果
# check > $RESULTFILE
check | tee $RESULTFILE
echo "$(t "检查结果存放在：$RESULTFILE " "Check results saved to: $RESULTFILE ")"

# 检查结果通过邮件发送
# echo -e "`date "+%Y-%m-%d %H:%M:%S"` 云服务器平台巡检报告"  | mail -a $RESULTFILE -s "云服务器巡检报告" sityliu@163.com

