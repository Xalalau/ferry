# Web 结果操作：截图图库

[English](README.md) | 简体中文

共 **80 张真实浏览器截图**，覆盖收藏、搜索、标签筛选和消息类型筛选。每个视图均包含浅色与深色、桌面与 320 px 移动窄屏。点击图片可查看原始分辨率。

## 对比基线

| 版本 | 源码 | 内容 |
| --- | --- | --- |
| Before | [max1874/ferry@b0d88ff](https://github.com/max1874/ferry/commit/b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd) | 上游 main 基线；16 张列表截图。 |
| After | [Xalalau/ferry@cc0e46a](https://github.com/Xalalau/ferry/commit/cc0e46a4b9b5a684e216f0a7d052884c49e54aec) | 功能分支；16 张列表、16 张菜单、16 张选择状态和 16 张已选操作截图。 |

下方列表按相同的视图、主题、视口与测试数据配对。新操作状态单独显示在 After 区域。

## 捕获方法与校验

- 分别编译并启动两个源码版本的 Ferry 内嵌 Web 服务，通过真实 API 创建隔离数据。图片由 Chromium 直接截取，没有拼接、重绘或图片修饰。
- 两个文件组成一个文件组，另有两条来自不同设备的文本消息；四条原始消息均带 Crossing 标签并已收藏。随后加入 55 条较新消息，使这四条原始消息位于已加载聊天页之外。
- 桌面菜单通过鼠标右键打开。移动窄屏使用 Shift+F10 调用上下文菜单，随后通过真实触控选择控件和已选操作菜单。
- 校验了选择工具栏和弹出菜单处于视口内、页面没有横向溢出、两条消息处于选中状态，以及离开选择后草稿仍然保留。
- 32 个分组文件状态执行了真实几何校验：标签、设备图标、时间、复选框和文件数量均位于头部范围内且彼此不重叠。320 px 下头部自然换行，桌面保持单行。标签/类型筛选沿用各自的独立消息行。
- 四个捕获会话均已关闭；未记录浏览器错误或外部链接预览请求。移动图片呈现的是 Chromium 中的 Web 客户端；原生 Android/iOS 证据单独提供。

可复现脚本：[capture-result-actions.cjs](https://github.com/Xalalau/ferry/blob/cc0e46a4b9b5a684e216f0a7d052884c49e54aec/scripts/capture-result-actions.cjs). 完整来源、图片哈希、捕获脚本哈希、原始数据和几何坐标见 [manifest.json](manifest.json).

| Web 资源 SHA-256 | 值 |
| --- | --- |
| Before | `e01f264d78c6fbd3586acd74988db3e213c06b4456a48366c6fbb8559e52cbf3` |
| After | `a7699d8639cee0f94a56fdb6d8ab08ceee50a87baa347f8f25d01efc6ae773bb` |

资源摘要按文件路径排序，将每个路径、NUL、文件 SHA-256 和换行串联后计算 SHA-256。时间由真实运行环境提供，所以两次捕获的时钟标签会变化。

## 收藏

### 列表：Before / After

| 视口与主题 | Before — 上游 | After — 功能分支 |
| --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![Before — 收藏 — 桌面 1280 × 900 · 浅色](before/desktop-light-favorites-list.png)](before/desktop-light-favorites-list.png) | [![After — 收藏 — 桌面 1280 × 900 · 浅色](after/desktop-light-favorites-list.png)](after/desktop-light-favorites-list.png) |
| 桌面 1280 × 900 · 深色 | [![Before — 收藏 — 桌面 1280 × 900 · 深色](before/desktop-dark-favorites-list.png)](before/desktop-dark-favorites-list.png) | [![After — 收藏 — 桌面 1280 × 900 · 深色](after/desktop-dark-favorites-list.png)](after/desktop-dark-favorites-list.png) |
| 移动窄屏 320 × 780 · 浅色 | [![Before — 收藏 — 移动窄屏 320 × 780 · 浅色](before/mobile-light-favorites-list.png)](before/mobile-light-favorites-list.png) | [![After — 收藏 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-favorites-list.png)](after/mobile-light-favorites-list.png) |
| 移动窄屏 320 × 780 · 深色 | [![Before — 收藏 — 移动窄屏 320 × 780 · 深色](before/mobile-dark-favorites-list.png)](before/mobile-dark-favorites-list.png) | [![After — 收藏 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-favorites-list.png)](after/mobile-dark-favorites-list.png) |

### 新操作：仅 After

| 视口与主题 | 上下文菜单 | 多选消息 | 已选消息操作 |
| --- | --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![收藏 — 上下文菜单 — 桌面 1280 × 900 · 浅色](after/desktop-light-favorites-context-menu.png)](after/desktop-light-favorites-context-menu.png) | [![收藏 — 多选消息 — 桌面 1280 × 900 · 浅色](after/desktop-light-favorites-selection.png)](after/desktop-light-favorites-selection.png) | [![收藏 — 已选消息操作 — 桌面 1280 × 900 · 浅色](after/desktop-light-favorites-selection-actions.png)](after/desktop-light-favorites-selection-actions.png) |
| 桌面 1280 × 900 · 深色 | [![收藏 — 上下文菜单 — 桌面 1280 × 900 · 深色](after/desktop-dark-favorites-context-menu.png)](after/desktop-dark-favorites-context-menu.png) | [![收藏 — 多选消息 — 桌面 1280 × 900 · 深色](after/desktop-dark-favorites-selection.png)](after/desktop-dark-favorites-selection.png) | [![收藏 — 已选消息操作 — 桌面 1280 × 900 · 深色](after/desktop-dark-favorites-selection-actions.png)](after/desktop-dark-favorites-selection-actions.png) |
| 移动窄屏 320 × 780 · 浅色 | [![收藏 — 上下文菜单 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-favorites-context-menu.png)](after/mobile-light-favorites-context-menu.png) | [![收藏 — 多选消息 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-favorites-selection.png)](after/mobile-light-favorites-selection.png) | [![收藏 — 已选消息操作 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-favorites-selection-actions.png)](after/mobile-light-favorites-selection-actions.png) |
| 移动窄屏 320 × 780 · 深色 | [![收藏 — 上下文菜单 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-favorites-context-menu.png)](after/mobile-dark-favorites-context-menu.png) | [![收藏 — 多选消息 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-favorites-selection.png)](after/mobile-dark-favorites-selection.png) | [![收藏 — 已选消息操作 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-favorites-selection-actions.png)](after/mobile-dark-favorites-selection-actions.png) |

## 搜索

### 列表：Before / After

| 视口与主题 | Before — 上游 | After — 功能分支 |
| --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![Before — 搜索 — 桌面 1280 × 900 · 浅色](before/desktop-light-search-list.png)](before/desktop-light-search-list.png) | [![After — 搜索 — 桌面 1280 × 900 · 浅色](after/desktop-light-search-list.png)](after/desktop-light-search-list.png) |
| 桌面 1280 × 900 · 深色 | [![Before — 搜索 — 桌面 1280 × 900 · 深色](before/desktop-dark-search-list.png)](before/desktop-dark-search-list.png) | [![After — 搜索 — 桌面 1280 × 900 · 深色](after/desktop-dark-search-list.png)](after/desktop-dark-search-list.png) |
| 移动窄屏 320 × 780 · 浅色 | [![Before — 搜索 — 移动窄屏 320 × 780 · 浅色](before/mobile-light-search-list.png)](before/mobile-light-search-list.png) | [![After — 搜索 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-search-list.png)](after/mobile-light-search-list.png) |
| 移动窄屏 320 × 780 · 深色 | [![Before — 搜索 — 移动窄屏 320 × 780 · 深色](before/mobile-dark-search-list.png)](before/mobile-dark-search-list.png) | [![After — 搜索 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-search-list.png)](after/mobile-dark-search-list.png) |

