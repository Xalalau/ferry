# 紧凑消息输入区：更好地利用书写空间

[English](README.md) | 简体中文

窄输入框处于静止状态时，紧凑输入区为对话留出更多空间。在这一行中隐藏 Send，还会把按钮原本占用的宽度还给消息输入框。激活编辑器后恢复完整的书写行；存在任何附件时，Send 保持可见。原本就能容纳单行布局的宽输入区继续使用既有控件和上下文提示。

## 当前修订：2026-12-15

[查看当前对比和验证概览](2026-12-15/README.zh-Hans.md)。

功能分支的最新提交为 [4f20a83](https://github.com/Xalalau/ferry/commit/4f20a83d24e1f2431dc0c18f1fadb602a4c037d6)，集成后的 main 提交为 [44a6d65](https://github.com/Xalalau/ferry/commit/44a6d65211e77ddb7fd670b84a3da77fa3a18732)。Before 证据归属于实际的上游提交 [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855)。[集成收据](2026-12-15/integration.json) 将记录的源文件输入与功能分支和 main 提交进行核对。

| 输入区状态 | 占位提示 | Send |
| --- | --- | --- |
| 窄布局、已收起且静止，没有附件 | `Message` | 隐藏；占用的宽度交还输入框 |
| 窄布局、已收起，存在任何附件 | `Message` | 可见 |
| 为书写或编辑／操作焦点路径展开 | 既有上下文提示 | 可见 |
| 宽度足够使用正常单行布局 | 既有上下文提示 | 可见 |

既有发送中状态和禁用规则继续生效。添加文件或录音不会自动发送。展开或宽布局中的上下文提示仍会反映普通消息、回复、Agent 输入或附件说明。

## 回收的空间

| 平台与测量配置 | 结果 |
| --- | --- |
| Web，390 × 840 CSS 像素，空输入框且静止，亮色／暗色 | 输入区高度从 106 px 降至 60 px：**为对话释放 46 px 垂直空间** |
| Web，同一紧凑行，比较 Send 隐藏和可见状态 | **行内回收 46 px**：Send 的 42 px 加上 4 px 间距；输入框可用宽度分别为 131 px 和 85 px |
| Android，窄布局原生组件，亮色／暗色 | 隐藏 Send 时，紧凑输入框**横向回收 48 dp** |

展开后恢复完整书写行。Web 的 1280 × 840 宽布局对比仍为 60 px 高，输入框可用宽度为 509 px。这些测量对应记录中的配置；各平台图集分别说明渲染器和适用范围。

## 当前证据与验证

| 平台 | 图集和收据 | 此修订的状态 |
| --- | --- | --- |
| Web | [Before／After 图集](2026-12-15/web/README.zh-Hans.md)、[验证收据](2026-12-15/web/receipts/web-review.zh-Hans.md) | 八个不同的输入区场景均有通过记录：完整执行为 7 项通过、1 项测试同步失败；修正后，受影响场景单独执行通过。另外 11 项测试和调色板检查通过。 |
| Android | [原生图集和收据](2026-12-15/android/README.zh-Hans.md) | main `44a6d65` 上的完整套件通过：**405 项测试、0 失败、0 错误、0 跳过**。Release lint 与构建已通过；lint 记录 0 项 Error/Fatal、42 项 Warning 和 2 项 Hint。 |
| iOS | [实现与验证边界](2026-12-15/ios/README.zh-Hans.md)、[静态审查](2026-12-15/ios/static-review.zh-Hans.md) | **没有为此修订生成新的 iOS 构建、原生测试执行或截图。** 静态审查和已准备的测试单独记录。 |

Web 捕获来自 Chromium 中正式打包的生产界面。Android 捕获在 Robolectric Native Graphics 下使用生产 Compose 组件和原生 EditText。两者均不代表物理设备验收。历史 iOS 模拟器图片保留原始源提交归属，不用于证明此次 Send／占位提示行为。

## 历史证据

较早的概览及其各平台图集和收据继续按原始修订保留：

- [2026-12-12 概览](README.2026-12-12.zh-Hans.md)
- [较早的 Web 图集](web/README.zh-Hans.md)
- [较早的 Android 图集](android/README.zh-Hans.md)
- [较早的 iOS 图集](ios/README.zh-Hans.md)
