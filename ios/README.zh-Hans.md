# iOS 紧凑消息输入栏：上游与改动后的对比

> **历史证据：2026-12-12。** 本图集早于 Send 可见性与 Message 占位文字的细化修改；测试和截图仅属于下文标明的源版本。当前变更见 [2026-12-15 审查](../2026-12-15/README.zh-Hans.md)。

[English](README.md)

图库包含 **28 张原生对比截图**：每个应用源码在浅色和深色中各有七个状态。Before 是未经修改的上游版本。After 在窄屏未聚焦时将输入栏收起为单排控件，聚焦后恢复原来的输入区域。宽屏布局、配色、控件、字体和边框仍以原有设计为准。

## 精确源码与已执行检查

| 证据 | 精确应用源码 | 原生执行及接受的范围 |
| --- | --- | --- |
| Before 浅色 | [max1874/ferry `ce377d0`](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855) | [浅色流程通过，共七个场景](https://github.com/Xalalau/ferry/actions/runs/48989772024)；该执行后来因深色连接超时而整体失败。仅复用独立核验通过的浅色结果。 |
| Before 深色 | 相同的未修改上游提交 | [深色流程通过，共七个场景](https://github.com/Xalalau/ferry/actions/runs/48996067388) |
| After 浅色与深色 | [Xalalau/ferry `1304fa4`](https://github.com/Xalalau/ferry/commit/1304fa436644e20849ca13c8530a6db5f860456f) | [两个截图流程通过，共十四个场景](https://github.com/Xalalau/ferry/actions/runs/48996542284) |
| After 单元回归 | 相同 After 提交及 iOS 树 | [216 个单元测试通过](https://github.com/Xalalau/ferry/actions/runs/48986049794)；复用原执行结果，本次截图重试没有重新执行这些测试。 |

四个所选截图方法和单独记录的单元测试均通过，无失败或跳过的方法。这**不表示**将之前整体失败的执行改标为全部通过。原始结果及深色失败诊断保留在[浅色来源的原始包](before/runs/light/)中。[unit-regression](unit-regression/) 保留原始单元测试汇总、源码清单和明确列出的子集记录。

两种应用源码均使用 `macos-26-intel` 上的 Xcode 26.6、iPhone 17 Pro / iOS 26.5 模拟器、Large 动态字体、标准对比度和英语区域。每台托管机器每次只运行一个模拟器及一个原生构建或测试命令。Before 和 After 可使用独立托管机器；同一台机器内部不存在并发原生工作。Go 服务及所有消息均为一次性合成数据。

Before 浅色使用工具提交 `e234df3dd0619f259179f93e99d5c342932154b8`；Before 深色使用 `554cf5a90bf0d9b6d70f0b92f5eb1d2095e197e3`；After 使用 `7b85f314f80c75dbf26bf6d9e4b00b2cf50323e0`。[截图核心核验](verification/capture-core-equivalence.json) 确认流程操作、布局与草稿断言、全屏截图及原生交互辅助函数逐字节相同，测试数据生成工具也相同。后续工具仅在精确原生错误“The request timed out.”出现时，允许额外点击一次普通 Connect，并在覆盖和诊断记录中保存 `connection_timeout_retries`；不重试任何输入栏断言或截图。Before 深色和 After 使用完全相同的 Swift 截图代码。

流程检查实际输入框及按钮矩形、键盘状态，以及失焦、重新聚焦和旋转前后的完整草稿。每个对应状态的按钮尺寸与上游相差不超过一点；聚焦及宽屏输入框尺寸也保持一致。最后的宽屏未聚焦状态先在竖屏通过原有时间线手势关闭键盘，再返回横屏，因为短横屏与键盘并存时，用于失焦的懒加载消息行不在可访问区域内。

## 人工检查与来源

已人工查看全部 28 张图库视图。After 的紧凑草稿仅在原有垂直内边距之间绘制一行；聚焦时恢复原来的多行输入区域。图片来自 `XCUIScreen.main.screenshot()`，显示方向和宽高比均与原生窗口核对。原始 PNG 字节及方向元数据未修图、重建或缩放。检查使用的局部裁剪不包含在此包中。状态栏时间固定为 9:41；消息时间来自测试数据创建时刻，两次执行可能不同。

原始 iOS 源文件及工具哈希均独立与精确 Git 存档比较。[Before 来源记录](before/provenance.json) 按主题标明执行来源。图库标准文件位于 `before/attachments/` 和 `after/attachments/`。两个原始 Before 包保留在 `before/runs/`，包含未修改的记录、重复的来源文件及失败诊断。这些原始重复副本和五张清理诊断图**不属于额外图库示例**。After 目录保留完整导出包。独立核验、原执行状态及[逐对 SHA-256 记录](verification/paired-review.json) 位于 [verification](verification/) 中。

After iOS 树为 `d1cc7719b65885b0e0a9e4af842aac420b0c4d2a`。通过树哈希一致，可将已验证原生源码对应到集成提交。这些截图仅验证上述模拟器配置，不构成真机、硬件键盘、指针或所有辅助功能配置的认证。

## 浅色

| 状态 | 上游 Before | 改动后 After |
| --- | --- | --- |
| 窄屏、空白、未聚焦 | <a href="before/attachments/before-light-narrow-empty-idle.png"><img src="before/attachments/before-light-narrow-empty-idle.png" width="240" alt="before light narrow-empty-idle"></a> | <a href="after/attachments/after-light-narrow-empty-idle.png"><img src="after/attachments/after-light-narrow-empty-idle.png" width="240" alt="after light narrow-empty-idle"></a> |
| 窄屏、空白、已聚焦 | <a href="before/attachments/before-light-narrow-empty-focused.png"><img src="before/attachments/before-light-narrow-empty-focused.png" width="240" alt="before light narrow-empty-focused"></a> | <a href="after/attachments/after-light-narrow-empty-focused.png"><img src="after/attachments/after-light-narrow-empty-focused.png" width="240" alt="after light narrow-empty-focused"></a> |
| 窄屏、三行草稿、已聚焦 | <a href="before/attachments/before-light-narrow-draft-focused.png"><img src="before/attachments/before-light-narrow-draft-focused.png" width="240" alt="before light narrow-draft-focused"></a> | <a href="after/attachments/after-light-narrow-draft-focused.png"><img src="after/attachments/after-light-narrow-draft-focused.png" width="240" alt="after light narrow-draft-focused"></a> |
| 窄屏、相同草稿、未聚焦 | <a href="before/attachments/before-light-narrow-draft-idle.png"><img src="before/attachments/before-light-narrow-draft-idle.png" width="240" alt="before light narrow-draft-idle"></a> | <a href="after/attachments/after-light-narrow-draft-idle.png"><img src="after/attachments/after-light-narrow-draft-idle.png" width="240" alt="after light narrow-draft-idle"></a> |
| 窄屏、相同草稿、再次聚焦 | <a href="before/attachments/before-light-narrow-draft-refocused.png"><img src="before/attachments/before-light-narrow-draft-refocused.png" width="240" alt="before light narrow-draft-refocused"></a> | <a href="after/attachments/after-light-narrow-draft-refocused.png"><img src="after/attachments/after-light-narrow-draft-refocused.png" width="240" alt="after light narrow-draft-refocused"></a> |
| 宽屏横向、相同草稿、已聚焦 | <a href="before/attachments/before-light-wide-draft-focused.png"><img src="before/attachments/before-light-wide-draft-focused.png" width="360" alt="before light wide-draft-focused"></a> | <a href="after/attachments/after-light-wide-draft-focused.png"><img src="after/attachments/after-light-wide-draft-focused.png" width="360" alt="after light wide-draft-focused"></a> |
| 宽屏横向、相同草稿、未聚焦 | <a href="before/attachments/before-light-wide-draft-idle.png"><img src="before/attachments/before-light-wide-draft-idle.png" width="360" alt="before light wide-draft-idle"></a> | <a href="after/attachments/after-light-wide-draft-idle.png"><img src="after/attachments/after-light-wide-draft-idle.png" width="360" alt="after light wide-draft-idle"></a> |

## 深色

| 状态 | 上游 Before | 改动后 After |
| --- | --- | --- |
| 窄屏、空白、未聚焦 | <a href="before/attachments/before-dark-narrow-empty-idle.png"><img src="before/attachments/before-dark-narrow-empty-idle.png" width="240" alt="before dark narrow-empty-idle"></a> | <a href="after/attachments/after-dark-narrow-empty-idle.png"><img src="after/attachments/after-dark-narrow-empty-idle.png" width="240" alt="after dark narrow-empty-idle"></a> |
| 窄屏、空白、已聚焦 | <a href="before/attachments/before-dark-narrow-empty-focused.png"><img src="before/attachments/before-dark-narrow-empty-focused.png" width="240" alt="before dark narrow-empty-focused"></a> | <a href="after/attachments/after-dark-narrow-empty-focused.png"><img src="after/attachments/after-dark-narrow-empty-focused.png" width="240" alt="after dark narrow-empty-focused"></a> |
| 窄屏、三行草稿、已聚焦 | <a href="before/attachments/before-dark-narrow-draft-focused.png"><img src="before/attachments/before-dark-narrow-draft-focused.png" width="240" alt="before dark narrow-draft-focused"></a> | <a href="after/attachments/after-dark-narrow-draft-focused.png"><img src="after/attachments/after-dark-narrow-draft-focused.png" width="240" alt="after dark narrow-draft-focused"></a> |
| 窄屏、相同草稿、未聚焦 | <a href="before/attachments/before-dark-narrow-draft-idle.png"><img src="before/attachments/before-dark-narrow-draft-idle.png" width="240" alt="before dark narrow-draft-idle"></a> | <a href="after/attachments/after-dark-narrow-draft-idle.png"><img src="after/attachments/after-dark-narrow-draft-idle.png" width="240" alt="after dark narrow-draft-idle"></a> |
| 窄屏、相同草稿、再次聚焦 | <a href="before/attachments/before-dark-narrow-draft-refocused.png"><img src="before/attachments/before-dark-narrow-draft-refocused.png" width="240" alt="before dark narrow-draft-refocused"></a> | <a href="after/attachments/after-dark-narrow-draft-refocused.png"><img src="after/attachments/after-dark-narrow-draft-refocused.png" width="240" alt="after dark narrow-draft-refocused"></a> |
| 宽屏横向、相同草稿、已聚焦 | <a href="before/attachments/before-dark-wide-draft-focused.png"><img src="before/attachments/before-dark-wide-draft-focused.png" width="360" alt="before dark wide-draft-focused"></a> | <a href="after/attachments/after-dark-wide-draft-focused.png"><img src="after/attachments/after-dark-wide-draft-focused.png" width="360" alt="after dark wide-draft-focused"></a> |
| 宽屏横向、相同草稿、未聚焦 | <a href="before/attachments/before-dark-wide-draft-idle.png"><img src="before/attachments/before-dark-wide-draft-idle.png" width="360" alt="before dark wide-draft-idle"></a> | <a href="after/attachments/after-dark-wide-draft-idle.png"><img src="after/attachments/after-dark-wide-draft-idle.png" width="360" alt="after dark wide-draft-idle"></a> |

## 之前的执行与复用

- [48979504514](https://github.com/Xalalau/ferry/actions/runs/48979504514)：产品构建前发生 Go 代理传输超时；工具增加官方 direct 回退，并在启动模拟器前构建服务。
- [48979510881](https://github.com/Xalalau/ferry/actions/runs/48979510881)：环境设置阶段取消，未进入原生准备。
- [48981057924](https://github.com/Xalalau/ferry/actions/runs/48981057924)：构建和 216 个单元测试通过，但最后的横屏失焦步骤无法找到懒加载消息行。12 张部分截图发现下一行文字露出的绘制问题。产品提交 `1304fa4` 修复裁剪；流程改为先在竖屏失焦再返回横屏。这些图片不作为最终图库证据。
- [48986049794](https://github.com/Xalalau/ferry/actions/runs/48986049794)：216 个单元测试、两个 UI 流程及源码完整性检查通过。竖屏检查确认绘制修复，但应用元素截图 API 截断横屏图片。本包仅复用独立核验的单元测试结果；最终图库使用全屏 API 及方向检查。
- [48989772024](https://github.com/Xalalau/ferry/actions/runs/48989772024)：七个浅色场景通过，全屏图片正确。后续深色连接在进入输入栏前超时。仅复用浅色，保留原始来源和整体失败状态。深色来自相同未修改上游提交的单独执行。
- [48996129684](https://github.com/Xalalau/ferry/actions/runs/48996129684)：仍为 pending、尚无作业启动时取消。替代的 After 使用独立托管机器，同时保持每台机器内部的原生工作串行。
