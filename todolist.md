# Shotnote TODO

- 阶段 1：基础骨架  
  - [x] 创建 SwiftUI macOS 项目，搭建 MVVM 基础结构  
  - [x] 集成 SQLite/GRDB，建立 Note/Capture/Tag/EventSuggestion 表及 FTS5 索引  
  - [x] 基础 UI：主窗口列表/详情，笔记 CRUD，简单搜索（已切换到 GRDB 仓库）

- 阶段 2：截屏与 OCR  
  - 全局快捷键截屏/粘贴触发（默认 ⌘M，可配置），处理屏幕录制权限  
  - Vision OCR 流程，保存截图与 OCR 文本入库  
  - 捕获结果弹窗：可编辑文本、自动标签初版

- 阶段 3：解析与日历  
  - 规则解析：命令行检测、URL 提取、日期时间/地点识别（NSDataDetector）  
  - 事件建议卡片，一键写入日历（EventKit 权限处理）  
  - 快速搜索面板（⌘⇧K），FTS5 全文检索 + 标签过滤

- 阶段 4：体验与可靠性  
  - 自动备份/导出导入（JSON/SQLite），截图清理策略  
  - 性能/UX 打磨：OCR+解析 <2 秒，搜索 <100ms，快捷键冲突提示  
  - 可选增强：智能标签/分类（轻量模型）、代码高亮与命令复制

