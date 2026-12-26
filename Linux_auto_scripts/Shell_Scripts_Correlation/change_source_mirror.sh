#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-09-10 18:03:50
# @version     : bash
# @Update time :
# @Description : 更换系统源镜像（国内加速）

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

# echo "子脚本接收到的参数个数: $#"
# echo "子脚本第一个参数: $1"
# echo "子脚本第二个参数: $2"
# echo "子脚本所有参数: $*"

ID=$(cat /etc/os-release | grep "^ID=" | awk -F '=' '{print $2}')
VERSION_ID=$(cat /etc/os-release | grep "^VERSION_ID=" | awk -F '=' '{print $2}' | awk -F '"' '{print $2}')
DIR_PATH=$(dirname "$(dirname "$(cd "$(dirname "$0")" && pwd)")")

case "$ID" in
    ubuntu|debian|fedora|centos)
        echo "$(t "当前系统 ($ID) 受支持。" "Current system ($ID) is supported.")"
        ;;
    *)
        echo "$(t "错误：暂不支持的系统类型 '$ID'。仅支持 Ubuntu、Debian、Fedora 或 CentOS。" "Error: unsupported system type '$ID'. Only Ubuntu, Debian, Fedora or CentOS are supported.")"
        exit 1
        ;;
esac

ARCH=$(uname -m)
if [[ $ARCH == "x86_64" ]] || [[ $ARCH == "i386" ]] || [[ $ARCH == "i686" ]]; then
    SYSTEM_ARCH="x86"
elif [[ $ARCH == "aarch64" ]] || [[ $ARCH == "arm"* ]]; then
    SYSTEM_ARCH="ARM"
else
    echo "$(t "未知架构: $ARCH" "Unknown architecture: $ARCH")"
    exit 1
fi

if command -v apt >/dev/null 2>&1; then
    software_manager=apt
elif command -v yum >/dev/null 2>&1; then
    software_manager=yum
else
    echo "$(t "未检测到apt, yum或dnf软件包安装工具" "No package manager found (apt, yum or dnf)")"
    exit 1
fi

if [ $# == 0 ]; then
    server_region="china"
    printf "%-65s %s\n" \
    "$(t "大学软件镜像站:" "University mirrors:")" "$(t "企业软件镜像站:" "Company mirrors:")" \
    "$(t "1.清华大学镜像站: https://mirrors.tuna.tsinghua.edu.cn" "1. Tsinghua University: https://mirrors.tuna.tsinghua.edu.cn")" "$(t "6.阿里云镜像站: https://mirrors.aliyun.com" "6. Alibaba Cloud: https://mirrors.aliyun.com")" \
    "$(t "2.中科大学镜像站: https://mirrors.ustc.edu.cn" "2. USTC: https://mirrors.ustc.edu.cn")" "$(t "7.腾讯云镜像站: https://mirrors.tencent.com" "7. Tencent Cloud: https://mirrors.tencent.com")" \
    "$(t "3.南京大学镜像站: https://mirror.nju.edu.cn" "3. Nanjing University: https://mirror.nju.edu.cn")" "$(t "8.华为云镜像站: https://mirrors.huaweicloud.com" "8. Huawei Cloud: https://mirrors.huaweicloud.com")" \
    "$(t "4.北京大学镜像站: https://mirrors.pku.edu.cn" "4. Peking University: https://mirrors.pku.edu.cn")" "$(t "9.网易云镜像站: https://mirrors.163.com" "9. NetEase Cloud: https://mirrors.163.com")" \
    "$(t "5.浙江大学镜像站: https://mirrors.zju.edu.cn" "5. Zhejiang University: https://mirrors.zju.edu.cn")"  "$(t "10.移动云镜像站: https://mirrors.cmecloud.cn" "10. China Mobile Cloud: https://mirrors.cmecloud.cn")" \
    "$(t "系统官方镜像站:" "Official mirrors:")" \  \
    "$(t "a.Ubuntu官方: http://archive.ubuntu.com" "a. Ubuntu official: http://archive.ubuntu.com")" \  \
    "$(t "b.Debian官方: http://deb.debian.org" "b. Debian official: http://deb.debian.org")" \  \
    "$(t "c.Fedora官方: https://mirrors.fedoraproject.org" "c. Fedora official: https://mirrors.fedoraproject.org")"

    read -ep "$(t "即将更新系统软件源，请选择合适的加速源地址：" "The system software sources are about to be updated; please choose a mirror:" )" choice
    case $choice in
        1) MIRROR_URL="https://mirrors.tuna.tsinghua.edu.cn";;
        2) MIRROR_URL="https://mirrors.ustc.edu.cn";;
        3) MIRROR_URL="https://mirror.nju.edu.cn";;
        4) MIRROR_URL="https://mirrors.pku.edu.cn";;
        5) MIRROR_URL="https://mirrors.zju.edu.cn";;
        6) MIRROR_URL="https://mirrors.aliyun.com";;
        7) MIRROR_URL="https://mirrors.tencent.com";;
        8) MIRROR_URL="https://mirrors.huaweicloud.com";;
        9) MIRROR_URL="https://mirrors.163.com";;
        10) MIRROR_URL="https://mirrors.cmecloud.cn";;
        a) MIRROR_URL="http://archive.ubuntu.com";;
        b) MIRROR_URL="http://deb.debian.org";;
        c) MIRROR_URL="https://mirrors.fedoraproject.org";;
        *)
        
        echo -e "$(t "未选择有效的软件源，默认更换为华为源." "No valid mirror selected, defaulting to Huawei Cloud.")"
        MIRROR_URL="https://mirrors.huaweicloud.com"
        ;;
    esac

    echo "$(t "已选择镜像源: $MIRROR_URL" "Selected mirror: $MIRROR_URL")"
