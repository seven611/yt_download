#!/usr/bin/env python3
"""
YouTube视频下载工具 - Python版本
支持多种质量选项和功能
"""

import os
import sys
import subprocess
import argparse
import json
from pathlib import Path
from typing import Optional, List, Dict

class YouTubeDownloader:
    """YouTube视频下载器"""

    def __init__(self):
        self.quality_map = {
            'best': 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
            '1080p': 'bestvideo[height<=1080][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
            '720p': 'bestvideo[height<=720][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
            '480p': 'bestvideo[height<=480][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
            '360p': 'bestvideo[height<=360][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
            '240p': 'bestvideo[height<=240][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
            '144p': 'bestvideo[height<=144][ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best',
        }

    def check_dependencies(self) -> bool:
        """检查依赖"""
        dependencies = ['yt-dlp']

        for dep in dependencies:
            try:
                subprocess.run([dep, '--version'], capture_output=True, check=True)
                print(f"✅ {dep} 已安装")
            except (subprocess.CalledProcessError, FileNotFoundError):
                print(f"❌ {dep} 未安装")
                print(f"   安装方法: pip install {dep}")
                return False

        # 检查可选依赖
        try:
            subprocess.run(['node', '--version'], capture_output=True, check=True)
            print("✅ Node.js 已安装")
        except (subprocess.CalledProcessError, FileNotFoundError):
            print("⚠️  Node.js 未安装（某些格式可能需要）")

        try:
            subprocess.run(['ffprobe', '-version'], capture_output=True, check=True)
            print("✅ ffprobe 已安装")
        except (subprocess.CalledProcessError, FileNotFoundError):
            print("⚠️  ffprobe 未安装（无法显示视频信息）")

        return True

    def build_command(self, url: str, args: argparse.Namespace) -> List[str]:
        """构建yt-dlp命令"""
        cmd = ['yt-dlp']

        # cookies选项
        if args.cookies != 'none':
            cmd.extend(['--cookies-from-browser', args.cookies])

        # JavaScript运行时
        if args.js_runtime:
            cmd.extend(['--js-runtimes', 'node'])

        # 远程组件
        if args.remote_components:
            cmd.extend(['--remote-components', 'ejs:github'])

        # 格式选择
        format_selector = self.quality_map.get(args.quality, self.quality_map['best'])
        cmd.extend(['-f', format_selector])

        # 其他选项
        cmd.extend([
            '--merge-output-format', 'mp4',
            '--no-playlist',
            '--force-overwrites',
        ])

        # 输出模板
        output_template = f'{args.output}/%(title)s [%(id)s].%(ext)s'
        cmd.extend(['-o', output_template])

        # URL
        cmd.append(url)

        return cmd

    def list_formats(self, url: str, args: argparse.Namespace):
        """列出可用格式"""
        cmd = ['yt-dlp']

        if args.cookies != 'none':
            cmd.extend(['--cookies-from-browser', args.cookies])

        if args.js_runtime:
            cmd.extend(['--js-runtimes', 'node'])

        if args.remote_components:
            cmd.extend(['--remote-components', 'ejs:github'])

        cmd.extend(['--list-formats', url])

        print("📋 可用格式:")
        print("=" * 80)
        subprocess.run(cmd)

    def get_video_info(self, file_path: str) -> Dict[str, str]:
        """获取视频信息"""
        info = {
            'filename': os.path.basename(file_path),
            'path': file_path,
            'size': self._format_size(os.path.getsize(file_path)),
        }

        try:
            # 获取分辨率
            result = subprocess.run(
                ['ffprobe', '-v', 'error', '-select_streams', 'v:0',
                 '-show_entries', 'stream=width,height,codec_name',
                 '-of', 'json', file_path],
                capture_output=True, text=True, check=True
            )

            data = json.loads(result.stdout)
            if 'streams' in data and len(data['streams']) > 0:
                stream = data['streams'][0]
                info['resolution'] = f"{stream.get('width', '?')}x{stream.get('height', '?')}"
                info['codec'] = stream.get('codec_name', '未知')

            # 获取时长
            result = subprocess.run(
                ['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
                 '-of', 'json', file_path],
                capture_output=True, text=True, check=True
            )

            data = json.loads(result.stdout)
            if 'format' in data and 'duration' in data['format']:
                duration = float(data['format']['duration'])
                minutes = int(duration // 60)
                seconds = int(duration % 60)
                info['duration'] = f"{minutes}分{seconds}秒"

        except (subprocess.CalledProcessError, json.JSONDecodeError, KeyError):
            info['resolution'] = '未知'
            info['codec'] = '未知'
            info['duration'] = '未知'

        return info

    def _format_size(self, size_bytes: int) -> str:
        """格式化文件大小"""
        for unit in ['B', 'KB', 'MB', 'GB']:
            if size_bytes < 1024.0:
                return f"{size_bytes:.1f} {unit}"
            size_bytes /= 1024.0
        return f"{size_bytes:.1f} TB"

    def download(self, url: str, args: argparse.Namespace):
        """下载视频"""
        print(f"🎬 开始下载: {url}")
        print(f"   质量: {args.quality}")
        print(f"   输出目录: {args.output}")
        print(f"   Cookies: {args.cookies}")
        print(f"   JS运行时: {'启用' if args.js_runtime else '禁用'}")
        print(f"   远程组件: {'启用' if args.remote_components else '禁用'}")
        print("=" * 80)

        # 构建并执行命令
        cmd = self.build_command(url, args)
        print(f"执行命令: {' '.join(cmd)}")
        print()

        try:
            subprocess.run(cmd, check=True)
            print("=" * 80)

            # 显示下载的视频信息
            if args.show_info:
                self._show_downloaded_info(args.output)

        except subprocess.CalledProcessError as e:
            print(f"❌ 下载失败: {e}")
            sys.exit(1)

    def _show_downloaded_info(self, output_dir: str):
        """显示已下载的视频信息"""
        mp4_files = list(Path(output_dir).glob('*.mp4'))
        if not mp4_files:
            return

        # 获取最新的文件
        latest_file = max(mp4_files, key=os.path.getctime)
        info = self.get_video_info(str(latest_file))

        print("✅ 下载完成!")
        print("=" * 80)
        print(f"文件名: {info['filename']}")
        print(f"文件路径: {info['path']}")
        print(f"文件大小: {info['size']}")

        if 'resolution' in info:
            print(f"分辨率: {info['resolution']}")
            print(f"视频编码: {info['codec']}")
            print(f"时长: {info.get('duration', '未知')}")

        print("=" * 80)

def main():
    """主函数"""
    parser = argparse.ArgumentParser(
        description='YouTube视频下载工具',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例:
  %(prog)s https://www.youtube.com/watch?v=example
  %(prog)s -q 1080p -o ./videos https://www.youtube.com/shorts/example
  %(prog)s --list-formats https://www.youtube.com/watch?v=example
        """
    )

    parser.add_argument('url', nargs='?', help='YouTube视频URL')
    parser.add_argument('-q', '--quality', default='best',
                       choices=['best', '1080p', '720p', '480p', '360p', '240p', '144p'],
                       help='视频质量 (默认: best)')
    parser.add_argument('-o', '--output', default='.',
                       help='输出目录 (默认: 当前目录)')
    parser.add_argument('-c', '--cookies', default='chrome',
                       choices=['chrome', 'firefox', 'none'],
                       help='cookies来源 (默认: chrome)')
    parser.add_argument('--no-js', dest='js_runtime', action='store_false',
                       help='禁用JavaScript运行时')
    parser.add_argument('--no-remote', dest='remote_components', action='store_false',
                       help='禁用远程组件')
    parser.add_argument('--no-info', dest='show_info', action='store_false',
                       help='不显示视频信息')
    parser.add_argument('--list-formats', action='store_true',
                       help='列出可用格式但不下载')

    args = parser.parse_args()

    # 创建输出目录
    os.makedirs(args.output, exist_ok=True)

    # 初始化下载器
    downloader = YouTubeDownloader()

    # 检查依赖
    if not downloader.check_dependencies():
        print("\n❌ 请先安装缺失的依赖")
        sys.exit(1)

    print()

    # 如果是列出格式模式
    if args.list_formats:
        if not args.url:
            print("❌ 请提供YouTube视频URL")
            sys.exit(1)
        downloader.list_formats(args.url, args)
        sys.exit(0)

    # 检查URL
    if not args.url:
        print("❌ 请提供YouTube视频URL")
        parser.print_help()
        sys.exit(1)

    # 下载视频
    downloader.download(args.url, args)

if __name__ == '__main__':
    main()