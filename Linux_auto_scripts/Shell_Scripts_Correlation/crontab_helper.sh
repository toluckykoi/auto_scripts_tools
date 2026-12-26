#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-06-02 00:09:34
# @version     : bash
# @Update time :
# @Description : 用于简化crontab任务的配置, 支持添加、查看和删除定时任务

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


RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}$(t "=== Crontab任务管理助手 ===" "=== Crontab Task Manager ===")${NC}"
echo "$(t "1. 添加新定时任务" "1. Add a new cron job")"
echo "$(t "2. 查看现有定时任务" "2. View existing cron jobs")"
echo "$(t "3. 删除定时任务" "3. Delete a cron job")"
echo "$(t "4. 退出" "4. Exit")"
echo "--------------------------------"

# 检查是否已安装crontab
if ! command -v crontab &> /dev/null; then
    echo -e "${RED}$(t "错误：未找到crontab，请先安装cron服务" "Error: crontab not found, please install the cron service first")${NC}"
    exit 1
fi

# 函数：解释cron时间表达式
explain_cron() {
    local minute=$1 hour=$2 day=$3 month=$4 weekday=$5
    local explanation=""
    local explanation_en=""

    # 解释月份
    if [[ $month != "*" ]]; then
        explanation+="在${month}月"
        explanation_en+=" in month ${month}"
    fi

    # 解释日期
    if [[ $day == "*" ]]; then
        if [[ $month != "*" ]]; then
            explanation+="的"
        fi
        explanation+="每天"
        explanation_en+=" every day"
    elif [[ $day =~ ^[0-9,-]+$ ]]; then
        if [[ $month != "*" ]]; then
            explanation+="的"
        fi
        explanation+="${day}号"
        explanation_en+=" on day ${day}"
    fi

    # 解释星期
    if [[ $weekday != "*" ]]; then
        explanation+="的星期${weekday//0/日}"
        explanation_en+=" on weekday ${weekday//0/Sun}"
    fi

    # 解释小时
    if [[ $hour == "*" ]]; then
        explanation+="的每小时"
        explanation_en+=" every hour"
    elif [[ $hour == */?* ]]; then
        interval=${hour#*/}
        explanation+="的每${interval}小时"
        explanation_en+=" every ${interval} hours"
    elif [[ $hour =~ ^[0-9,-]+$ ]]; then
        explanation+="的${hour}点"
        explanation_en+=" at hour ${hour}"
    fi

    # 解释分钟
    if [[ $minute == "*" ]]; then
        explanation+="的每分钟"
        explanation_en+=" every minute"
    elif [[ $minute == */?* ]]; then
        interval=${minute#*/}
        explanation+="的每${interval}分钟"
        explanation_en+=" every ${interval} minutes"
    elif [[ $minute =~ ^[0-9,-]+$ ]]; then
        explanation+="的第${minute}分钟"
        explanation_en+=" at minute ${minute}"
    fi

    echo -e "${BLUE}$(t "任务说明：${explanation}执行" "Schedule: runs${explanation_en}")${NC}"
}

# 函数：验证数字范围
validate_number() {
    local num=$1
    local min=$2
    local max=$3
    local field=$4

    if [[ $num =~ ^[0-9*/,-]+([ ]*[0-9*/,-]+)*$ ]]; then
        if [[ $num != "*" ]]; then
            IFS=',' read -ra VALUES <<< "$num"
            for val in "${VALUES[@]}"; do
                # 处理范围值
                if [[ $val =~ - ]]; then
                    IFS='-' read -ra RANGE <<< "$val"
                    if [[ ${#RANGE[@]} -ne 2 ]]; then
                        echo -e "${RED}$(t "错误：$field 范围格式不正确" "Error: invalid range format for $field")${NC}"
                        return 1
                    fi
                    for r in "${RANGE[@]}"; do
                        if (( r < min || r > max )); then
                            echo -e "${RED}$(t "错误：$field 必须在 $min 和 $max 之间" "Error: $field must be between $min and $max")${NC}"
                            return 1
                        fi
                    done
                elif [[ $val =~ ^[0-9]+$ ]] && (( val < min || val > max )); then
                    echo -e "${RED}$(t "错误：$field 必须在 $min 和 $max 之间" "Error: $field must be between $min and $max")${NC}"
                    return 1
                fi
            done
        fi
        return 0
    else
        echo -e "${RED}$(t "错误：$field 格式不合法，仅允许数字、*, /、, 和 - 符号" "Error: invalid format for $field; only digits, *, /, , and - are allowed")${NC}"
        return 1
    fi
}

# 函数：获取用户输入并验证
get_cron_field() {
    local prompt=$1
    local default=$2
    local min=$3
    local max=$4
    local field=$5
    
    while true; do
        read -ep "$prompt $(t "(默认: $default)" "(default: $default)"): " input
        input=${input:-$default}
        
        if validate_number "$input" "$min" "$max" "$field"; then
            echo "$input"
            break
        fi
    done
}

# 函数：添加定时任务
add_cron_job() {
    echo -e "\n${GREEN}$(t "=== 添加新定时任务 ===" "=== Add New Cron Job ===")${NC}"
    
    minute=$(get_cron_field "$(t "请输入分钟 (0-59)" "Enter minute (0-59)")" "*" 0 59 "$(t "分钟" "minute")")
    hour=$(get_cron_field "$(t "请输入小时 (0-23)" "Enter hour (0-23)")" "*" 0 23 "$(t "小时" "hour")")
    day=$(get_cron_field "$(t "请输入日期 (1-31)" "Enter day (1-31)")" "*" 1 31 "$(t "日期" "day")")
    month=$(get_cron_field "$(t "请输入月份 (1-12)" "Enter month (1-12)")" "*" 1 12 "$(t "月份" "month")")
    weekday=$(get_cron_field "$(t "请输入星期 (0-6, 0=星期日)" "Enter weekday (0-6, 0=Sunday)")" "*" 0 6 "$(t "星期" "weekday")")

    # 获取要执行的命令
    while true; do
        read -ep "$(t "请输入要执行的命令: " "Enter the command to run: ")" command
        if [ -z "$command" ]; then
            echo -e "${RED}$(t "错误：命令不能为空" "Error: command cannot be empty")${NC}"
        else
            break
        fi
    done

    # 显示配置摘要
    echo -e "\n${YELLOW}$(t "=== 配置摘要 ===" "=== Configuration Summary ===")${NC}"
    echo "$(t "时间表达式: $minute $hour $day $month $weekday" "Time expression: $minute $hour $day $month $weekday")"
    echo "$(t "执行的命令: $command" "Command: $command")"
    echo -e "$(t "完整的crontab条目: " "Full crontab entry: ")${GREEN}$minute $hour $day $month $weekday $command${NC}"

    # 解释任务执行时间
    explain_cron "$minute" "$hour" "$day" "$month" "$weekday"

    # 确认是否添加
    while true; do
        read -ep "$(t "是否要添加此定时任务? [y/n]: " "Add this cron job? [y/n]: ")" yn
        case $yn in
            [Yy]* )
                # 添加到当前用户的crontab
                (crontab -l 2>/dev/null; echo "$minute $hour $day $month $weekday $command") | crontab -
                if [ $? -eq 0 ]; then
                    echo -e "${GREEN}$(t "定时任务已成功添加!" "Cron job added successfully!")${NC}"
                else
                    echo -e "${RED}$(t "错误：添加定时任务失败" "Error: failed to add cron job")${NC}"
                fi
                return
                ;;
            [Nn]* )
                echo "$(t "已取消添加定时任务" "Add cron job cancelled")"
                return
                ;;
            * )
                echo "$(t "请输入 y 或 n" "Please enter y or n")"
                ;;
        esac
    done
}

# 函数：查看定时任务
view_cron_jobs() {
    echo -e "\n${GREEN}$(t "=== 当前用户的定时任务 ===" "=== Current User Cron Jobs ===")${NC}"
    local jobs=$(crontab -l 2>/dev/null)
    
    if [ -z "$jobs" ]; then
        echo -e "${YELLOW}$(t "当前没有设置任何定时任务" "No cron jobs configured")${NC}"
    else
        local count=1
        while IFS= read -r line; do
            if [[ "$line" =~ ^# ]]; then
                continue
            fi
            if [[ -n "$line" ]]; then
                echo -e "${BLUE}[$count] ${line}${NC}"
                ((count++))
            fi
        done <<< "$jobs"
    fi
}

# 函数：删除定时任务
delete_cron_job() {
    view_cron_jobs
    
    local jobs=$(crontab -l 2>/dev/null | grep -v '^#')
    if [ -z "$jobs" ]; then
        echo -e "${YELLOW}$(t "没有可删除的定时任务" "No cron jobs to delete")${NC}"
        return
    fi
    
    while true; do
        read -ep "$(t "请输入要删除的任务编号(输入q退出): " "Enter the job number to delete (q to quit): ")" num
        if [[ "$num" == "q" ]]; then
            return
        fi
        
        if [[ "$num" =~ ^[0-9]+$ ]]; then
            local total=$(echo "$jobs" | wc -l)
            if (( num >= 1 && num <= total )); then
                # 删除指定行
                crontab -l | grep -v '^#' | sed "${num}d" | crontab -
                echo -e "${GREEN}$(t "定时任务已成功删除!" "Cron job deleted successfully!")${NC}"
                return
            else
                echo -e "${RED}$(t "错误：无效的任务编号" "Error: invalid job number")${NC}"
            fi
        else
            echo -e "${RED}$(t "错误：请输入有效的数字" "Error: please enter a valid number")${NC}"
        fi
    done
}


# 主菜单
read -ep "$(t "请选择操作[1-4]: " "Select an option [1-4]: ")" choice
case $choice in
    1) add_cron_job ;;
    2) view_cron_jobs ;;
    3) delete_cron_job ;;
    4) exit 0 ;;
    *) echo -e "${RED}$(t "错误：无效的选择" "Error: invalid choice")${NC}" ;;
esac

