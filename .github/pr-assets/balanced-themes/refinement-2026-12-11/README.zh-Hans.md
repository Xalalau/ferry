# 精细调整后的主题 — 2026 年 12 月 11 日

> 此处为中间主题版本的历史比较。正确的 upstream 基线及当前评审请查看 [upstream 到最终实现的图集](../upstream-comparison-2026-12-11/README.zh-Hans.md)。

> [English](README.md) | 简体中文

本组证据比较首版平衡主题与 [PR #108](https://github.com/max1874/ferry/pull/108) 中的最终调整。所有图片都是使用合成数据生成的真实应用或生产组件截图。[上一组比较](../README.zh-Hans.md) 保留原始来源和结果。

## 来源与范围

| 平台 | 调整前 | 调整后 | 渲染环境 |
| --- | --- | --- | --- |
| Web | 502ec200e681c87eea91f70b2c20f9cc28188fd1 | 4a0c2a12a9810a263dcb8234e38cb9d513792b2d | Alpine Linux 上的 Chromium 158.0.8127.107；Playwright 1.65.2；真实 Go 服务器和内嵌生产资源 |
| Android | c4a193fa12b537eca39c31f0ed99df0f9fc33cf5 | e889eac684d1fddd90e862de58e62ef64e4ef226 | Robolectric 4.18.1、SDK 36 Native Graphics；生产 Compose 组件 |
| iOS | ca063fef6d2a6c9b5be8bf93788763a8c13a6a58 | b08d98968705ebae18c9348efaa1caf7b98b046a | Xcode 26.6；iOS 26.5 Simulator；iPhone 17 Pro；生产 SwiftUI |

最终独立视觉分支的提交为 **767da715e116985e869858b138349c293c4ca4c1**；fork 集成提交为 **b08d98968705ebae18c9348efaa1caf7b98b046a**。两者的完整应用源码树相同，差别仅为 fork 专用 Compose 配置和固定版本的 Web CI runner。完整 Web 树与截图来源 4a0c2a1 相同，Android 树与执行来源 e889eac 相同，iOS 树与执行来源 b08d989 相同。后续跟进保留各平台真实来源，不会将旧结果重新标记为新执行。[source-provenance.json](source-provenance.json) 记录准确的源码树标识、保留的祖先关系和 fork 专用路径。

验证期间，upstream 在 bb9542c4a40dd1cc179cfa3e979c01d271252a7e 接受了 [#107](https://github.com/max1874/ferry/pull/107)。唯一变化是固定 Web CI runner，而集成版本已包含逐字节相同的 workflow。应用源码与记录的执行标识不变。来源记录区分此前已合并的 upstream 提交和这次后续观察。

Web 调整前的 502ec20 是首版视觉实现与当时 upstream 的普通合并；前后截图使用相同 fixture 和视口。Android 对两个生产版本运行相同截图 fixture，不修改 baseline 的生产文件。合成内容和场景状态相互对应；不同时次的时钟、消息时间和版本标签可能不同。

iOS 调整前图片逐字节复用成功的[运行 48724453125](https://github.com/Xalalau/ferry/actions/runs/48724453125)。其主题、TimelineView 和输入区定义与调整前状态一致；完整旧 iOS 源码树不同，因为 upstream 随后接受了图片缓存修复。图片继续标注为 ca063fef，不能视为新执行的结果。[调整前源码比较](ios/before-source-equivalence.json) 记录 11 个相同的视觉定义文件，以及缓存、客户端、模型和测试中的全部 6 个变化路径；这并不表示整个旧应用的行为等价。

## 验证

- **Web：**15 个界面用例、25 个图库/导出用例和 13 个图片缓存/设置用例全部通过，无失败或跳过。Go 测试与 go vet 通过。前后截图流程产生 **26 对图片**，没有页面错误或横向溢出，覆盖 1280 × 840、390 × 844 和 320 × 760 视口；检查草稿、编辑器实例、可见键盘焦点和无内框的输入区。
- **Android：**[运行 48786332744](https://github.com/Xalalau/ferry/actions/runs/48786332744) 通过 baseline **7/7** 个截图测试、候选版本 50 个测试套件中的 **349/349** 个测试、lint 和 assembleDebug。没有失败、错误或跳过。Lint 有 40 个 Warning 和 2 个 Hint，没有 Error/Fatal。独立核对了产物 SHA256SUMS 中的全部 107 项。Android 子目录发布 **20 张调整前和 31 张调整后 PNG：20 对图片以及 11 张仅候选版本的截图**。
- **iOS：**[运行 48799334776](https://github.com/Xalalau/ferry/actions/runs/48799334776) 通过候选版本构建、两个自适应颜色/边界测试、一个生产 TagPills 渲染测试以及全部三个串行 UI 流程，无失败或跳过。验证涵盖手动浅色/深色、System 覆盖关系、重启持久化、草稿/队列保留和 Increase Contrast。六个外观检查覆盖两种主题下的静止、聚焦及有队列输入区；对 PNG 独立重采样重现了每个原生中位数。最终图片集包含 16 张应用截图、2 张原生标签色样图和 11 个测量 JSON。全部 43 个载荷文件和压缩包清单均已核验。
- **设计参考：**调色板检查器及其回归测试通过，覆盖 16 个公共角色、12 个 Web 角色、48 个 Material3 映射和两种文档语言。仓库规则、diff 空白检查和 164 个相对文档链接通过。

首次 Android [运行 48784961007](https://github.com/Xalalau/ferry/actions/runs/48784961007) 在新的按钮焦点 fixture 仍处于触摸模式时正确失败。跟进修改先进入键盘模式、同步 Compose，并在切换主题前确认初始焦点。所有断言保留，生产代码未改变。最终成功执行与该失败尝试分别记录。

首次 iOS 调整[运行 48785261834](https://github.com/Xalalau/ferry/actions/runs/48785261834) 的六个功能/渲染测试通过，但视觉检查拒绝了深色主题中仍为浅色的输入区。跟进修改将现有焦点样式放到 Liquid Glass 之前；最终原生图片确认整个输入区的主题正确、外层焦点可见，内部编辑器透明且无边框。中间一次[测试工具构建](https://github.com/Xalalau/ferry/actions/runs/48797184273) 因新像素采样表达式触发 Swift 类型检查时间限制而停止；明确的 Double 中间变量解决了编译问题，生产源码、采样区域和阈值均未改变。各次尝试在记录中保留各自结果。

### Web 实际合成颜色测量

下表是各采样组中的最低值，不能证明所有可能界面状态均已达标。检查使用未四舍五入的数值。

| 采样组 | 浅色 | 深色 |
| --- | ---: | ---: |
| 消息文本/链接 | 6.032592570859418 | 6.9486526508281266 |
| 附件次要文本 | 5.394533092210202 | 6.407286150323468 |
| 标签文字 | 4.77073290383409 | 5.842371141626128 |
| 自定义焦点指示 | 7.078562499496731 | 7.942114158780668 |

各平台清单记录每张图片的来源、尺寸、字节数和 SHA-256。[manifest.json](manifest.json) 覆盖整个发布集。详细记录：[Web](web/manifest.json)、[Android](android/validation.json)、[iOS](ios/validation.json)。

## 对比图库

| 场景 | 调整前 | 调整后 |
| --- | --- | --- |
| Web · 浅色菜单选中 | <img src="web/before/light-03-expiry-selection.png" width="340" alt="Web · 浅色菜单选中 — before"> | <img src="web/after/light-03-expiry-selection.png" width="340" alt="Web · 浅色菜单选中 — after"> |
| Web · 深色设置 | <img src="web/before/dark-07-settings.png" width="340" alt="Web · 深色设置 — before"> | <img src="web/after/dark-07-settings.png" width="340" alt="Web · 深色设置 — after"> |
| Web · 深色窄屏布局 | <img src="web/before/dark-13-narrow-timeline.png" width="340" alt="Web · 深色窄屏布局 — before"> | <img src="web/after/dark-13-narrow-timeline.png" width="340" alt="Web · 深色窄屏布局 — after"> |
| Android · 浅色选中状态 | <img src="android/before/android-theme-settings-choice-menu-light.png" width="340" alt="Android · 浅色选中状态 — before"> | <img src="android/after/android-theme-settings-choice-menu-light.png" width="340" alt="Android · 浅色选中状态 — after"> |
| Android · 深色设置 | <img src="android/before/android-theme-settings-preview-dark.png" width="340" alt="Android · 深色设置 — before"> | <img src="android/after/android-theme-settings-preview-dark.png" width="340" alt="Android · 深色设置 — after"> |
| Android · 深色消息与发送队列 | <img src="android/before/android-theme-messages-queue-dark.png" width="340" alt="Android · 深色消息与发送队列 — before"> | <img src="android/after/android-theme-messages-queue-dark.png" width="340" alt="Android · 深色消息与发送队列 — after"> |
| iOS · 浅色时间线与输入区 | <img src="ios/before/light-timeline.png" width="340" alt="iOS · 浅色时间线与输入区 — before"> | <img src="ios/after/light-timeline.png" width="340" alt="iOS · 浅色时间线与输入区 — after"> |
| iOS · 深色时间线与输入区 | <img src="ios/before/dark-timeline.png" width="340" alt="iOS · 深色时间线与输入区 — before"> | <img src="ios/after/dark-timeline.png" width="340" alt="iOS · 深色时间线与输入区 — after"> |

### 完整截图索引

#### Web

| 文件 | 调整前 | 调整后 |
| --- | --- | --- |
| dark-01-timeline.png | [before](web/before/dark-01-timeline.png) | [after](web/after/dark-01-timeline.png) |
| dark-02-composer-focus.png | [before](web/before/dark-02-composer-focus.png) | [after](web/after/dark-02-composer-focus.png) |
| dark-03-expiry-selection.png | [before](web/before/dark-03-expiry-selection.png) | [after](web/after/dark-03-expiry-selection.png) |
| dark-04-action-menu.png | [before](web/before/dark-04-action-menu.png) | [after](web/after/dark-04-action-menu.png) |
| dark-05-message-menu.png | [before](web/before/dark-05-message-menu.png) | [after](web/after/dark-05-message-menu.png) |
| dark-06-queue.png | [before](web/before/dark-06-queue.png) | [after](web/after/dark-06-queue.png) |
| dark-07-settings.png | [before](web/before/dark-07-settings.png) | [after](web/after/dark-07-settings.png) |
| dark-08-settings-sending.png | [before](web/before/dark-08-settings-sending.png) | [after](web/after/dark-08-settings-sending.png) |
| dark-09-field-focus.png | [before](web/before/dark-09-field-focus.png) | [after](web/after/dark-09-field-focus.png) |
| dark-10-dialog.png | [before](web/before/dark-10-dialog.png) | [after](web/after/dark-10-dialog.png) |
| dark-11-mobile-timeline.png | [before](web/before/dark-11-mobile-timeline.png) | [after](web/after/dark-11-mobile-timeline.png) |
| dark-12-mobile-composer-focus.png | [before](web/before/dark-12-mobile-composer-focus.png) | [after](web/after/dark-12-mobile-composer-focus.png) |
| dark-13-narrow-timeline.png | [before](web/before/dark-13-narrow-timeline.png) | [after](web/after/dark-13-narrow-timeline.png) |
| light-01-timeline.png | [before](web/before/light-01-timeline.png) | [after](web/after/light-01-timeline.png) |
| light-02-composer-focus.png | [before](web/before/light-02-composer-focus.png) | [after](web/after/light-02-composer-focus.png) |
| light-03-expiry-selection.png | [before](web/before/light-03-expiry-selection.png) | [after](web/after/light-03-expiry-selection.png) |
| light-04-action-menu.png | [before](web/before/light-04-action-menu.png) | [after](web/after/light-04-action-menu.png) |
| light-05-message-menu.png | [before](web/before/light-05-message-menu.png) | [after](web/after/light-05-message-menu.png) |
| light-06-queue.png | [before](web/before/light-06-queue.png) | [after](web/after/light-06-queue.png) |
| light-07-settings.png | [before](web/before/light-07-settings.png) | [after](web/after/light-07-settings.png) |
| light-08-settings-sending.png | [before](web/before/light-08-settings-sending.png) | [after](web/after/light-08-settings-sending.png) |
| light-09-field-focus.png | [before](web/before/light-09-field-focus.png) | [after](web/after/light-09-field-focus.png) |
| light-10-dialog.png | [before](web/before/light-10-dialog.png) | [after](web/after/light-10-dialog.png) |
| light-11-mobile-timeline.png | [before](web/before/light-11-mobile-timeline.png) | [after](web/after/light-11-mobile-timeline.png) |
| light-12-mobile-composer-focus.png | [before](web/before/light-12-mobile-composer-focus.png) | [after](web/after/light-12-mobile-composer-focus.png) |
| light-13-narrow-timeline.png | [before](web/before/light-13-narrow-timeline.png) | [after](web/after/light-13-narrow-timeline.png) |

#### Android

| 文件 | 调整前 | 调整后 |
| --- | --- | --- |
| android-attachment-actions.png | — | [after](android/after/android-attachment-actions.png) |
| android-composer-360.png | — | [after](android/after/android-composer-360.png) |
| android-composer-800.png | — | [after](android/after/android-composer-800.png) |
| android-image-size-settings.png | — | [after](android/after/android-image-size-settings.png) |
| android-message-actions.png | — | [after](android/after/android-message-actions.png) |
| android-selection-actions-320.png | — | [after](android/after/android-selection-actions-320.png) |
| android-theme-delete-dialog-dark.png | [before](android/before/android-theme-delete-dialog-dark.png) | [after](android/after/android-theme-delete-dialog-dark.png) |
| android-theme-delete-dialog-light.png | [before](android/before/android-theme-delete-dialog-light.png) | [after](android/after/android-theme-delete-dialog-light.png) |
| android-theme-export-options-dark.png | [before](android/before/android-theme-export-options-dark.png) | [after](android/after/android-theme-export-options-dark.png) |
| android-theme-export-options-light.png | [before](android/before/android-theme-export-options-light.png) | [after](android/after/android-theme-export-options-light.png) |
| android-theme-focused-composer-dark.png | — | [after](android/after/android-theme-focused-composer-dark.png) |
| android-theme-focused-composer-light.png | — | [after](android/after/android-theme-focused-composer-light.png) |
| android-theme-message-menu-dark.png | [before](android/before/android-theme-message-menu-dark.png) | [after](android/after/android-theme-message-menu-dark.png) |
| android-theme-message-menu-light.png | [before](android/before/android-theme-message-menu-light.png) | [after](android/after/android-theme-message-menu-light.png) |
| android-theme-messages-queue-dark.png | [before](android/before/android-theme-messages-queue-dark.png) | [after](android/after/android-theme-messages-queue-dark.png) |
| android-theme-messages-queue-light.png | [before](android/before/android-theme-messages-queue-light.png) | [after](android/after/android-theme-messages-queue-light.png) |
| android-theme-navigation-dark.png | [before](android/before/android-theme-navigation-dark.png) | [after](android/after/android-theme-navigation-dark.png) |
| android-theme-navigation-light.png | [before](android/before/android-theme-navigation-light.png) | [after](android/after/android-theme-navigation-light.png) |
| android-theme-navigation-menu-dark.png | [before](android/before/android-theme-navigation-menu-dark.png) | [after](android/after/android-theme-navigation-menu-dark.png) |
| android-theme-navigation-menu-light.png | [before](android/before/android-theme-navigation-menu-light.png) | [after](android/after/android-theme-navigation-menu-light.png) |
| android-theme-secondary-focus-dark.png | — | [after](android/after/android-theme-secondary-focus-dark.png) |
| android-theme-secondary-focus-light.png | — | [after](android/after/android-theme-secondary-focus-light.png) |
| android-theme-settings-choice-menu-dark.png | [before](android/before/android-theme-settings-choice-menu-dark.png) | [after](android/after/android-theme-settings-choice-menu-dark.png) |
| android-theme-settings-choice-menu-light.png | [before](android/before/android-theme-settings-choice-menu-light.png) | [after](android/after/android-theme-settings-choice-menu-light.png) |
| android-theme-settings-preview-dark.png | [before](android/before/android-theme-settings-preview-dark.png) | [after](android/after/android-theme-settings-preview-dark.png) |
| android-theme-settings-preview-light.png | [before](android/before/android-theme-settings-preview-light.png) | [after](android/after/android-theme-settings-preview-light.png) |
| android-theme-token-dialog-dark.png | [before](android/before/android-theme-token-dialog-dark.png) | [after](android/after/android-theme-token-dialog-dark.png) |
| android-theme-token-dialog-light.png | [before](android/before/android-theme-token-dialog-light.png) | [after](android/after/android-theme-token-dialog-light.png) |
| android-theme-token-scope-menu-dark.png | [before](android/before/android-theme-token-scope-menu-dark.png) | [after](android/after/android-theme-token-scope-menu-dark.png) |
| android-theme-token-scope-menu-light.png | [before](android/before/android-theme-token-scope-menu-light.png) | [after](android/after/android-theme-token-scope-menu-light.png) |
| android-timeline-image-preview.png | — | [after](android/after/android-timeline-image-preview.png) |

#### iOS

| 文件 | 调整前 | 调整后 |
| --- | --- | --- |
| dark-composer-focused.png | — | [after](ios/after/dark-composer-focused.png) |
| dark-connection.png | [before](ios/before/dark-connection.png) | [after](ios/after/dark-connection.png) |
| dark-editor.png | [before](ios/before/dark-editor.png) | [after](ios/after/dark-editor.png) |
| dark-queue.png | — | [after](ios/after/dark-queue.png) |
| dark-settings.png | [before](ios/before/dark-settings.png) | [after](ios/after/dark-settings.png) |
| dark-timeline-navigation.png | — | [after](ios/after/dark-timeline-navigation.png) |
| dark-timeline.png | [before](ios/before/dark-timeline.png) | [after](ios/after/dark-timeline.png) |
| increased-contrast-dark-settings.png | [before](ios/before/increased-contrast-dark-settings.png) | [after](ios/after/increased-contrast-dark-settings.png) |
| light-composer-focused.png | — | [after](ios/after/light-composer-focused.png) |
| light-connection.png | [before](ios/before/light-connection.png) | [after](ios/after/light-connection.png) |
| light-editor.png | [before](ios/before/light-editor.png) | [after](ios/after/light-editor.png) |
| light-queue.png | — | [after](ios/after/light-queue.png) |
| light-settings.png | [before](ios/before/light-settings.png) | [after](ios/after/light-settings.png) |
| light-timeline-navigation.png | — | [after](ios/after/light-timeline-navigation.png) |
| light-timeline.png | [before](ios/before/light-timeline.png) | [after](ios/after/light-timeline.png) |
| recovery-onboarding.png | [before](ios/before/recovery-onboarding.png) | — |
| system-light-onboarding.png | — | [after](ios/after/system-light-onboarding.png) |
| tag-pill-native-dark.png | [before](ios/before/tag-pill-native-dark.png) | [after](ios/after/tag-pill-native-dark.png) |
| tag-pill-native-light.png | [before](ios/before/tag-pill-native-light.png) | [after](ios/after/tag-pill-native-light.png) |

## Fork 审查 APK

签名 Android Release 从最终集成提交准确构建，通过 50 个套件中的 349 个单元测试、Release lint、APK v2 签名和 ZIP 对齐检查。它沿用审查证书，未开启调试，并记录 184 个未变化的 Android 输入文件。公开的[构建来源](android/release-provenance.json)和[独立核验](android/release-verification.json)保留源码、运行、APK 哈希与证书指纹。这是审查构建；本次视觉变更不包含生产部署。

## 复现 Web 截图

使用记录来源的干净 checkout，构建 cmd/ferry，安装相同版本的 Playwright，并将 FERRY_CHROMIUM 指向选定 Chromium 可执行文件。设置 FERRY_REPO、FERRY_BIN、FERRY_SCREENSHOTS 和 FERRY_SOURCE_SHA 后，运行 [tools/web-capture.cjs](tools/web-capture.cjs)。两种主题都通过仓库的合成 fixture 操作生产服务器。原生 workflow 提交和固定源码输入记录在各自验证文件中。

## 解读

最终设计采用更深的中性表面、没有彩色侧边条的完整选中背景、低调的装饰边界，以及清晰的输入和焦点边界。iOS 输入区去掉内部边框，保留原有外层材质和自定义焦点环。组件构建规则和语义角色由[规范设计系统](https://github.com/Xalalau/ferry/blob/767da715e116985e869858b138349c293c4ca4c1/docs/design-system.zh-Hans.md) 管理，本证据目录不重复定义。

Robolectric 图片是生产组件的渲染结果，不是模拟器或实体设备截图；iOS 调整前包含 10 张应用截图和 2 张生产 TagPills 色样图，调整后包含 16 张应用截图和 2 张色样图。应用截图来自 Simulator，色样图由 Simulator 内测试中的 SwiftUI ImageRenderer 渲染。这些检查不证明实体设备上的局域网端到端验收，也不是完整的无障碍认证。发布内容不含私人参考图片、凭据、生产签名材料或真实用户数据。
