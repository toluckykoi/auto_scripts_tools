#!/bin/bash

# @Author      ：幸运锦鲤
# @Time        : 2025-09-20 22:55:16
# @version     : bash
# @Update time :
# @Description : gnome 桌面壁纸自动切换(可随机切换和顺序切换，要保证/home/xxx/Pictures/wallpapers/路径下有壁纸图片)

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


WALLPAPER_DIR="$HOME/Pictures/wallpapers/"
STATE_FILE="$HOME/Pictures/wallpapers/.wallpaper_index"

MODE="random"
export DISPLAY=":0"
export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"

if [ ! -d "$WALLPAPER_DIR" ]; then
    echo "$(t "未找到壁纸目录，正在创建: $WALLPAPER_DIR" "Wallpaper directory not found. Creating: $WALLPAPER_DIR")"
    mkdir -p "$WALLPAPER_DIR"
    if [ $? -ne 0 ]; then
        echo "$(t "错误: 无法创建目录 $WALLPAPER_DIR" "Error: Failed to create directory $WALLPAPER_DIR")" >&2
        exit 1
    fi
fi

image_count=$(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.gif" -o -iname "*.bmp" -o -iname "*.webp" \) | wc -l)
if [ "$image_count" -gt 0 ]; then
    echo "$(t "目录中存在 $image_count 个图片文件" "$image_count image files found in directory")"
else
    echo "$(t "错误: 目录 $WALLPAPER_DIR 中没有找到图片文件" "Error: No image files found in $WALLPAPER_DIR")"
    exit 1
fi

if [[ "$1" == "--sequential" || "$1" == "-s" ]]; then
    MODE="sequential"
elif [[ "$1" == "--random" || "$1" == "-r" ]]; then
    MODE="random"
else
    echo "$(t "未传入模式参数，使用默认模式: 随机模式" "No mode specified, using default: random mode")"
    MODE="random"
fi

IMAGE_LIST=($(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.bmp" -o -iname "*.gif" \) | sort))
TOTAL_IMAGES=${#IMAGE_LIST[@]}

if [ $TOTAL_IMAGES -eq 0 ]; then
    echo "$(t "错误: $WALLPAPER_DIR 中没有找到图片" "Error: No images found in $WALLPAPER_DIR")" >&2
    exit 1
fi

# Select wallpaper based on mode
if [ "$MODE" = "sequential" ]; then
    # Read last index from state file, default to -1
    if [ -f "$STATE_FILE" ]; then
        LAST_INDEX=$(cat "$STATE_FILE")
        # Validate index
        if ! [[ "$LAST_INDEX" =~ ^[0-9]+$ ]] || [ "$LAST_INDEX" -ge "$TOTAL_IMAGES" ]; then
            LAST_INDEX=-1
        fi
    else
        LAST_INDEX=-1
    fi

    NEXT_INDEX=$(( (LAST_INDEX + 1) % TOTAL_IMAGES ))
    SELECTED_WALLPAPER="${IMAGE_LIST[$NEXT_INDEX]}"
    echo "$NEXT_INDEX" > "$STATE_FILE"

else
    SELECTED_WALLPAPER=$(printf '%s\n' "${IMAGE_LIST[@]}" | shuf -n 1)
fi

COLOR_SCHEME=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)

if [ -z "$COLOR_SCHEME" ]; then
    COLOR_SCHEME="'default'"
fi

if [ "$COLOR_SCHEME" = "'prefer-dark'" ]; then
    gsettings set org.gnome.desktop.background picture-uri-dark "file://$SELECTED_WALLPAPER"
    echo "$(t "深色模式壁纸已设置为: $SELECTED_WALLPAPER" "Dark mode wallpaper set to: $SELECTED_WALLPAPER")"
else
    gsettings set org.gnome.desktop.background picture-uri "file://$SELECTED_WALLPAPER"
    echo "$(t "浅色模式壁纸已设置为: $SELECTED_WALLPAPER" "Light mode wallpaper set to: $SELECTED_WALLPAPER")"
fi