### 新操作：仅 After

| 视口与主题 | 上下文菜单 | 多选消息 | 已选消息操作 |
| --- | --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![搜索 — 上下文菜单 — 桌面 1280 × 900 · 浅色](after/desktop-light-search-context-menu.png)](after/desktop-light-search-context-menu.png) | [![搜索 — 多选消息 — 桌面 1280 × 900 · 浅色](after/desktop-light-search-selection.png)](after/desktop-light-search-selection.png) | [![搜索 — 已选消息操作 — 桌面 1280 × 900 · 浅色](after/desktop-light-search-selection-actions.png)](after/desktop-light-search-selection-actions.png) |
| 桌面 1280 × 900 · 深色 | [![搜索 — 上下文菜单 — 桌面 1280 × 900 · 深色](after/desktop-dark-search-context-menu.png)](after/desktop-dark-search-context-menu.png) | [![搜索 — 多选消息 — 桌面 1280 × 900 · 深色](after/desktop-dark-search-selection.png)](after/desktop-dark-search-selection.png) | [![搜索 — 已选消息操作 — 桌面 1280 × 900 · 深色](after/desktop-dark-search-selection-actions.png)](after/desktop-dark-search-selection-actions.png) |
| 移动窄屏 320 × 780 · 浅色 | [![搜索 — 上下文菜单 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-search-context-menu.png)](after/mobile-light-search-context-menu.png) | [![搜索 — 多选消息 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-search-selection.png)](after/mobile-light-search-selection.png) | [![搜索 — 已选消息操作 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-search-selection-actions.png)](after/mobile-light-search-selection-actions.png) |
| 移动窄屏 320 × 780 · 深色 | [![搜索 — 上下文菜单 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-search-context-menu.png)](after/mobile-dark-search-context-menu.png) | [![搜索 — 多选消息 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-search-selection.png)](after/mobile-dark-search-selection.png) | [![搜索 — 已选消息操作 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-search-selection-actions.png)](after/mobile-dark-search-selection-actions.png) |

