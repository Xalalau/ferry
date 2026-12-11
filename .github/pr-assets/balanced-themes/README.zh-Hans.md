# 平衡主题评审图片

> [English](README.md) | 简体中文

当前评审请查看[upstream 到最终实现的比较](upstream-comparison-2026-12-11/README.zh-Hans.md)。该图集的 Before 来自实际 upstream；下方记录保留为历史。

这些图片来自真实应用和合成评审数据。图片分支与实现分支相互独立，不包含私人参考图片、凭据或真实用户内容。

## 来源

| 图片集 | 修改前 | 修改后 | 渲染方式 |
| --- | --- | --- | --- |
| Web | 上游 `3f270fbc5bf554e11168b834762f21c0c4811419` | 独立主题分支 `c8f52f90ed83ded8eb555d27de25ca4aefe44e75` | Chromium 和 Patchright，生产环境内嵌资源 |
| Android | 上游 `3f270fbc5bf554e11168b834762f21c0c4811419` | 主题提交 `6e28784cceed925f278ae09784c0ac6824c1c22b` | Robolectric 4.18.1、SDK 36 Native Graphics，生产 Compose 组件 |
| iOS | 上游 `3f270fbc5bf554e11168b834762f21c0c4811419` | 合并候选提交 `ca063fef6d2a6c9b5be8bf93788763a8c13a6a58` | iOS 26.5 Simulator、iPhone 17 Pro、Xcode 26.6；生产 SwiftUI |

记录的 Web 和 Android 截图提交分别与独立主题分支 `c4a193fa12b537eca39c31f0ed99df0f9fc33cf5` 的对应源码树完全一致。执行结果仍归属于上表中的原始提交。Web 桌面截图尺寸为 1440 × 1000，移动端截图尺寸为 390 × 844。截图使用相同的合成数据和稳定的设置页锚点；不同执行之间的日期与版本标签可能不同。

单独的 `integration/` 目录展示合并候选版本 `a7401a66b7e8192b843a83a40c2868801b95e0fb` 中自动显示的单项导出缩略图。这些图片包含 PR #102 和 #106 的缓存与导出功能，不代表独立主题 PR 新增的行为。最终合并提交 `9513213cc0b590347158577c565c759022db76ab` 的 Web 源码树保持不变。

该最终提交以普通合并方式纳入上游 `6857eaedd5882ba6b7ebdd48e163848283bfe61a`，即已接受的 PR #104。与截图候选提交 `ca063fef6d2a6c9b5be8bf93788763a8c13a6a58` 相比，仅两份对应语言的产品决策文档各改动一行。Web、Android 和 iOS 的完整源码树相同；截图仍归属于实际执行时的提交。

## 原生 iOS 截图来源

六组原生前后对比涵盖浅色和深色下的时间线、设置页及文本编辑器。修改后图片来自合并候选提交，因此也包含分别评审的缓存、查看器、时间线、编辑器和导出功能；它们不代表只构建独立主题分支的结果。

原始浅色基线图片保留自[执行 48673147117](https://github.com/Xalalau/ferry/actions/runs/48673147117)。深色基线图片来自[执行 48686787579](https://github.com/Xalalau/ferry/actions/runs/48686787579)，随后在[执行 48694839959](https://github.com/Xalalau/ferry/actions/runs/48694839959)中恢复，没有重新构建或运行模拟器。两次基线 UI 流程均在后续步骤失败；复用有效原图不等于这些流程通过测试。

修改后图片由[执行 48724453125](https://github.com/Xalalau/ferry/actions/runs/48724453125)收集，工作流提交为 `e008c56e67ffeb3a6df4603306c23482f6e184c3`。[native-validation.json](native-validation.json)记录最终像素测量、实际传输结果以及与较早功能执行的区别。四组 Connect/Send 测量使用原始 PNG 和对应的 XCTest 控件位置附件。用于目视检查的最近邻缩小副本不在此次发布中；这里保留的是原始截图。

[manifest.json](manifest.json) 记录每张图片的源码提交、渲染方式、字节数和 SHA-256。Android Native Graphics 图片并非模拟器或真机截图；任何截图集都不能证明跨设备局域网流程已通过验收。

Android 截图、构建与测试证据：https://github.com/Xalalau/ferry/actions/runs/48676189427
