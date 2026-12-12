# Android 结果操作：上游与候选版本

[English](README.md)

此图库包含 **48 张原始 PNG：16 张 Before 和 32 张 After，共 16 对截图及 16 张仅 After 的选择状态截图**。Before 使用精确上游 `b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`；After 使用 Android 候选提交 `108cf6ceccef83641aff1ea21788c2fab6716da0`。Before 不使用旧设计分支或 fork 的较早版本。

## 验证与来源

[运行 48933518601](https://github.com/Xalalau/ferry/actions/runs/48933518601) 使用工作流 `a746c56a97510c49ac8921beb23c2fb415bd7b7a` 成功完成。候选版本执行了 **376 个 Android 单元/UI 测试，失败、错误及跳过项均为零**，并通过 `lintDebug` 和 `assembleDebug`。Lint 有 **40 项警告、2 项提示，错误和严重问题均为零**；收据保留了实际问题摘要。上游比较执行 **九个夹具测试方法**，全部通过且没有跳过；这并不表示执行了上游的全部测试套件。

这些图像使用 **Robolectric 4.18.1、SDK 36 和 Native Graphics**，在配置为 **360 × 1000 dp、mdpi** 的环境中渲染生产 **FerryApp 和 Compose 组件**。消息菜单和选择操作菜单按实际弹出窗口边界截图；搜索按实际对话框窗口截图。每张 PNG 的实际尺寸均单独记录。内容为合成数据。这是原生组件渲染，不代表模拟器或实体设备验收。图库不包含设计稿、图像重着色、后期处理、Release APK 或签名凭据。

相同夹具已提交在 After 中，并且只添加到 Before 的 `src/test`。它通过生产上下文修饰符注入真实鼠标次键点击，检查触摸长按，并验证仅打开菜单不会离开结果列表、改变草稿或开始选择。After 还验证菜单顺序、上下文预选、标题栏入口、选择复选框、符合条件的操作以及按会话时间顺序复制。测试前后的产品及 Gradle 输入哈希完全一致。 候选版本还测试了三文件发送中仅显示两个文件的情况：结果组菜单不提供整组 Reply，每个成员保留单条 Reply 与草稿，失效的组回调被拒绝，时间线的整组 Reply 保持原有行为。

全部 48 张截图均已检查上下文、标签、所选消息、裁切和浅色/深色外观。字节完全相同的图像可以复用前一次尝试中的直接视觉检查；逐文件收据明确记录这一点。发布的全部 PNG 均来自成功运行。第一次尝试 [48928450290](https://github.com/Xalalau/ferry/actions/runs/48928450290) 仍记录为失败（371 个候选测试中有八项 UI 夹具/选择器断言失败），不作为成功验证门槛。 中间运行 [48929410938](https://github.com/Xalalau/ferry/actions/runs/48929410938) 通过了 373 个测试；后续审查发现部分组 Reply 的缺口，因此该产品修订已由本次最终防护及三个新增回归测试取代。

### 收据

- [清单：原始文件、源提交、渲染器、尺寸和 SHA-256](manifest.json)
- [验证摘要与此前失败尝试记录](validation.json)
- [未经修改的 CI 验证收据](ci-validation.json)
- [不可变产品及夹具源输入](source-inputs.json)
- [逐文件视觉检查](visual-review.json)
- [GitHub 制品元数据](artifact.json)
- [此公开证据子集的校验和](SHA256SUMS)

## 与上游成对比较

| 上下文 / 场景 / 主题 | Before · 上游 | After · 候选 |
|---|---|---|
| 收藏 · 结果列表 · 浅色 | ![Before 收藏 · 结果列表 · 浅色](before/android-results-favorites-list-light.png) | ![After 收藏 · 结果列表 · 浅色](after/android-results-favorites-list-light.png) |
| 收藏 · 结果列表 · 深色 | ![Before 收藏 · 结果列表 · 深色](before/android-results-favorites-list-dark.png) | ![After 收藏 · 结果列表 · 深色](after/android-results-favorites-list-dark.png) |
| 收藏 · 消息菜单 · 浅色 | ![Before 收藏 · 消息菜单 · 浅色](before/android-results-favorites-message-menu-light.png) | ![After 收藏 · 消息菜单 · 浅色](after/android-results-favorites-message-menu-light.png) |
| 收藏 · 消息菜单 · 深色 | ![Before 收藏 · 消息菜单 · 深色](before/android-results-favorites-message-menu-dark.png) | ![After 收藏 · 消息菜单 · 深色](after/android-results-favorites-message-menu-dark.png) |
| 搜索 · 结果列表 · 浅色 | ![Before 搜索 · 结果列表 · 浅色](before/android-results-search-list-light.png) | ![After 搜索 · 结果列表 · 浅色](after/android-results-search-list-light.png) |
| 搜索 · 结果列表 · 深色 | ![Before 搜索 · 结果列表 · 深色](before/android-results-search-list-dark.png) | ![After 搜索 · 结果列表 · 深色](after/android-results-search-list-dark.png) |
| 搜索 · 消息菜单 · 浅色 | ![Before 搜索 · 消息菜单 · 浅色](before/android-results-search-message-menu-light.png) | ![After 搜索 · 消息菜单 · 浅色](after/android-results-search-message-menu-light.png) |
| 搜索 · 消息菜单 · 深色 | ![Before 搜索 · 消息菜单 · 深色](before/android-results-search-message-menu-dark.png) | ![After 搜索 · 消息菜单 · 深色](after/android-results-search-message-menu-dark.png) |
| 标签筛选 · 结果列表 · 浅色 | ![Before 标签筛选 · 结果列表 · 浅色](before/android-results-tags-list-light.png) | ![After 标签筛选 · 结果列表 · 浅色](after/android-results-tags-list-light.png) |
| 标签筛选 · 结果列表 · 深色 | ![Before 标签筛选 · 结果列表 · 深色](before/android-results-tags-list-dark.png) | ![After 标签筛选 · 结果列表 · 深色](after/android-results-tags-list-dark.png) |
| 标签筛选 · 消息菜单 · 浅色 | ![Before 标签筛选 · 消息菜单 · 浅色](before/android-results-tags-message-menu-light.png) | ![After 标签筛选 · 消息菜单 · 浅色](after/android-results-tags-message-menu-light.png) |
| 标签筛选 · 消息菜单 · 深色 | ![Before 标签筛选 · 消息菜单 · 深色](before/android-results-tags-message-menu-dark.png) | ![After 标签筛选 · 消息菜单 · 深色](after/android-results-tags-message-menu-dark.png) |
| 类型筛选 · 结果列表 · 浅色 | ![Before 类型筛选 · 结果列表 · 浅色](before/android-results-types-list-light.png) | ![After 类型筛选 · 结果列表 · 浅色](after/android-results-types-list-light.png) |
| 类型筛选 · 结果列表 · 深色 | ![Before 类型筛选 · 结果列表 · 深色](before/android-results-types-list-dark.png) | ![After 类型筛选 · 结果列表 · 深色](after/android-results-types-list-dark.png) |
| 类型筛选 · 消息菜单 · 浅色 | ![Before 类型筛选 · 消息菜单 · 浅色](before/android-results-types-message-menu-light.png) | ![After 类型筛选 · 消息菜单 · 浅色](after/android-results-types-message-menu-light.png) |
| 类型筛选 · 消息菜单 · 深色 | ![Before 类型筛选 · 消息菜单 · 深色](before/android-results-types-message-menu-dark.png) | ![After 类型筛选 · 消息菜单 · 深色](after/android-results-types-message-menu-dark.png) |

## 仅 After 的选择证据

上游结果列表没有对应的消息选择状态。以下 16 张截图是额外证据，不计为新增比较对。

| 上下文 / 场景 | 浅色 | 深色 |
|---|---|---|
| 收藏 · 已选消息 | ![收藏 · 已选消息 浅色](after/android-results-favorites-selection-light.png) | ![收藏 · 已选消息 深色](after/android-results-favorites-selection-dark.png) |
| 收藏 · 选择操作 | ![收藏 · 选择操作 浅色](after/android-results-favorites-selection-actions-light.png) | ![收藏 · 选择操作 深色](after/android-results-favorites-selection-actions-dark.png) |
| 搜索 · 已选消息 | ![搜索 · 已选消息 浅色](after/android-results-search-selection-light.png) | ![搜索 · 已选消息 深色](after/android-results-search-selection-dark.png) |
| 搜索 · 选择操作 | ![搜索 · 选择操作 浅色](after/android-results-search-selection-actions-light.png) | ![搜索 · 选择操作 深色](after/android-results-search-selection-actions-dark.png) |
| 标签筛选 · 已选消息 | ![标签筛选 · 已选消息 浅色](after/android-results-tags-selection-light.png) | ![标签筛选 · 已选消息 深色](after/android-results-tags-selection-dark.png) |
| 标签筛选 · 选择操作 | ![标签筛选 · 选择操作 浅色](after/android-results-tags-selection-actions-light.png) | ![标签筛选 · 选择操作 深色](after/android-results-tags-selection-actions-dark.png) |
| 类型筛选 · 已选消息 | ![类型筛选 · 已选消息 浅色](after/android-results-types-selection-light.png) | ![类型筛选 · 已选消息 深色](after/android-results-types-selection-dark.png) |
| 类型筛选 · 选择操作 | ![类型筛选 · 选择操作 浅色](after/android-results-types-selection-actions-light.png) | ![类型筛选 · 选择操作 深色](after/android-results-types-selection-actions-dark.png) |
