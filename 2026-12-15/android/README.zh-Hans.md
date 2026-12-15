# Android — 为紧凑输入栏腾出更多空间

[English](README.md) | 简体中文

窄布局中静止的输入栏在隐藏 Send 时，为**原生编辑器归还 48 px**：同一个 360dp 紧凑行中，**没有附件时分配宽度为 116 px，Send 可见时为 68 px**。聚焦编辑器会恢复完整输入行和 Send。任何排队中或准备中的附件都会保留 Send；正常宽布局也保留行内编辑器和 Send。

这里共有 **12 张未经修改的原生组件截图**：两张真实的上游 Before 和十张当前 After。Before/After 仅配对比较浅色与深色下空白、未聚焦的 360dp 状态。其余 After 图片展示当前草稿、展开、附件和宽布局状态，不与旧图库中的三行草稿配对。

## 精确源码与渲染器

| 用途 | 源码 |
|---|---|
| Before，未经修改的上游 | [max1874/ferry `ce377d0795f7665b83c8f5d5a668a06484d04855`](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855) |
| 当前 PR 源码参考 | [Xalalau/ferry `4f20a83d24e1f2431dc0c18f1fadb602a4c037d6`](https://github.com/Xalalau/ferry/commit/4f20a83d24e1f2431dc0c18f1fadb602a4c037d6) |
| After 截图与当前 Android 执行 | 已集成的 main [Xalalau/ferry `44a6d65211e77ddb7fd670b84a3da77fa3a18732`](https://github.com/Xalalau/ferry/commit/44a6d65211e77ddb7fd670b84a3da77fa3a18732)，Android 树为 `76a97042a5d740a6107142c5fbe8979df49b86f8` |

After 证据验证的是上述已集成 main 源码。PR 的完整 Android 树为 `e2fbb1e52deb36045fa1110b2c970f430ae79766`；这里没有将两个完整 Android 树表述为相同。

渲染器为 **Robolectric 4.18.1 / Android SDK 36 / Native Graphics**，运行生产 Compose `Composer` 和真实原生 `EditText`。宿主使用 `w1000dp-h1400dp-mdpi`、正常字体缩放 1，以及明确指定的浅色／深色主题。mdpi 下这些截图每个 dp 对应一个像素。输入栏本身宽 360dp 或 800dp。截图范围是输入栏子树，包含现有说明页脚及排队文件面板，不是整个应用、模拟器屏幕或真机截图。PNG 像素没有修图、重建或缩放。

两张 Before PNG 来自保留的[上游截图运行](https://github.com/Xalalau/ferry/actions/runs/48982512378)。[基准等价性记录](baseline-equivalence.json) 保存其精确哈希、源码、测试环境及一致的空白状态输入。其历史运行不能代替当前测试，也不能用来验证旧候选 APK。

## 空间如何分配

[原生编辑器测量](after/android-composer-measurements.json) 记录了浅色与深色中相同的数值：18 px 文字、字体缩放 1、空白且未聚焦的紧凑编辑器，以及单行视口。下列编辑器宽度包含现有原生内边距。

| 当前 360dp 紧凑状态 | 浅色编辑器宽度 | 深色编辑器宽度 | Send |
|---|---:|---:|---|
| 没有附件 | 116 px | 116 px | 隐藏，不留占位 |
| 附件已排队 | 68 px | 68 px | 可见 |
| 隐藏 Send 后回收的空间 | **48 px** | **48 px** | 按钮的实际宽度 |

宽度收益发生在紧凑行内部。展开的编辑器会使用完整可用输入行；这里不声称紧凑输入框比展开后的输入框更宽。窄／宽布局判定仍采用包含 Send 的完整控件测量，因此回收其宽度不会导致布局反复切换。

从 PNG 文件头读取的完整子树截图尺寸如下：

| 场景 | 浅色截图 | 深色截图 | 包含的状态 |
|---|---:|---:|---|
| Before，空白且未聚焦 | 360 × 160 px | 360 × 160 px | 上游输入行及控件 |
| After，空白且收起 | 360 × 104 px | 360 × 104 px | 单排紧凑控件 |
| After，收起的草稿 | 360 × 104 px | 360 × 104 px | 通过单行视口显示现有草稿 |
| After，展开的草稿 | 360 × 181 px | 360 × 181 px | 当前两行草稿及下方控件 |
| After，附件 | 360 × 222 px | 360 × 222 px | 排队文件面板和紧凑控件行 |
| After，宽布局 | 800 × 104 px | 800 × 104 px | 行内编辑器及可见 Send |

一致的空白状态配对为对话归还 **56 px 垂直空间**：160 − 104 px。这些是包含页脚的完整截图高度，不是单独测量的编辑器高度。181 px 的展开场景包含当前两行草稿；222 px 的附件场景包含队列。两者都不与旧草稿场景比较，也不被描述成更高的空白输入栏。

## 空白静止状态 — 真实 Before 与当前 After

| 主题 | Before：未经修改的上游，360dp | After：当前紧凑状态，360dp |
|---|---|---|
| 浅色 | ![浅色上游空白输入栏，Send 可见](before/android-compact-composer-narrow-idle-light.png) | ![浅色紧凑空白输入栏，显示 Message 且不留 Send 占位](after/android-composer-compact-light.png) |
| 深色 | ![深色上游空白输入栏，Send 可见](before/android-compact-composer-narrow-idle-dark.png) | ![深色紧凑空白输入栏，显示 Message 且不留 Send 占位](after/android-composer-compact-dark.png) |

当前紧凑提示的字面内容为 `Message`。附件、有效期、相机和语音控件保留现有的原生字体与间距，仍然可用。

## 当前状态序列

| 状态 | 浅色 | 深色 |
|---|---|---|
| 收起的草稿 — 相同草稿，单行预览，隐藏 Send | ![浅色收起的草稿](after/android-composer-compact-draft-light.png) | ![深色收起的草稿](after/android-composer-compact-draft-dark.png) |
| 展开 — 聚焦后恢复输入行和 Send | ![浅色展开的草稿及 Send](after/android-composer-expanded-light.png) | ![深色展开的草稿及 Send](after/android-composer-expanded-dark.png) |
| 附件 — 无需聚焦编辑器，Send 即重新出现 | ![浅色排队附件及可见 Send](after/android-composer-attachment-light.png) | ![深色排队附件及可见 Send](after/android-composer-attachment-dark.png) |
| 宽布局 — 现有行内布局保留 Send | ![浅色宽输入栏及 Send](after/android-composer-wide-light.png) | ![深色宽输入栏及 Send](after/android-composer-wide-dark.png) |

在带附件的 360dp 状态中，原生提示仍然严格为 `Message`，但 68 px 的编辑器分配宽度使它在这些截图中可见地截成 **`Mess`**。现有字体和原生内边距得到保留。这是实际渲染结果，不是另一种占位文字，也不是修图。展开与宽布局保留现有上下文提示；上面的宽布局示例包含草稿。

[原始截图哈希与尺寸](images.json) 记录展示的全部 12 张 PNG。

## 已执行检查与限制

当前集成 main 的 Android 套件完成 **405 个测试，0 个失败、0 个错误、0 个跳过**，已从 XML 报告确认。[最终验证记录](receipts/android-final-validation.json) 保存源码和执行来源。Release lint 和 APK 构建也已通过。Lint 记录 **0 项 Error/Fatal、42 项 Warning 和 2 项 Hint**；这些检查结果与通过的单元套件和组件截图分别保留。

已独立检查签名审阅版 APK：包名/版本元数据、不可调试的 Release 清单、APK Signature Scheme v2、支持 16 KiB 的 ZIP 对齐以及 SHA-256 均与最终记录一致。构建前后全部 194 个 Android 源码输入都与固定的 main 一致。临时签名密钥已删除。此 APK 为审阅版本，不包含在公开证据分支中。

[键盘轨迹](receipts/android-composer-keyboard.json) 记录真实 Tab 导航依次经过前置控件、Camera、Voice 和 Send。整个导航过程中原生编辑器已失焦，草稿保持不变，Enter 恰好产生一次确认发送，之后草稿为空。套件还覆盖宽度回收、稳定的完整控件布局边界、附件／准备／移除、重试、指针按住与取消、草稿／选区／IME 连续性，以及两种主题。

截图和测试验证的是此原生组件配置。它们不构成真机验收，也不涵盖所有键盘或辅助功能设置，更不代表新的 iOS 执行。单独的[当前审查](../README.zh-Hans.md) 记录其他平台及最终产物状态。