## 标签筛选

### 列表：Before / After

| 视口与主题 | Before — 上游 | After — 功能分支 |
| --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![Before — 标签筛选 — 桌面 1280 × 900 · 浅色](before/desktop-light-tags-list.png)](before/desktop-light-tags-list.png) | [![After — 标签筛选 — 桌面 1280 × 900 · 浅色](after/desktop-light-tags-list.png)](after/desktop-light-tags-list.png) |
| 桌面 1280 × 900 · 深色 | [![Before — 标签筛选 — 桌面 1280 × 900 · 深色](before/desktop-dark-tags-list.png)](before/desktop-dark-tags-list.png) | [![After — 标签筛选 — 桌面 1280 × 900 · 深色](after/desktop-dark-tags-list.png)](after/desktop-dark-tags-list.png) |
| 移动窄屏 320 × 780 · 浅色 | [![Before — 标签筛选 — 移动窄屏 320 × 780 · 浅色](before/mobile-light-tags-list.png)](before/mobile-light-tags-list.png) | [![After — 标签筛选 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-tags-list.png)](after/mobile-light-tags-list.png) |
| 移动窄屏 320 × 780 · 深色 | [![Before — 标签筛选 — 移动窄屏 320 × 780 · 深色](before/mobile-dark-tags-list.png)](before/mobile-dark-tags-list.png) | [![After — 标签筛选 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-tags-list.png)](after/mobile-dark-tags-list.png) |

### 新操作：仅 After

| 视口与主题 | 上下文菜单 | 多选消息 | 已选消息操作 |
| --- | --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![标签筛选 — 上下文菜单 — 桌面 1280 × 900 · 浅色](after/desktop-light-tags-context-menu.png)](after/desktop-light-tags-context-menu.png) | [![标签筛选 — 多选消息 — 桌面 1280 × 900 · 浅色](after/desktop-light-tags-selection.png)](after/desktop-light-tags-selection.png) | [![标签筛选 — 已选消息操作 — 桌面 1280 × 900 · 浅色](after/desktop-light-tags-selection-actions.png)](after/desktop-light-tags-selection-actions.png) |
| 桌面 1280 × 900 · 深色 | [![标签筛选 — 上下文菜单 — 桌面 1280 × 900 · 深色](after/desktop-dark-tags-context-menu.png)](after/desktop-dark-tags-context-menu.png) | [![标签筛选 — 多选消息 — 桌面 1280 × 900 · 深色](after/desktop-dark-tags-selection.png)](after/desktop-dark-tags-selection.png) | [![标签筛选 — 已选消息操作 — 桌面 1280 × 900 · 深色](after/desktop-dark-tags-selection-actions.png)](after/desktop-dark-tags-selection-actions.png) |
| 移动窄屏 320 × 780 · 浅色 | [![标签筛选 — 上下文菜单 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-tags-context-menu.png)](after/mobile-light-tags-context-menu.png) | [![标签筛选 — 多选消息 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-tags-selection.png)](after/mobile-light-tags-selection.png) | [![标签筛选 — 已选消息操作 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-tags-selection-actions.png)](after/mobile-light-tags-selection-actions.png) |
| 移动窄屏 320 × 780 · 深色 | [![标签筛选 — 上下文菜单 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-tags-context-menu.png)](after/mobile-dark-tags-context-menu.png) | [![标签筛选 — 多选消息 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-tags-selection.png)](after/mobile-dark-tags-selection.png) | [![标签筛选 — 已选消息操作 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-tags-selection-actions.png)](after/mobile-dark-tags-selection-actions.png) |

