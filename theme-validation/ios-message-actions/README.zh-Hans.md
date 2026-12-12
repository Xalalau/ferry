# iOS 筛选结果消息操作验证

> [English](README.md) | 简体中文

这个仅用于 fork 的工作流通过正式 iOS 应用验证收藏、搜索、标签结果和消息类型结果。它不会改变应用配色、插入演示模式或修改原有上游源文件。

## 源码与执行

[pins.json](pins.json) 固定未经修改的上游 Before 提交、功能 After 提交以及单元测试方法数量。checkout 操作返回的实际提交必须与所选值一致。工作流先记录所有原有 iOS 文件的哈希，再把外部 UI 测试加入测试 target，并在测试后检查原有文件保持不变。

一个已有的 iPhone 17 Pro / iOS 26.5 模拟器使用 Xcode 26.6 串行执行。不运行 clean，不新增模拟器，也不使用实体设备或 Apple 账户。每个 UI 方法都会启动独立的临时本地回环服务器，创建四条合成原始消息、两个收藏以及 Work 标签，并仅重新安装此测试应用。服务器由固定的源码构建，提供真实协议。

After 先运行完整 FerryTests，然后独立串行执行三个 UI 方法：

- 浅色：四种结果列表、原生上下文菜单和显式选择状态。
- 深色：相同的四种结果与控件。
- 范围变更：移除收藏或标签后，消息离开列表但已确认回执保留；更改查询会结束选择；取消编辑会留在结果页面；显式回复返回原始消息的编辑器，保留草稿。

Before 仅运行两个列表截图方法，不要求旧版本具备新增的菜单和选择操作。

## 证据与边界

诊断清理使用 `@MainActor override func tearDown() async throws`，使 UI 调用和附件 helper 在 Swift 6 下保持同一 actor 隔离，遵循 [XCTest 生命周期指南](https://developer.apple.com/documentation/xctest/set-up-and-tear-down-state-in-your-tests)。

主要证据目标为八张 Before 列表截图、二十四张 After 列表／菜单／选择截图，以及四张 After 变更／回复检查截图。每个方法还保留结束时的截图与辅助功能树用于故障诊断，这些诊断不会放入公开图库。关闭导航后，编辑器可能恢复键盘焦点；测试验证草稿保留，不强制要求键盘消失。每个主要原生 PNG 都有回执，包含原始附件名、主题、以点计量的窗口大小和实际像素尺寸。源码、工作流、测试数量与 SHA-256 分别记录。

测试通过长按触发现有的 SwiftUI contextMenu。应用保留系统辅助指针行为；本 helper 不声称验证了实体鼠标或触控板。模拟器与单元测试结果也不代表实体设备或跨设备局域网验收。

精简 artifact 仅包含白名单中的合成 PNG／JSON 证据。优先使用 GitHub artifact 上传；有界恢复流通过压缩包 CRC、字节数、源码固定值与逐文件 SHA-256 独立校验。不要通过 MCP 输出 base64 内容。构建失败、缺少测试方法或必要截图时，回执保持不完整；传输成功不等于功能验收。

使用 workflow_dispatch 的角色参数串行执行 Before 和 After。helper 不调用 Git 或 GitHub CLI；Actions 外的仓库操作使用操作者的 novidades.sh 包装器。产品合并、PR 就绪状态、截图发布以及 fork main 的提升仍单独协调。
