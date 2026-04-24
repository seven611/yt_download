#!/bin/bash

# YouTube视频下载工具
# 支持多种质量选项和功能

set -e

# 默认设置
QUALITY="best"  # best, 1080p, 720p, 480p, 360p
OUTPUT_DIR="."
COOKIES_SOURCE="chrome"
USE_JS_RUNTIME=true
USE_REMOTE_COMPONENTS=true
SHOW_INFO=true

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_error() { echo -e "${RED}[错误]${NC} $1"; }
print_success() { echo -e "${GREEN}[成功]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[警告]${NC} $1"; }
print_info() { echo -e "${BLUE}[信息]${NC} $1"; }

# 显示帮助信息
show_help() {
    cat << EOF
YouTube视频下载工具

用法: $0 [选项] <YouTube_URL>

选项:
  -h, --help          显示此帮助信息
  -q, --quality QUALITY  视频质量 (best, 1080p, 720p, 480p, 360p, 240p, 144p)
                        默认: best
  -o, --output DIR    输出目录 (默认: 当前目录)
  -c, --cookies SOURCE cookie来源 (chrome, firefox, none)
                        默认: chrome
  --no-js             禁用JavaScript运行时
  --no-remote         禁用远程组件
  --no-info           不显示视频信息
  --list-formats      列出可用格式但不下载

示例:
  $0 https://www.youtube.com/watch?v=example
  $0 -q 1080p -o ./videos https://www.youtube.com/shorts/example
  $0 --list-formats https://www.youtube.com/watch?v=example
EOF
}

# 解析命令行参数
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -q|--quality)
                QUALITY="$2"
                shift 2
                ;;
            -o|--output)
                OUTPUT_DIR="$2"
                shift 2
                ;;
            -c|--cookies)
                COOKIES_SOURCE="$2"
                shift 2
                ;;
            --no-js)
                USE_JS_RUNTIME=false
                shift
                ;;
            --no-remote)
                USE_REMOTE_COMPONENTS=false
                shift
                ;;
            --no-info)
                SHOW_INFO=false
                shift
                ;;
            --list-formats)
                LIST_FORMATS=true
                shift
                ;;
            -*)
                print_error "未知选项: $1"
                show_help
                exit 1
                ;;
            *)
                if [[ -z "$URL" ]]; then
                    URL="$1"
                else
                    print_error "多余的参数: $1"
                    show_help
                    exit 1
                fi
                shift
                ;;
        esac
    done

    # 检查URL
    if [[ -z "$URL" ]] && [[ -z "$LIST_FORMATS" ]]; then
        print_error "请提供YouTube视频URL"
        show_help
        exit 1
    fi

    # 检查输出目录
    if [[ ! -d "$OUTPUT_DIR" ]]; then
        mkdir -p "$OUTPUT_DIR"
        print_info "创建输出目录: $OUTPUT_DIR"
    fi
}

# 检查依赖
check_dependencies() {
    local missing_deps=()

    # 检查yt-dlp
    if ! command -v yt-dlp &> /dev/null; then
        missing_deps+=("yt-dlp")
    fi

    # 检查Node.js（如果需要）
    if [[ "$USE_JS_RUNTIME" = true ]] && ! command -v node &> /dev/null; then
        print_warning "Node.js未安装，JavaScript运行时将被禁用"
        USE_JS_RUNTIME=false
    fi

    # 检查ffprobe（如果需要显示信息）
    if [[ "$SHOW_INFO" = true ]] && ! command -v ffprobe &> /dev/null; then
        print_warning "ffprobe未安装，无法显示视频详细信息"
        SHOW_INFO=false
    fi

    # 如果有缺失的依赖
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        print_error "缺少以下依赖:"
        for dep in "${missing_deps[@]}"; do
            echo "  - $dep"
        done
        echo ""
        echo "安装方法:"
        echo "  yt-dlp: pip install yt-dlp"
        echo "  Node.js: https://nodejs.org/"
        echo "  ffprobe: 安装FFmpeg (brew install ffmpeg 或 apt install ffmpeg)"
        exit 1
    fi
}

# 根据质量选择格式
get_format_selector() {
    case "$QUALITY" in
        best)
            echo "bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        1080p)
            echo "bestvideo[height<=1080][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        720p)
            echo "bestvideo[height<=720][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        480p)
            echo "bestvideo[height<=480][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        360p)
            echo "bestvideo[height<=360][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        240p)
            echo "bestvideo[height<=240][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        144p)
            echo "bestvideo[height<=144][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
        *)
            print_warning "未知的质量选项: $QUALITY，使用默认(best)"
            echo "bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best"
            ;;
    esac
}

