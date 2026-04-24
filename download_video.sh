#!/bin/bash

# YouTube视频下载脚本
# 用法: ./download_video.sh <YouTube_URL>

set -e

# 检查参数
if [ $# -eq 0 ]; then
    echo "错误: 请提供YouTube视频URL"
    echo "用法: $0 <YouTube_URL>"
    exit 1
fi

URL="$1"

# 检查yt-dlp是否安装
if ! command -v yt-dlp &> /dev/null; then
    echo "错误: yt-dlp未安装"
    echo "请安装yt-dlp: pip install yt-dlp"
    exit 1
fi

# 检查Node.js是否安装（用于JavaScript运行时）
if ! command -v node &> /dev/null; then
    echo "警告: Node.js未安装，某些格式可能无法下载"
    echo "建议安装Node.js以获得最佳效果"
fi

# 检查ffprobe是否安装（用于视频信息检查）
if ! command -v ffprobe &> /dev/null; then
    echo "警告: ffprobe未安装，无法检查视频信息"
fi

echo "开始下载: $URL"
echo "========================================"

# 下载视频
# 使用Chrome cookies，Node.js JavaScript运行时，远程组件
# 选择最佳MP4格式
yt-dlp \
    --cookies-from-browser chrome \
    --js-runtimes node \
    --remote-components ejs:github \
    -f "bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best" \
    --merge-output-format mp4 \
    --no-playlist \
    --force-overwrites \
    "$URL"

echo "========================================"
echo "下载完成!"

# 如果ffprobe可用，显示视频信息
if command -v ffprobe &> /dev/null; then
    echo ""
    echo "视频信息:"

    # 获取最新下载的文件
    latest_file=$(ls -t *.mp4 2>/dev/null | head -1)

    if [ -n "$latest_file" ]; then
        echo "文件名: $latest_file"
        echo "文件大小: $(du -h "$latest_file" | cut -f1)"

        # 获取视频分辨率
        resolution=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 "$latest_file" 2>/dev/null || echo "未知")
        echo "分辨率: $resolution"

        # 获取视频编码
        codec=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=noprint_wrappers=1 "$latest_file" 2>/dev/null | cut -d= -f2 || echo "未知")
        echo "视频编码: $codec"
    fi
fi