## 消息类型筛选

### 列表：Before / After

| 视口与主题 | Before — 上游 | After — 功能分支 |
| --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![Before — 消息类型筛选 — 桌面 1280 × 900 · 浅色](before/desktop-light-types-list.png)](before/desktop-light-types-list.png) | [![After — 消息类型筛选 — 桌面 1280 × 900 · 浅色](after/desktop-light-types-list.png)](after/desktop-light-types-list.png) |
| 桌面 1280 × 900 · 深色 | [![Before — 消息类型筛选 — 桌面 1280 × 900 · 深色](before/desktop-dark-types-list.png)](before/desktop-dark-types-list.png) | [![After — 消息类型筛选 — 桌面 1280 × 900 · 深色](after/desktop-dark-types-list.png)](after/desktop-dark-types-list.png) |
| 移动窄屏 320 × 780 · 浅色 | [![Before — 消息类型筛选 — 移动窄屏 320 × 780 · 浅色](before/mobile-light-types-list.png)](before/mobile-light-types-list.png) | [![After — 消息类型筛选 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-types-list.png)](after/mobile-light-types-list.png) |
| 移动窄屏 320 × 780 · 深色 | [![Before — 消息类型筛选 — 移动窄屏 320 × 780 · 深色](before/mobile-dark-types-list.png)](before/mobile-dark-types-list.png) | [![After — 消息类型筛选 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-types-list.png)](after/mobile-dark-types-list.png) |

### 新操作：仅 After

| 视口与主题 | 上下文菜单 | 多选消息 | 已选消息操作 |
| --- | --- | --- | --- |
| 桌面 1280 × 900 · 浅色 | [![消息类型筛选 — 上下文菜单 — 桌面 1280 × 900 · 浅色](after/desktop-light-types-context-menu.png)](after/desktop-light-types-context-menu.png) | [![消息类型筛选 — 多选消息 — 桌面 1280 × 900 · 浅色](after/desktop-light-types-selection.png)](after/desktop-light-types-selection.png) | [![消息类型筛选 — 已选消息操作 — 桌面 1280 × 900 · 浅色](after/desktop-light-types-selection-actions.png)](after/desktop-light-types-selection-actions.png) |
| 桌面 1280 × 900 · 深色 | [![消息类型筛选 — 上下文菜单 — 桌面 1280 × 900 · 深色](after/desktop-dark-types-context-menu.png)](after/desktop-dark-types-context-menu.png) | [![消息类型筛选 — 多选消息 — 桌面 1280 × 900 · 深色](after/desktop-dark-types-selection.png)](after/desktop-dark-types-selection.png) | [![消息类型筛选 — 已选消息操作 — 桌面 1280 × 900 · 深色](after/desktop-dark-types-selection-actions.png)](after/desktop-dark-types-selection-actions.png) |
| 移动窄屏 320 × 780 · 浅色 | [![消息类型筛选 — 上下文菜单 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-types-context-menu.png)](after/mobile-light-types-context-menu.png) | [![消息类型筛选 — 多选消息 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-types-selection.png)](after/mobile-light-types-selection.png) | [![消息类型筛选 — 已选消息操作 — 移动窄屏 320 × 780 · 浅色](after/mobile-light-types-selection-actions.png)](after/mobile-light-types-selection-actions.png) |
| 移动窄屏 320 × 780 · 深色 | [![消息类型筛选 — 上下文菜单 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-types-context-menu.png)](after/mobile-dark-types-context-menu.png) | [![消息类型筛选 — 多选消息 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-types-selection.png)](after/mobile-dark-types-selection.png) | [![消息类型筛选 — 已选消息操作 — 移动窄屏 320 × 780 · 深色](after/mobile-dark-types-selection-actions.png)](after/mobile-dark-types-selection-actions.png) |
