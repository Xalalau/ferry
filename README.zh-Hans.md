# 筛选结果消息操作：评审证据

[English](README.md) | 简体中文

此分支保存收藏、搜索、标签筛选及消息类型筛选中的操作与多选功能的原始应用截图和公开验证回执。**Before 为精确的上游 main 基线 `max1874/ferry@b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`。**

## 图库

已验收图库包含 **164 张原始 PNG：Web 80 张、Android 48 张、iOS 36 张**，组成 **40 对 Before/After 对照和 84 张 After-only 图像**，覆盖四类结果视图的浅色和深色主题。

| 客户端 | Before | After | 实际截图的 After 源码 | 渲染方式与图库 |
| --- | ---: | ---: | --- | --- |
| Web | 16 | 64 | `cc0e46a` | 独立打包的 Ferry 服务器和 Chromium；桌面及 320 px 移动视口。[English](web/README.md) · [简体中文](web/README.zh-Hans.md) |
| Android | 16 | 32 | `108cf6ce` | 生产 FerryApp/Compose，Robolectric Native Graphics。[English](android/README.md) · [简体中文](android/README.zh-Hans.md) |
| iOS | 8 | 28 | `c2d3d0c` | iPhone Simulator 中的生产应用、原生上下文菜单和控件。[English](ios/README.md) · [简体中文](ios/README.zh-Hans.md) |

各源码清单保留完整提交身份、原始尺寸、渲染器、测试数据与源码哈希，以及 PNG 哈希。四类结果视图均覆盖浅色和深色。可比较的列表或菜单状态成对展示；本次新增的状态标为 **After only**。iOS 范围验证还记录操作回执、查询失效、移除标签和主动 Reply。诊断图像及失败尝试不计入已验收 PNG 总数。

Web 移动视口、Android 组件渲染器及 iOS Simulator 的执行环境不同。这些记录不代表物理设备、实体鼠标/触控板或跨设备局域网验收。

## 验证

| 验证项 | 已验收证据 |
| --- | --- |
| Web/服务器 — [48929463074](https://github.com/Xalalau/ferry/actions/runs/48929463074) | **306 项单元和浏览器测试通过**（`node --test`），失败、取消、跳过及 TODO 均为 0。仓库规则、Go race 测试及 vet 通过。[源码/workflow 身份与日志](validation/web-server/summary.json)。 |
| Android — [48933518601](https://github.com/Xalalau/ferry/actions/runs/48933518601) | **52 个套件中的 376 项单元/UI 测试通过**，失败、错误及跳过均为 0。Debug 构建与 lint 通过；lint 有 40 项 Warning 和 2 项 Hint，没有 Error/Fatal。已审阅全部 **48** 张原始 PNG。[验证与视觉审阅](android/validation.json)。 |
| iOS After — [已验收运行](https://github.com/Xalalau/ferry/actions/runs/48955313475) | 生产构建、**214 个单元测试方法和 3 个原生 UI 流程通过**，没有失败或跳过。已在精确的生产 iOS 源码树上审阅全部 **28 张原始 After PNG**；验收保留下文说明的 Reply 引用预览布局限制。 [回执](ios/after-validation.json)。 |
| iOS Before — [48938984134](https://github.com/Xalalau/ferry/actions/runs/48938984134) | **2 个 UI 流程和 8 张原始截图通过**功能、字节完整性和视觉检查。[回执](ios/before-validation.json)。 |

CI 的 TAP 还记录了一项通过的 **320 × 640** 键盘/触控选择回归测试。独立的 [Web 截图清单](web/manifest.json)记录 **80 张原始 Chromium 截图**，使用桌面 **1280 × 900** 和移动 **320 × 780** 视口，并检查工具栏/弹出菜单边界及 **32 个分组头部的几何状态**。该截图流程单独记录来源和 PNG 哈希。

Android Before 对照执行 9 个测试方法；iOS Before 对照执行 2 个列表截图流程。这些基线验证不代表上游完整测试套件已执行。Android 的早期尝试保存在其验证历史中；iOS 尝试保存在[运行历史](ios/attempt-history.json)中。

**iOS 已记录的视觉限制：**[主动 Reply 截图](ios/after/light-search-explicit-reply.png)正确显示 `Harbor beta` 原始消息、作者 `Harbor laptop` 以及保留的输入框草稿，但引用预览占据了过高的空白区域。`ReplyQuote.swift` 在上游 `b0d88ff` 与截图源码 `c2d3d0c` 之间字节完全一致。未拍摄对应的 Before Reply 图像，因此不能据此确认上游具有相同的视觉表现。本次视觉验收保留此限制；此改动未修复该预览布局，也不代表对该预览的无条件视觉认可。

## 源码身份

独立功能分支为 [`b6b87774fe459ebd3de1a2c1b5fd17e8030a0dd7`](https://github.com/Xalalau/ferry/commit/b6b87774fe459ebd3de1a2c1b5fd17e8030a0dd7)。Fork 集成候选为 [`de76d32af5e707daa8d3dc535145874fa39276d1`](https://github.com/Xalalau/ferry/commit/de76d32af5e707daa8d3dc535145874fa39276d1)。

[源码一致性记录](validation/integration-source-equivalence.json)保存 Web/服务器路径、完整 Android/iOS 源码树，以及未改动的 fork 专属 `compose.xala.yaml`。Web CI 在 `61a6b31` 执行；Web 截图在 `cc0e46a` 执行，生产资源哈希保持相同。Android 证据来自已加入最终边界保护的 `108cf6ce`；早期 `ea9dc175` / 373 项测试版本已被取代。各平台的功能验证与视觉回执分别确认验收结果，源码一致性本身不代替验收。

## 签名 Android Release APK

[Release CI 48942418902](https://github.com/Xalalau/ferry/actions/runs/48942418902)构建的是固定的**集成候选 `de76d32af5e707daa8d3dc535145874fa39276d1`**。376 项测试、Release lint 和 Release 构建均通过。验证包含 APK v2 签名、持久审查证书、ZIP 对齐、不可调试的 Release manifest、APK SHA-256，以及全部 188 个 Android 源码输入的哈希。Release lint 有 40 项 Warning 和 2 项 Hint，没有 Error/Fatal。

原始构建回执保留集成检出身份及构建时尚待完成的交付条件。

独立的[最终 main 验证](validation/android-release/final-main-verification.json)确认，远端 `Xalalau/ferry:main` 与 APK 使用完全相同的完整提交 **`de76d32af5e707daa8d3dc535145874fa39276d1`**。[公开 Release 回执](validation/android-release/README.md)保留原始集成构建来源、main 推进前的 iOS 验收及推进后的最终源码证明。
