# 如何运行 Shotnote 项目

## 前置要求

1. **macOS 13.0 或更高版本**
2. **Xcode**（推荐最新版本）
3. **网络连接**（首次构建时需要下载 GRDB 依赖）

## 运行步骤

### 方法一：使用 Finder 打开（最稳定，推荐）

1. **打开项目**
   - 在 Finder 中导航到项目目录
   - **直接双击 `Shotnote.xcodeproj` 文件**
   - 或者双击项目目录中的 `打开项目.command` 文件
   
   **注意**：如果从 Cursor 或其他 IDE 启动 Xcode 时崩溃，请使用 Finder 直接打开

2. **等待依赖下载**

2. **等待依赖下载**
   - Xcode 会自动通过 Swift Package Manager 下载 GRDB 依赖
   - 首次打开时，Xcode 会显示 "Resolving Package Dependencies"
   - 等待完成后，依赖会显示在项目导航器的 "Package Dependencies" 下

3. **选择运行目标**
   - 在 Xcode 顶部工具栏，点击 scheme 选择器
   - 选择 "Shotnote" scheme
   - 选择 "My Mac" 作为运行目标（确保不是 iOS 模拟器）

4. **运行项目**
   - 按 `⌘R` 或点击左上角的运行按钮（▶️）
   - 应用会在你的 Mac 上启动

### 方法二：使用命令行构建和运行

如果 Xcode 已正确安装并配置，可以使用命令行：

```bash
# 进入项目目录
cd /Users/wyang/Work/shotnote

# 构建项目
xcodebuild -project Shotnote.xcodeproj -scheme Shotnote -configuration Debug

# 运行构建的应用
open build/Debug/Shotnote.app
```

**注意**：如果遇到 `xcode-select` 错误，需要先设置正确的开发者目录：
```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## 项目功能

运行后，你可以：

- **查看笔记列表**：左侧显示所有笔记
- **创建新笔记**：按 `⌘N` 或使用菜单 "文件" → "新建笔记"
- **截屏并记录**：按 `⌘M` 或使用菜单 "文件" → "截屏并记录"
- **搜索笔记**：在搜索框中输入关键词
- **查看笔记详情**：点击左侧列表中的笔记

## 可能遇到的问题

### 1. Xcode 无法打开项目
- 确保已安装完整版 Xcode（不仅仅是 Command Line Tools）
- 尝试在终端运行：`xcode-select --install` 安装命令行工具

### 2. 依赖下载失败
- 检查网络连接
- 在 Xcode 中：File → Packages → Resolve Package Versions
- 或手动删除 `~/Library/Developer/Xcode/DerivedData` 中的项目缓存

### 3. 构建错误
- 确保 Xcode 版本支持 macOS 13.0 SDK
- 检查是否有编译错误（红色标记）
- 尝试 Clean Build Folder：`⌘⇧K`

### 4. 权限问题
- 首次使用截屏功能时，系统会要求屏幕录制权限
- 在"系统设置" → "隐私与安全性" → "屏幕录制"中授权

## 开发环境检查

运行以下命令检查环境：

```bash
# 检查 Xcode 版本
xcodebuild -version

# 检查 Swift 版本
swift --version

# 检查开发者目录
xcode-select -p
```

## 项目结构

```
Shotnote/
├── Models/          # 数据模型（Note, Tag, Capture, EventSuggestion）
├── Views/           # SwiftUI 视图
├── ViewModels/      # MVVM 视图模型
├── Services/        # 业务服务（数据库、截屏等）
└── Resources/       # 资源文件
```

