# 紧凑消息输入区：与上游对比

> 此为最初紧凑输入区版本的历史证据。下列源提交及测试结果早于 2026-12-15 的 Send 可见性和占位文字修改。请查看[当前审查](README.zh-Hans.md)。

[English](README.2026-12-12.md) | 简体中文

Before 是实际的上游 main 提交 [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855)，不是先前的审查实现。After 是新的紧凑输入区实现。图片均为生产界面的原始捕获，未经合成或修图。图集共有 **88 张对比图片／44 组 Before 与 After**：Web 32 张、Android 28 张、iOS 28 张。为保留来源而保存的重复导出和清理阶段诊断图不计入总数。

## Web 证据

[全部 32 张 Web 截图](web/README.zh-Hans.md) 涵盖亮色和暗色、390 与 1280 CSS 像素、空输入框与多行草稿，以及获焦和静止状态。

Web After 二进制由 [f63aa27](https://github.com/Xalalau/ferry/commit/f63aa276ce872b7deee84d60d201de327ccd61da) 构建，assets 树为 <code>f801f2e8236446425477d0c41afc59831296a64a</code>。两个版本均从干净工作树构建。清单和收据记录源提交、二进制及图片的 SHA-256、组件边框坐标和样式测量。

对比检查了既有颜色、边框、圆角、字体、内边距和控件样式。宽输入区及所有获焦书写状态中的编辑器、控件和输入区矩形均与上游相同；仅窄布局的静止书写行被收起。

| Web 场景，两种主题 | 上游高度 | After 高度 |
| --- | ---: | ---: |
| 窄布局，空输入框，静止 | 106 px | 60 px |
| 窄布局，空输入框，获焦 | 106 px | 106 px |
| 窄布局，三行草稿，静止 | 149 px | 60 px |
| 窄布局，三行草稿，获焦 | 149 px | 149 px |
| 宽布局，空输入框 | 60 px | 60 px |
| 宽布局，三行草稿 | 104 px | 104 px |

渲染器是 Linux Chromium 中的 Ferry 正式嵌入式 Web 界面；窄布局使用手机尺寸视口。Android 图集使用原生生产组件，iOS 图集使用 iPhone Simulator 中的生产应用。各平台分别说明其渲染方式。

## Android 证据

[全部 28 张 Android 捕获](android/README.zh-Hans.md) 对比生产 Compose Composer 和原生 EditText，Before 仍为同一上游基准：每个主题七种状态，宽度为 360dp 和 800dp。

通过审查的 Android 源提交为 [208f638](https://github.com/Xalalau/ferry/commit/208f638ec3bf8e2de6471e7a146ac0ee4d856345)。[CI 48982512378](https://github.com/Xalalau/ferry/actions/runs/48982512378) 的 53 个测试套件、379 项测试、Debug 构建及 lint 均通过且没有错误。获焦、宽布局和重新打开草稿的十组图片与上游逐字节一致。

原生渲染器为 Robolectric 4.18.1 / Android SDK 36 / Native Graphics。捕获运行实际生产组件和 EditText，并非整个应用或物理设备截图。详见保留的[原始收据](android/validation.json)、[已完成的视觉审查](android/visual-review.json)和[图片清单](android/manifest.json)。

## iOS 证据

[全部 28 张 iOS 截图](ios/README.zh-Hans.md) 覆盖每种主题的七个状态，包括窄布局激活、同一三行草稿的失焦／重新获焦，以及横屏宽布局的获焦和静止状态。14 组状态的几何比较全部通过：所有控件尺寸均在一个点的误差范围内一致，获焦和宽布局编辑器的尺寸也一致。全部 28 张原始图片已完成视觉审查；收起的预览仅绘制一行，不露出下一行的残片。

生产源提交为 [1304fa4](https://github.com/Xalalau/ferry/commit/1304fa436644e20849ca13c8530a6db5f860456f)。[After 亮色与暗色](https://github.com/Xalalau/ferry/actions/runs/48996542284) 和 [Before 暗色](https://github.com/Xalalau/ferry/actions/runs/48996067388) 的执行均成功。Before 亮色复用 [48989772024](https://github.com/Xalalau/ferry/actions/runs/48989772024) 中通过的七个场景；该执行随后在暗色登录时失败，因此只接受独立验证通过的亮色结果。[按主题记录的来源](ios/before/provenance.json) 明确保留此区别。最终 Before 暗色和 After 均未触发辅助程序记录的连接超时重试。

[216 项通过的单元测试](https://github.com/Xalalau/ferry/actions/runs/48986049794) 使用完全相同的最终 iOS 源代码，与仅重跑截图的执行分开保留。渲染环境为 iPhone 17 Pro Simulator、iOS 26.5、Xcode 26.6、Dynamic Type Large、标准对比度及英语区域。全屏 PNG 字节及方向元数据保持原样。这些结果覆盖该 Simulator 配置，不代表物理设备或局域网验收。

## 最终集成和 Android Release

[集成源树证明](receipts/integration-equivalence.json) 记录于推进 main 之前，验证独立功能提交 [d492c65](https://github.com/Xalalau/ferry/commit/d492c6523ee2e99b7775d55b2ed1b7b2cce789a4) 和集成提交 [77297c6](https://github.com/Xalalau/ferry/commit/77297c6aa00098bdc8c61e886aa0b5b128406790) 包含经过验证的精确 Web、Android、iOS 源树，并保留各分支历史。

验证完成后，fork main 已快进至该集成提交。独立的[最终 main 验证](receipts/android-release/final-main-verification.json) 确认远程 main 等于 APK 的完整源提交。较早候选产物来源及其待定状态保留为构建时的历史记录。仅属于 fork 的 `compose.xala.yaml` 未改变，也不在独立的上游 PR 中。

[已签名的 Release 构建](https://github.com/Xalalau/ferry/actions/runs/48988238615) 通过全部 376 项仓库测试、Release lint 和构建。签名、对齐、不可调试状态及全部 188 个 Android 源文件输入均已检查。Lint 记录 41 个 warning 和两个 hint，没有 Error／Fatal 项。[原始 Release 收据](receipts/android-release/artifact/)和[产物下载校验和](receipts/android-release/artifact-download.json) 记录测试签名证书及 APK 来源。APK 单独交付，不提交到截图分支。

## 复现与归属

- [Web 源代码及构建收据](receipts/web)
- [图片、矩形和样式对比](web/comparison.json)
- [在 Sandboxd 中使用的捕获及验证脚本](tools)
- [完整 Web／服务端 CI](https://github.com/Xalalau/ferry/actions/runs/48983172688)：307 项 Web 测试、Go 竞态测试、go vet 和仓库检查全部通过

脚本保留捕获时使用的 sandbox 路径。捕获期间没有在运行时修补生产代码，也没有合成或修饰图片。测试消息只存在于隔离的本地服务器中。

## 审查观察

八项针对性 Web 回归测试覆盖了输入区激活、调整尺寸、草稿／选区／输入法连续性、末尾区域的发送跟随，以及延迟读取期间重新打开输入区时保留旧阅读位置。修正阅读位置问题后，完整 Web／服务端 CI 也已通过。另检查了中心指针激活和键盘 Tab。

单独的 Chromium 触摸探针发现，在窄输入框左上角内侧仅 2 px 处触摸时，浏览器原生落点校正可能选择相邻的到期控件。移除预览遮罩后结果相同；中心及各边中点仍可激活编辑器，编辑器的 DOM 命中矩形未变。
