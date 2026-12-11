# 平衡主题评审图片

> [English](README.md) | 简体中文

这些图片来自真实应用和合成评审数据。图片分支与实现分支相互独立，不包含私人参考图片、凭据或真实用户内容。

## 来源

| 图片集 | 修改前 | 修改后 | 渲染方式 |
| --- | --- | --- | --- |
| Web | 上游 `3f270fbc5bf554e11168b834762f21c0c4811419` | 独立主题分支 `c8f52f90ed83ded8eb555d27de25ca4aefe44e75` | Chromium 和 Patchright，生产环境内嵌资源 |
| Android | 上游 `3f270fbc5bf554e11168b834762f21c0c4811419` | 主题提交 `6e28784cceed925f278ae09784c0ac6824c1c22b` | Robolectric 4.18.1、SDK 36 Native Graphics，生产 Compose 组件 |

Android 截图提交与独立主题分支最新提交的 Android 源码树完全一致。Web 桌面截图尺寸为 1440 × 1000，移动端截图尺寸为 390 × 844。截图使用相同的合成数据和稳定的设置页锚点；不同执行之间的日期与版本标签可能不同。

单独的 `integration/` 目录展示合并候选版本 `a7401a66b7e8192b843a83a40c2868801b95e0fb` 中自动显示的单项导出缩略图。这些图片包含 PR #102 和 #106 的缓存与导出功能，不代表独立主题 PR 新增的行为。

[manifest.json](manifest.json) 记录每张图片的源码提交、渲染方式、字节数和 SHA-256。Android Native Graphics 图片并非模拟器或真机截图；任何截图集都不能证明跨设备局域网流程已通过验收。

Android 截图、构建与测试证据：https://github.com/Xalalau/ferry/actions/runs/48676189427
