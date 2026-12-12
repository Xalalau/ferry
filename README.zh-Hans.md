# 紧凑消息输入区：与上游对比

[English](README.md) | 简体中文

Before 是实际的上游 main 提交 [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855)，不是先前的审查实现。After 是新的紧凑输入区实现。图片均为生产界面的原始捕获，未经合成或修图。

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

渲染器是 Linux Chromium 中的 Ferry 正式嵌入式 Web 界面；窄布局使用手机尺寸视口。这些是浏览器截图，不是 Android 或 iOS 原生截图。下方 Android 图集使用原生生产组件；iOS 图集将在剩余 UI 检查及视觉审查完成后加入。

## Android 证据

[全部 28 张 Android 捕获](android/README.zh-Hans.md) 对比生产 Compose Composer 和原生 EditText，Before 仍为同一上游基准：每个主题七种状态，宽度为 360dp 和 800dp。

通过审查的 Android 源提交为 [208f638](https://github.com/Xalalau/ferry/commit/208f638ec3bf8e2de6471e7a146ac0ee4d856345)。[CI 48982512378](https://github.com/Xalalau/ferry/actions/runs/48982512378) 的 53 个测试套件、379 项测试、Debug 构建及 lint 均通过且没有错误。获焦、宽布局和重新打开草稿的十组图片与上游逐字节一致。

原生渲染器为 Robolectric 4.18.1 / Android SDK 36 / Native Graphics。捕获运行实际生产组件和 EditText，并非整个应用或物理设备截图。详见保留的[原始收据](android/validation.json)、[已完成的视觉审查](android/visual-review.json)和[图片清单](android/manifest.json)。

[集成源树证明](receipts/integration-equivalence.json) 验证独立功能分支和 fork 集成候选均含有正在验证的精确 Web、Android 和 iOS 源树。推进 main 仍以其余 CI 结果为前提。

## 复现与归属

- [Web 源代码及构建收据](receipts/web)
- [图片、矩形和样式对比](web/comparison.json)
- [在 Sandboxd 中使用的捕获及验证脚本](tools)
- [完整 Web／服务端 CI](https://github.com/Xalalau/ferry/actions/runs/48983172688)：307 项 Web 测试、Go 竞态测试、go vet 和仓库检查全部通过

脚本保留捕获时使用的 sandbox 路径。捕获期间没有在运行时修补生产代码，也没有合成或修饰图片。测试消息只存在于隔离的本地服务器中。

## 审查观察

八项针对性 Web 回归测试覆盖了输入区激活、调整尺寸、草稿／选区／输入法连续性、末尾区域的发送跟随，以及延迟读取期间重新打开输入区时保留旧阅读位置。修正阅读位置问题后，完整 Web／服务端 CI 也已通过。另检查了中心指针激活和键盘 Tab。

单独的 Chromium 触摸探针发现，在窄输入框左上角内侧仅 2 px 处触摸时，浏览器原生落点校正可能选择相邻的到期控件。移除预览遮罩后结果相同；中心及各边中点仍可激活编辑器，编辑器的 DOM 命中矩形未变。