else
    server_region=$1
    MIRROR_URL="https://mirrors.huaweicloud.com"
fi


if [ "$server_region" == "china" ]; then
    echo ""
    echo "$(t "在国内环境，需要更换镜像源！" "In a China network environment, mirror sources need to be changed!")"

    echo "$(t "####################更换国内源镜像####################" "####################Change to China Mirrors####################")"
    if [ "$software_manager" == "apt" ] && [ "$ID" == "ubuntu" ]; then
        if [ "$VERSION_ID" == "16.04" ]; then
            echo "ubuntu 16.04"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            if [ "$SYSTEM_ARCH" = "x86" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu/ubuntu16_sources.list /etc/apt/sources.list
            elif [ "$SYSTEM_ARCH" = "ARM" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu-ports/ubuntu16_sources.list /etc/apt/sources.list
            fi
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/ubuntu[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(ubuntu|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"
        
        elif [ "$VERSION_ID" == "18.04" ]; then
            echo "ubuntu 18.04"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            if [ "$SYSTEM_ARCH" = "x86" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu/ubuntu18_sources.list /etc/apt/sources.list
            elif [ "$SYSTEM_ARCH" = "ARM" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu-ports/ubuntu18_sources.list /etc/apt/sources.list
            fi
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/ubuntu[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(ubuntu|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        elif [ "$VERSION_ID" == "20.04" ]; then
            echo "ubuntu 20.04"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            if [ "$SYSTEM_ARCH" = "x86" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu/ubuntu20_sources.list /etc/apt/sources.list
            elif [ "$SYSTEM_ARCH" = "ARM" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu-ports/ubuntu20_sources.list /etc/apt/sources.list
            fi
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/ubuntu[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(ubuntu|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        elif [ "$VERSION_ID" == "22.04" ]; then
            echo "ubuntu 22.04"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            if [ "$SYSTEM_ARCH" = "x86" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu/ubuntu22_sources.list /etc/apt/sources.list
            elif [ "$SYSTEM_ARCH" = "ARM" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu-ports/ubuntu22_sources.list /etc/apt/sources.list
            fi
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/ubuntu[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(ubuntu|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        elif [ "$VERSION_ID" == "24.04" ]; then
            echo "ubuntu 24.04"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            if [ "$SYSTEM_ARCH" = "x86" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu/ubuntu24_sources.list /etc/apt/sources.list
            elif [ "$SYSTEM_ARCH" = "ARM" ]; then
                sudo cp $DIR_PATH/ConfigFiles/linux/ubuntu-ports/ubuntu24_sources.list /etc/apt/sources.list
            fi
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/ubuntu[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(ubuntu|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        else
            echo "$(t "版本不支持" "Unsupported version")"
            exit 1
        fi

    elif [ "$software_manager" == "apt" ] && [ "$ID" == "debian" ]; then
        if [ "$VERSION_ID" == "10" ]; then
            echo "debian 10"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            sudo cp $DIR_PATH/ConfigFiles/linux/debian/debian10_sources.list /etc/apt/sources.list
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/debian[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(debian|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        elif [ "$VERSION_ID" == "11" ]; then
            echo "debian 11"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            sudo cp $DIR_PATH/ConfigFiles/linux/debian/debian11_sources.list /etc/apt/sources.list
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/debian[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(debian|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        elif [ "$VERSION_ID" == "12" ]; then
            echo "debian 12"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            sudo cp $DIR_PATH/ConfigFiles/linux/debian/debian12_sources.list /etc/apt/sources.list
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/debian[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(debian|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"
        
        elif [ "$VERSION_ID" == "13" ]; then
            echo "debian 13"
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
            sudo cp $DIR_PATH/ConfigFiles/linux/debian/debian13_sources.list /etc/apt/sources.list
            sudo sed -i "/^[^#]/ s|https\?://[^/]*\(/debian[-/][^ ]*\)|$MIRROR_URL\1|g" "/etc/apt/sources.list"
            grep -v "^#" "/etc/apt/sources.list" | grep -E "(debian|security)"
            echo ""
            sudo apt update
            echo "$(t "已更换镜像源" "Mirror sources updated")"

        else
            echo "$(t "版本不支持" "Unsupported version")"
            exit 1
        fi

    elif [ "$software_manager" == "yum" ] && [ $ID == "centos" ]; then
        if [ "$VERSION_ID" == "7" ]; then
            echo "centos 7"
            sudo cp -a /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak
            sudo cp $DIR_PATH/ConfigFiles/linux/centos/huawei-CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo
            sudo yum clean all
            sudo yum makecache
            echo "$(t "已更换镜像源" "Mirror sources updated")"
        
        else
            echo "$(t "版本不支持" "Unsupported version")"
            exit 1
        fi

    elif [ "$software_manager" == "yum" ] && [ $ID == "fedora" ]; then
        echo "fedora"
        sudo cp -a /etc/yum.repos.d/fedora-updates.repo /etc/yum.repos.d/fedora-updates.repo.bak
        sudo cp -a /etc/yum.repos.d/fedora.repo /etc/yum.repos.d/fedora.repo.bak

        sudo cp $DIR_PATH/ConfigFiles/linux/fedora/fedora-updates.repo /etc/yum.repos.d/fedora-updates.repo
        sudo cp $DIR_PATH/ConfigFiles/linux/fedora/fedora.repo /etc/yum.repos.d/fedora.repo
        sudo sed -i "s|^\(baseurl=\s*\)https\?://[^/]*\(/fedora/[^\s]*\)|\1$MIRROR_URL\2|g" /etc/yum.repos.d/fedora-updates.repo
        sudo sed -i "s|^\(baseurl=\s*\)https\?://[^/]*\(/fedora/[^\s]*\)|\1$MIRROR_URL\2|g" /etc/yum.repos.d/fedora.repo
        grep -E "^\s*baseurl=.*fedora" /etc/yum.repos.d/fedora-updates.repo
        echo ""
        grep -E "^\s*baseurl=.*fedora" /etc/yum.repos.d/fedora.repo
        echo ""
        sudo yum clean all
        sudo dnf makecache
        echo "$(t "已更换镜像源" "Mirror sources updated")"

    else
        echo "$(t "版本不支持！！！" "Unsupported version!!!")"
        echo "$(t "当前系统: $ID $VERSION_ID $software_manager" "Current system: $ID $VERSION_ID $software_manager")"
    fi
else
    echo "$(t "国外环境，无需配置镜像源！" "Non-China environment, no mirror configuration needed!")"
fi
