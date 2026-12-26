#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2026-03-28 20:47:01
# @version     : bash
# @Update time :
# @Description : 用于管理 auto_scripts_tools 文件的程序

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



usage() {
    cat <<EOF
$(t "用法：" "Usage:")
  $(basename "$0") $(t "[选项] <文件名>" "[options] <filename>")

$(t "选项：" "Options:")
  $(t "-c <文件名>    创建新文件并写入文件头(支持 .sh / .py)" "-c <filename>  Create a new file with a header (.sh / .py)")
  $(t "-u <文件名>    更新文件头中的 @Update time 为当前时间" "-u <filename>  Update the @Update time field in the file header to now")
  $(t "-d <描述>      创建时附加 @Description 内容(配合 -c 使用)" "-d <desc>      Attach @Description when creating (use with -c)")
  $(t "-h             显示帮助信息" "-h             Show help")

$(t "示例：" "Examples:")
  $(basename "$0") -c hello.sh                 # $(t "创建 shell 脚本" "create a shell script")
  $(basename "$0") -c hello.py                 # $(t "创建 python 脚本" "create a python script")
  $(basename "$0") -c hello.py -d "主程序"      # $(t "创建时附加描述" "create with description")
  $(basename "$0") -u hello.py                 # $(t "更新 Update time" "update Update time")
EOF
    exit 0
}

now() {
    date "+%Y-%m-%d %H:%M:%S"
}

write_sh_header() {
    local file="$1"
    local desc="$2"
    cat > "$file" <<EOF
#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : $(now)
# @version     : bash
# @Update time :
# @Description : ${desc}
EOF
}

write_py_header() {
    local file="$1"
    local desc="$2"
    cat > "$file" <<EOF
#!/usr/bin/env python
# -*-coding:utf-8 -*-

'''
# @Author      ：幸运锦鲤
# @Time        : $(now)
# @version     : python3
# @Update time :
# @Description : ${desc}
'''
EOF
}

create_file() {
    local file="$1"
    local desc="$2"
    local ext="${file##*.}"

    # 文件已存在则询问是否覆盖
    if [[ -e "$file" ]]; then
        read -r -p "$(t "文件 '$file' 已存在，是否覆盖？[y/N] " "File '$file' already exists, overwrite? [y/N] ")" confirm
        [[ "$confirm" =~ ^[Yy]$ ]] || { echo "$(t "已取消。" "Cancelled.")"; exit 0; }
    fi

    case "$ext" in
        sh)
            write_sh_header "$file" "$desc"
            chmod +x "$file"
            echo "$(t "已创建 Shell 脚本：$file" "Shell script created: $file")"
            ;;
        py)
            write_py_header "$file" "$desc"
            echo "$(t "已创建 Python 脚本：$file" "Python script created: $file")"
            ;;
        *)
            echo "$(t "不支持的文件类型：.$ext(仅支持 .sh / .py)" "Unsupported file type: .$ext (only .sh / .py are supported)")"
            exit 1
            ;;
    esac
}

update_time() {
    local file="$1"

    if [[ ! -f "$file" ]]; then
        echo "$(t "文件不存在：$file" "File not found: $file")"
        exit 1
    fi

    # 判断是否含有 @Update time 字段
    if ! grep -q "@Update time" "$file"; then
        echo "$(t "文件中未找到 '@Update time' 字段：$file" "'@Update time' field not found in file: $file")"
        exit 1
    fi

    local timestamp
    timestamp=$(now)

    # 兼容 macOS (BSD sed) 和 Linux (GNU sed)
    if sed --version 2>/dev/null | grep -q GNU; then
        sed -i "s|# @Update time :.*|# @Update time : ${timestamp}|" "$file"
        # Python 文件头在注释块内，字段前无 #
        sed -i "s|# @Update time :.*|# @Update time : ${timestamp}|" "$file"
    else
        sed -i '' "s|# @Update time :.*|# @Update time : ${timestamp}|" "$file"
    fi

    echo "$(t "已更新 @Update time → ${timestamp}(文件：$file)" "Updated @Update time → ${timestamp} (file: $file)")"
}

ACTION=""
TARGET=""
DESC=""

[[ $# -eq 0 ]] && usage

while getopts ":c:u:d:h" opt; do
    case "$opt" in
        c)
            ACTION="create"
            TARGET="$OPTARG"
            ;;
        u)
            ACTION="update"
            TARGET="$OPTARG"
            ;;
        d)
            DESC="$OPTARG"
            ;;
        h)
            usage
            ;;
        :)
            echo "$(t "选项 -${OPTARG} 需要参数" "Option -${OPTARG} requires an argument")"
            exit 1
            ;;
        \?)
            echo "$(t "未知选项：-${OPTARG}" "Unknown option: -${OPTARG}")"
            usage
            ;;
    esac
done

case "$ACTION" in
    create)
        create_file "$TARGET" "$DESC"
        ;;
    update)
        update_time "$TARGET"
        ;;
    *)
        echo "$(t "请指定操作：-c(创建)或 -u(更新)" "Please specify an action: -c (create) or -u (update)")"
        usage
        ;;
esac
