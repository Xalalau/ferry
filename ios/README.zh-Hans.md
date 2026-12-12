# iOS — 筛选结果中的消息操作

[English](README.md)

此证据覆盖收藏、搜索、标签筛选和消息类型筛选。结果菜单复用正式应用的 SwiftUI 上下文菜单和操作。**Select messages** 在当前结果界面进入选择模式，不会跳转到聊天，也不会包含未显示的分组成员。单条原始消息的 Reply 是明确的导航操作。整组 Reply 仅保留在时间线，因为服务器会将此操作解析为整个发送批次。

## 来源与覆盖范围

| 证据 | 实际执行的精确源代码 | GitHub Actions 运行 | 已接受的应用 PNG |
|---|---|---|---:|
| Before | `b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd` — 未修改的上游 | [48938984134](https://github.com/Xalalau/ferry/actions/runs/48938984134) | 8 |
| After | `c2d3d0cfbfe1958f7372db893cdead307a046547` — iOS 功能分支 | [48955313475](https://github.com/Xalalau/ferry/actions/runs/48955313475) | 28 |

合并后的功能提交为 `b6b87774fe459ebd3de1a2c1b5fd17e8030a0dd7`。其完整 `ios/` 树与实际执行的 After 完全相同，树 ID 为 `f5d921d68b2674f4d2d99efcce72aa349829fdae`。fork 集成候选提交为 `de76d32af5e707daa8d3dc535145874fa39276d1`，其完整 iOS 树也相同。执行来源和集成来源分别记录。

共有 **8 对同状态列表截图**和 **20 张仅 After 截图**。Before 记录上游原有列表，不虚构功能实现前不存在的菜单或选择状态。每张 PNG 均直接复制 XCTest 附件的原始字节。清单记录原始附件名、源代码 SHA、工作流 SHA、运行、测试方法、SHA-256、PNG 像素尺寸，以及以点为单位测得的窗口尺寸；像素与逻辑窗口点数分别记录。

## 验证

After 通过了全部 **214 个单元测试方法**和三个串行原生 UI 流程：浅色结果、深色结果，以及状态变更与草稿保留。Before 通过了两个列表截图流程。两者都从固定的正式源代码构建；注入外部测试文件时，原有源文件的清单保持不变。

原生 UI 流程验证了：打开菜单不会自动选择或导航；仅选中对应原始消息；选择期间禁止 Go to message；文本与文件操作的可用性；文本与文件的 Copy 可用性；可取消的 Delete 确认；返回后保留编辑器草稿。状态变更流程检查了取消收藏或移除标签导致结果消失时仍保留确认回执、查询变化清除旧选择、取消本地 Edit 后继续停留在结果页，以及明确 Reply 导航后保留草稿。模型测试进一步覆盖 Copy/Forward 的时间顺序、四类结果来源、失效回调和确认、聊天缓存中的隐藏副本、进行中的确认、Stop/retry、Forward 预检、重连及部分分组。

测试通过 iPhone Simulator 的真实长按操作使用 SwiftUI 上下文菜单。原生鼠标次键支持由同一组件提供；本次未模拟实体鼠标、触控板或真机验收。界面保留当前上游的原生主题选择。

### 保留的 Reply 预览中的已观察限制

明确 Reply 的检查点显示正确的 Harbor beta 原始消息、Harbor laptop 作者及保留的编辑器草稿。同时，引用预览向下扩展为较高的空白区域。这是已记录且不阻塞本次功能交付的布局观察，并不表示无条件认可该预览的视觉布局。`ReplyQuote.swift` 和相关时间线编辑器布局与上游相同。本次未捕获对应的 Before Reply 画面，因此不声称已在上游复现相同渲染。原始截图完整保留，未修饰像素，本次交付也未修改该预览布局。

## 回执与先前尝试

- [综合验收](validation.json)、[Before 验收](before-validation.json)、[After 验收](after-validation.json)。
- [Before 图片清单](before-manifest.json)、[After 图片清单](after-manifest.json)。
- [尝试记录](attempt-history.json)区分仅 CI 的键盘前置条件失败、诊断 teardown 的 actor 隔离编译失败、隐藏消息选择器歧义、原生 popover 取消选择器错误、原生菜单的 AX 激活点失效、诊断坐标字符串 API 的编译错误、过于严格的全局输入前置条件，以及修复测试前置条件或源代码被替代后主动取消的运行。早期通过的单元结果不会被当作最终运行结果。
- `receipts/before/` 和 `receipts/after/` 保存原始测试摘要、来源与完整性回执、覆盖回执及独立视觉审查。
- 5 张 teardown 诊断截图及其辅助功能树转储保留在原始 Actions artifacts 中，不进入此应用截图图库。

## 同状态列表对照

| 场景 | 上游 Before | After |
|---|---|---|
| 收藏 · Dark | ![Before 收藏 · Dark](before/dark-favorites-list.png) | ![After 收藏 · Dark](after/dark-favorites-list.png) |
| 搜索 · Dark | ![Before 搜索 · Dark](before/dark-search-list.png) | ![After 搜索 · Dark](after/dark-search-list.png) |
| 标签筛选 · Dark | ![Before 标签筛选 · Dark](before/dark-tags-list.png) | ![After 标签筛选 · Dark](after/dark-tags-list.png) |
| 消息类型筛选 · Dark | ![Before 消息类型筛选 · Dark](before/dark-types-list.png) | ![After 消息类型筛选 · Dark](after/dark-types-list.png) |
| 收藏 · Light | ![Before 收藏 · Light](before/light-favorites-list.png) | ![After 收藏 · Light](after/light-favorites-list.png) |
| 搜索 · Light | ![Before 搜索 · Light](before/light-search-list.png) | ![After 搜索 · Light](after/light-search-list.png) |
| 标签筛选 · Light | ![Before 标签筛选 · Light](before/light-tags-list.png) | ![After 标签筛选 · Light](after/light-tags-list.png) |
| 消息类型筛选 · Light | ![Before 消息类型筛选 · Light](before/light-types-list.png) | ![After 消息类型筛选 · Light](after/light-types-list.png) |

## 新增菜单与选择状态

| 场景 | 上下文菜单 | 选择模式 |
|---|---|---|
| 收藏 · Light | ![收藏 · Light menu](after/light-favorites-menu.png) | ![收藏 · Light selection](after/light-favorites-selection.png) |
| 搜索 · Light | ![搜索 · Light menu](after/light-search-menu.png) | ![搜索 · Light selection](after/light-search-selection.png) |
| 标签筛选 · Light | ![标签筛选 · Light menu](after/light-tags-menu.png) | ![标签筛选 · Light selection](after/light-tags-selection.png) |
| 消息类型筛选 · Light | ![消息类型筛选 · Light menu](after/light-types-menu.png) | ![消息类型筛选 · Light selection](after/light-types-selection.png) |
| 收藏 · Dark | ![收藏 · Dark menu](after/dark-favorites-menu.png) | ![收藏 · Dark selection](after/dark-favorites-selection.png) |
| 搜索 · Dark | ![搜索 · Dark menu](after/dark-search-menu.png) | ![搜索 · Dark selection](after/dark-search-selection.png) |
| 标签筛选 · Dark | ![标签筛选 · Dark menu](after/dark-tags-menu.png) | ![标签筛选 · Dark selection](after/dark-tags-selection.png) |
| 消息类型筛选 · Dark | ![消息类型筛选 · Dark menu](after/dark-types-menu.png) | ![消息类型筛选 · Dark selection](after/dark-types-selection.png) |

## 操作与草稿检查点

### favorites-unfavorite-receipt

![favorites-unfavorite-receipt](after/light-favorites-unfavorite-receipt.png)

### search-explicit-reply

![search-explicit-reply](after/light-search-explicit-reply.png)

### search-query-retired

![search-query-retired](after/light-search-query-retired.png)

### tags-removal-receipt

![tags-removal-receipt](after/light-tags-removal-receipt.png)
