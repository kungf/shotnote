#!/bin/bash

# Shotnote 项目运行脚本

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_FILE="$PROJECT_DIR/Shotnote.xcodeproj"

echo "🚀 准备运行 Shotnote 项目..."
echo ""

# 检查 Xcode 是否存在
if [ ! -d "/Applications/Xcode.app" ]; then
    echo "❌ 错误: 未找到 Xcode.app"
    echo "请先安装 Xcode: https://developer.apple.com/xcode/"
    exit 1
fi

# 检查项目文件
if [ ! -d "$PROJECT_FILE" ]; then
    echo "❌ 错误: 未找到项目文件 $PROJECT_FILE"
    exit 1
fi

# 检查并提示 xcode-select 设置
XCODE_PATH="/Applications/Xcode.app/Contents/Developer"
CURRENT_PATH=$(xcode-select -p 2>/dev/null || echo "")

if [ "$CURRENT_PATH" != "$XCODE_PATH" ]; then
    echo "⚠️  提示: 当前 xcode-select 指向 CommandLineTools"
    echo "   如果遇到构建问题，可以运行: sudo xcode-select -s $XCODE_PATH"
    echo ""
fi

# 打开项目 - 使用 open 命令，避免直接调用 Xcode 可执行文件
echo "📂 正在打开项目..."
echo "   如果 Xcode 崩溃，请尝试："
echo "   1. 在 Finder 中双击 Shotnote.xcodeproj"
echo "   2. 或运行: open -a Xcode Shotnote.xcodeproj"
echo ""

# 尝试使用 open 命令（更安全的方式）
if command -v open >/dev/null 2>&1; then
    open "$PROJECT_FILE" 2>&1 || {
        echo "⚠️  open 命令失败，尝试其他方式..."
        # 如果 open 失败，提示用户手动打开
        echo ""
        echo "请手动打开项目："
        echo "   在 Finder 中导航到: $PROJECT_DIR"
        echo "   双击 'Shotnote.xcodeproj' 文件"
    }
else
    echo "❌ 无法找到 'open' 命令"
    echo "请手动在 Finder 中打开项目文件"
fi

echo ""
echo "✅ 项目已在 Xcode 中打开"
echo ""
echo "接下来的步骤:"
echo "1. 等待 Xcode 下载依赖（GRDB）"
echo "2. 在 Xcode 顶部选择 'Shotnote' scheme 和 'My Mac' 作为运行目标"
echo "3. 按 ⌘R 或点击运行按钮启动应用"
echo ""

