# YouTube视频下载工具

基于yt-dlp的YouTube视频下载脚本，支持最高质量MP4格式下载。

## 功能特性

- ✅ 下载最高质量的MP4格式视频
- ✅ 支持多种视频质量选择（1080p, 720p, 480p等）
- ✅ 自动使用Chrome/Firefox cookies进行身份验证
- ✅ 支持JavaScript运行时解决YouTube防机器人检测
- ✅ 自动合并视频和音频流
- ✅ 显示下载的视频详细信息
- ✅ 支持列出所有可用格式
- ✅ 自定义输出目录

## 系统要求

- **yt-dlp**: 视频下载工具
- **Node.js**: JavaScript运行时（可选，但推荐）
- **FFmpeg**: 视频处理工具（可选，用于显示视频信息）

### 安装依赖

```bash
# 安装yt-dlp
pip install yt-dlp

# 安装Node.js（推荐）
# 从 https://nodejs.org/ 下载安装

# 安装FFmpeg（可选）
# macOS: brew install ffmpeg
# Ubuntu/Debian: sudo apt install ffmpeg
```

## 使用方法

### 基本用法

```bash
# 下载视频（使用默认设置）
./yt_downloader.sh https://www.youtube.com/watch?v=example

# 下载YouTube Shorts
./yt_downloader.sh https://www.youtube.com/shorts/example
```

### 指定视频质量

```bash
# 下载1080p视频
./yt_downloader.sh -q 1080p https://www.youtube.com/watch?v=example

# 下载720p视频
./yt_downloader.sh -q 720p https://www.youtube.com/watch?v=example

# 下载480p视频
./yt_downloader.sh -q 480p https://www.youtube.com/watch?v=example
```

### 其他选项

```bash
# 指定输出目录
./yt_downloader.sh -o ./videos https://www.youtube.com/watch?v=example

# 使用Firefox cookies
./yt_downloader.sh -c firefox https://www.youtube.com/watch?v=example

# 禁用JavaScript运行时
./yt_downloader.sh --no-js https://www.youtube.com/watch?v=example

# 列出所有可用格式（不下载）
./yt_downloader.sh --list-formats https://www.youtube.com/watch?v=example

# 显示帮助信息
./yt_downloader.sh --help
```

## 选项说明

| 选项 | 说明 | 默认值 |
|------|------|--------|
| `-h, --help` | 显示帮助信息 | - |
| `-q, --quality` | 视频质量：best, 1080p, 720p, 480p, 360p, 240p, 144p | best |
| `-o, --output` | 输出目录 | 当前目录 |
| `-c, --cookies` | cookie来源：chrome, firefox, none | chrome |
| `--no-js` | 禁用JavaScript运行时 | 启用 |
| `--no-remote` | 禁用远程组件 | 启用 |
| `--no-info` | 不显示视频信息 | 显示 |
| `--list-formats` | 列出可用格式但不下载 | - |

## 工作原理

1. **身份验证**: 自动从浏览器提取cookies，绕过YouTube的年龄限制和登录要求
2. **格式选择**: 选择指定质量的最佳MP4格式
3. **防机器人检测**: 使用JavaScript运行时解决YouTube的防机器人挑战
4. **下载合并**: 分别下载视频和音频流，然后合并为单个MP4文件
5. **信息显示**: 使用ffprobe显示视频的详细信息

## 常见问题

### 1. 下载速度慢
- 检查网络连接
- 尝试禁用JavaScript运行时（`--no-js`）
- 尝试禁用远程组件（`--no-remote`）

### 2. 403 Forbidden错误
- 确保已登录YouTube账号
- 尝试关闭浏览器后重新运行
- 使用`--no-js`和`--no-remote`选项

### 3. 无法找到cookies
- 确保浏览器已关闭
- 尝试使用`-c firefox`切换到Firefox
- 或使用`-c none`禁用cookies（可能无法下载某些视频）

### 4. 视频没有声音
- 脚本会自动合并视频和音频流
- 如果仍有问题，尝试重新下载
- 检查ffmpeg是否已安装

### 5. 文件名乱码
- 视频文件名包含原始标题和ID
- 特殊字符可能会显示异常，但不影响文件内容

## 高级用法

### 批量下载

```bash
# 创建URL列表文件
cat > urls.txt << EOF
https://www.youtube.com/watch?v=video1
https://www.youtube.com/shorts/short1
https://www.youtube.com/watch?v=video2
EOF

# 批量下载
while read url; do
    ./yt_downloader.sh "$url"
done < urls.txt
```

### 集成到Claude Code

可以将此脚本集成到Claude Code中作为自定义命令：

```bash
# 创建别名
alias ytdl='/path/to/yt_downloader.sh'

# 在Claude Code中使用
! ytdl https://www.youtube.com/watch?v=example
```

## 许可证

MIT License

## 免责声明

本工具仅用于个人学习和研究目的。请遵守YouTube的服务条款和当地法律法规。下载有版权保护的内容可能违反相关法律，请确保您有权下载和使用相关内容。