# 构建yt-dlp命令
build_ytdlp_command() {
    local cmd="yt-dlp"

    # 添加cookies选项
    if [[ "$COOKIES_SOURCE" != "none" ]]; then
        cmd="$cmd --cookies-from-browser $COOKIES_SOURCE"
    fi

    # 添加JavaScript运行时
    if [[ "$USE_JS_RUNTIME" = true ]]; then
        cmd="$cmd --js-runtimes node"
    fi

    # 添加远程组件
    if [[ "$USE_REMOTE_COMPONENTS" = true ]]; then
        cmd="$cmd --remote-components ejs:github"
    fi

    # 添加格式选择器
    cmd="$cmd -f \"$(get_format_selector)\""

    # 添加其他选项
    cmd="$cmd --merge-output-format mp4"
    cmd="$cmd --no-playlist"
    cmd="$cmd --force-overwrites"

    # 添加输出目录
    cmd="$cmd -o \"$OUTPUT_DIR/%(title)s [%(id)s].%(ext)s\""

    # 添加URL
    cmd="$cmd \"$URL\""

    echo "$cmd"
}

# 列出可用格式
list_formats() {
    print_info "正在获取可用格式..."

    local cmd="yt-dlp"

    # 添加cookies选项
    if [[ "$COOKIES_SOURCE" != "none" ]]; then
        cmd="$cmd --cookies-from-browser $COOKIES_SOURCE"
    fi

    # 添加JavaScript运行时
    if [[ "$USE_JS_RUNTIME" = true ]]; then
        cmd="$cmd --js-runtimes node"
    fi

    # 添加远程组件
    if [[ "$USE_REMOTE_COMPONENTS" = true ]]; then
        cmd="$cmd --remote-components ejs:github"
    fi

    # 添加列表格式选项
    cmd="$cmd --list-formats"

    # 添加URL
    cmd="$cmd \"$URL\""

    eval "$cmd"
}

# 显示视频信息
show_video_info() {
    local latest_file=$(ls -t "$OUTPUT_DIR"/*.mp4 2>/dev/null | head -1)

    if [[ -n "$latest_file" ]]; then
        echo ""
        print_success "下载完成!"
        echo "========================================"
        echo "文件名: $(basename "$latest_file")"
        echo "文件路径: $latest_file"
        echo "文件大小: $(du -h "$latest_file" | cut -f1)"

        if [[ "$SHOW_INFO" = true ]]; then
            # 获取视频信息
            local resolution=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 "$latest_file" 2>/dev/null || echo "未知")
            local codec=$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=noprint_wrappers=1 "$latest_file" 2>/dev/null | cut -d= -f2 || echo "未知")
            local duration=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1 "$latest_file" 2>/dev/null | cut -d= -f2 || echo "未知")

            if [[ "$duration" != "未知" ]]; then
                duration=$(printf "%.0f" "$duration")
                local minutes=$((duration / 60))
                local seconds=$((duration % 60))
                duration="${minutes}分${seconds}秒"
            fi

            echo "分辨率: $resolution"
            echo "视频编码: $codec"
            echo "时长: $duration"
        fi
        echo "========================================"
    fi
}

# 主函数
main() {
    print_info "YouTube视频下载工具"
    echo ""

    # 解析参数
    parse_args "$@"

    # 检查依赖
    check_dependencies

    # 如果是列出格式模式
    if [[ "$LIST_FORMATS" = true ]]; then
        list_formats
        exit 0
    fi

    # 显示下载信息
    print_info "下载设置:"
    echo "  URL: $URL"
    echo "  质量: $QUALITY"
    echo "  输出目录: $OUTPUT_DIR"
    echo "  Cookies来源: $COOKIES_SOURCE"
    echo "  JavaScript运行时: $USE_JS_RUNTIME"
    echo "  远程组件: $USE_REMOTE_COMPONENTS"
    echo ""

    # 构建并执行命令
    local ytdlp_cmd=$(build_ytdlp_command)
    print_info "执行命令:"
    echo "  $ytdlp_cmd"
    echo ""

    # 执行下载
    eval "$ytdlp_cmd"

    # 显示视频信息
    if [[ "$SHOW_INFO" = true ]]; then
        show_video_info
    fi
}

# 运行主函数
main "$@"