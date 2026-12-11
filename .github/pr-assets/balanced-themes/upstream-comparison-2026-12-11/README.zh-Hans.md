# Ferry 视觉对比：上游原版与当前候选版本

> [English](README.md) | 简体中文

**这是 [PR #108](https://github.com/max1874/ferry/pull/108) 的 Web + Android 阶段性证据。** iOS 验证仍在进行，PR 保持 Draft。Fork 的 main 仍为 **b08d98968705ebae18c9348efaa1caf7b98b046a**；集成候选版本 **b08003db61f3019f43df45032cdf825549a10b6e** 尚未提升至 main。

## 来源

调整前是未经修改的上游 **bb9542c4a40dd1cc179cfa3e979c01d271252a7e**。当前视觉分支提交为 **9a40db44071f7637cbba4bba128ca1de607f0b1c**。下表记录截图实际执行的源码提交。

| 平台 | 实际执行的调整前提交 | 实际执行的调整后提交 | 成对对比 | 仅调整后 |
| --- | --- | --- | ---: | ---: |
| Web | bb9542c4a40dd1cc179cfa3e979c01d271252a7e | 53947e79762ab41d9c8f1205ba6e7c6485f88912 | 80 | 0 |
| Android | bb9542c4a40dd1cc179cfa3e979c01d271252a7e | 53947e79762ab41d9c8f1205ba6e7c6485f88912 | 70 | 11 |

实际执行的调整后提交，其 Web 与 Android 应用目录树与当前视觉分支及集成候选版本完全一致。[源码记录](source-provenance.json) 保存这一等同性证明；截图仍保留真实执行提交。iOS 待验收的调整后源码为 **b08003db61f3019f43df45032cdf825549a10b6e**，本阶段图库不包含尚未验收的 iOS 截图。

PNG 原始字节保持不变。[规范化清单](normalized-captures.json) 逐图记录路径、阶段、源码、场景、主题、渲染方式、视口、PNG 尺寸、原始附件及 SHA-256。[Web 原始清单](web/manifest.json) 与 [Android 原始清单](android/manifest.json) 保留为输入依据。

## 验证

- **Web：**80 对、160 张原始 PNG；40 个场景覆盖浅色、深色、桌面、390 px 与 320 px。两次捕获无页面错误、跳过或横向溢出，并保持草稿、编辑器身份和导航行为。[调整前记录](web/before-receipt.json)、[调整后记录](web/after-receipt.json)。
- **复用的 Web/Go 验证：**53 个浏览器用例及此前的 Go tests/vet，其完整相关输入与当前候选版本等同；[源码记录](source-provenance.json) 保留实际执行提交。
- **Android 对比：**[48820187318](https://github.com/Xalalau/ferry/actions/runs/48820187318) 通过；上游16项、调整后360项测试均无失败、错误或跳过，Debug 构建通过，lint 无 Error/Fatal。[验证记录](android/validation.json) 说明外部截图 fixture、来源与复核范围。
- **文档与仓库：**在集成候选 b08003d 上通过 repository-policy、palette、palette-regression 和 source-provenance；八份相连的中英文文档中158个相对链接完整。
- **签名 Release：**[48818160185](https://github.com/Xalalau/ferry/actions/runs/48818160185) 从精确提交 b08003d 构建；349项原有测试、零失败/错误/跳过，Release lint 无 Error/Fatal，签名、对齐、非 debuggable 状态及184个构建输入已核验。APK SHA-256：`a4747d7cc8bebf5eed079c44944faf95e44fe7ff927e4a089bd3dffde7b95f1e`。main 提升完成前仍为候选产物。
- **待完成：**iOS 验证与截图验收；PR 继续保持 Draft，main 尚未提升。

### 捕获方法与范围

Web 使用 Chromium 访问真实本地 Go 服务，生产资源未经修改。Android 使用 Robolectric 4.18.1 / Android SDK 36 / Native Graphics，渲染实际的生产 Compose 组件及 FerryApp。两者均使用合成内容。这些图像和测试不构成真实设备 LAN 全流程或软件键盘行为验收。

Android 的360项对比测试采用外部 fixture：ThemeReviewUiTest 之外的342项测试、16项共享复核测试和两项仅调整后存在的品牌测试。该 fixture 替换原有的七项截图测试。单独构建的 Release 运行349项原有测试。

Android 每个主题的35个成对场景，在调整前后使用相同逻辑窗口：六个表单/对话框场景为320 × 1000 dp，其余29个为360 × 1000 dp。原生对话框和弹出菜单按各自边界截取。清单以 `viewport.kind = window_dp` 保存配置窗口，将实际 PNG 宽高独立记录，并保留适用的较窄 `component_width_dp`。Web 视口采用 CSS 像素；如出现 `capture_pixels` 回退，仅表示图像尺寸。

独立 SettingsChoice 场景在两种配色下都保留 Light 选项，以比较相同的选中状态。Composer-resting 表示菜单交互后未聚焦的原生编辑器，保留生产指针反馈。八张时间线/抽屉主图通过生产语义回调展示静止导航；均已直接复核，没有 Settings、菜单按钮或更多按钮的瞬态涟漪。

## 完整对比图库

下面直接展示全部 **150 对**：**Web 80 对，Android 70 对**。移动端菜单与时间线排在前面。PR 描述为满足字节限制，按平台均衡选取部分对比；本 README 包含全部成对截图。

### 移动端菜单与标题栏

| 场景 | Upstream 调整前 | 最终调整后 |
| --- | --- | --- |
| Web · 浅色 · 移动端导航已展开 | <img src="web/before/light-31-mobile-menu.png" width="300" alt="Web · 浅色 · 移动端导航已展开 — before"> | <img src="web/after/light-31-mobile-menu.png" width="300" alt="Web · 浅色 · 移动端导航已展开 — after"> |
| Web · 深色 · 移动端导航已展开 | <img src="web/before/dark-31-mobile-menu.png" width="300" alt="Web · 深色 · 移动端导航已展开 — before"> | <img src="web/after/dark-31-mobile-menu.png" width="300" alt="Web · 深色 · 移动端导航已展开 — after"> |
| Android · 浅色 · 导航展开的移动端时间线 | <img src="android/before/android-theme-timeline-drawer-light.png" width="300" alt="Android · 浅色 · 导航展开的移动端时间线 — before"> | <img src="android/after/android-theme-timeline-drawer-light.png" width="300" alt="Android · 浅色 · 导航展开的移动端时间线 — after"> |
| Android · 深色 · 导航展开的移动端时间线 | <img src="android/before/android-theme-timeline-drawer-dark.png" width="300" alt="Android · 深色 · 导航展开的移动端时间线 — before"> | <img src="android/after/android-theme-timeline-drawer-dark.png" width="300" alt="Android · 深色 · 导航展开的移动端时间线 — after"> |
| Web · 浅色 · 移动端时间线 | <img src="web/before/light-30-mobile-timeline.png" width="300" alt="Web · 浅色 · 移动端时间线 — before"> | <img src="web/after/light-30-mobile-timeline.png" width="300" alt="Web · 浅色 · 移动端时间线 — after"> |
| Web · 深色 · 移动端时间线 | <img src="web/before/dark-30-mobile-timeline.png" width="300" alt="Web · 深色 · 移动端时间线 — before"> | <img src="web/after/dark-30-mobile-timeline.png" width="300" alt="Web · 深色 · 移动端时间线 — after"> |
| Android · 浅色 · 导航收起的移动端时间线 | <img src="android/before/android-theme-timeline-light.png" width="300" alt="Android · 浅色 · 导航收起的移动端时间线 — before"> | <img src="android/after/android-theme-timeline-light.png" width="300" alt="Android · 浅色 · 导航收起的移动端时间线 — after"> |
| Android · 深色 · 导航收起的移动端时间线 | <img src="android/before/android-theme-timeline-dark.png" width="300" alt="Android · 深色 · 导航收起的移动端时间线 — before"> | <img src="android/after/android-theme-timeline-dark.png" width="300" alt="Android · 深色 · 导航收起的移动端时间线 — after"> |

<details open>
<summary>Web：更多对比 (76)</summary>

| 场景 | Upstream 调整前 | 最终调整后 |
| --- | --- | --- |
| Web · 浅色 · 设置与个人资料 | <img src="web/before/light-20-settings-profile.png" width="300" alt="Web · 浅色 · 设置与个人资料 — before"> | <img src="web/after/light-20-settings-profile.png" width="300" alt="Web · 浅色 · 设置与个人资料 — after"> |
| Web · 深色 · 设置与个人资料 | <img src="web/before/dark-20-settings-profile.png" width="300" alt="Web · 深色 · 设置与个人资料 — before"> | <img src="web/after/dark-20-settings-profile.png" width="300" alt="Web · 深色 · 设置与个人资料 — after"> |
| Web · 浅色 · 外观与预览 | <img src="web/before/light-21-settings-appearance.png" width="300" alt="Web · 浅色 · 外观与预览 — before"> | <img src="web/after/light-21-settings-appearance.png" width="300" alt="Web · 浅色 · 外观与预览 — after"> |
| Web · 深色 · 外观与预览 | <img src="web/before/dark-21-settings-appearance.png" width="300" alt="Web · 深色 · 外观与预览 — before"> | <img src="web/after/dark-21-settings-appearance.png" width="300" alt="Web · 深色 · 外观与预览 — after"> |
| Web · 浅色 · 时间线内容设置 | <img src="web/before/light-23-settings-content.png" width="300" alt="Web · 浅色 · 时间线内容设置 — before"> | <img src="web/after/light-23-settings-content.png" width="300" alt="Web · 浅色 · 时间线内容设置 — after"> |
| Web · 深色 · 时间线内容设置 | <img src="web/before/dark-23-settings-content.png" width="300" alt="Web · 深色 · 时间线内容设置 — before"> | <img src="web/after/dark-23-settings-content.png" width="300" alt="Web · 深色 · 时间线内容设置 — after"> |
| Web · 浅色 · 文件与图片限制 | <img src="web/before/light-24-settings-limits.png" width="300" alt="Web · 浅色 · 文件与图片限制 — before"> | <img src="web/after/light-24-settings-limits.png" width="300" alt="Web · 浅色 · 文件与图片限制 — after"> |
| Web · 深色 · 文件与图片限制 | <img src="web/before/dark-24-settings-limits.png" width="300" alt="Web · 深色 · 文件与图片限制 — before"> | <img src="web/after/dark-24-settings-limits.png" width="300" alt="Web · 深色 · 文件与图片限制 — after"> |
| Web · 浅色 · 功能偏好 | <img src="web/before/light-25-settings-features.png" width="300" alt="Web · 浅色 · 功能偏好 — before"> | <img src="web/after/light-25-settings-features.png" width="300" alt="Web · 浅色 · 功能偏好 — after"> |
| Web · 深色 · 功能偏好 | <img src="web/before/dark-25-settings-features.png" width="300" alt="Web · 深色 · 功能偏好 — before"> | <img src="web/after/dark-25-settings-features.png" width="300" alt="Web · 深色 · 功能偏好 — after"> |
| Web · 浅色 · 写作与通知偏好 | <img src="web/before/light-26-settings-writing.png" width="300" alt="Web · 浅色 · 写作与通知偏好 — before"> | <img src="web/after/light-26-settings-writing.png" width="300" alt="Web · 浅色 · 写作与通知偏好 — after"> |
| Web · 深色 · 写作与通知偏好 | <img src="web/before/dark-26-settings-writing.png" width="300" alt="Web · 深色 · 写作与通知偏好 — before"> | <img src="web/after/dark-26-settings-writing.png" width="300" alt="Web · 深色 · 写作与通知偏好 — after"> |
| Web · 浅色 · 访问设置 | <img src="web/before/light-27-settings-access.png" width="300" alt="Web · 浅色 · 访问设置 — before"> | <img src="web/after/light-27-settings-access.png" width="300" alt="Web · 浅色 · 访问设置 — after"> |
| Web · 深色 · 访问设置 | <img src="web/before/dark-27-settings-access.png" width="300" alt="Web · 深色 · 访问设置 — before"> | <img src="web/after/dark-27-settings-access.png" width="300" alt="Web · 深色 · 访问设置 — after"> |
| Web · 浅色 · 集成设置 | <img src="web/before/light-28-settings-integrations.png" width="300" alt="Web · 浅色 · 集成设置 — before"> | <img src="web/after/light-28-settings-integrations.png" width="300" alt="Web · 浅色 · 集成设置 — after"> |
| Web · 深色 · 集成设置 | <img src="web/before/dark-28-settings-integrations.png" width="300" alt="Web · 深色 · 集成设置 — before"> | <img src="web/after/dark-28-settings-integrations.png" width="300" alt="Web · 深色 · 集成设置 — after"> |
| Web · 浅色 · 移动端设置 | <img src="web/before/light-36-mobile-settings.png" width="300" alt="Web · 浅色 · 移动端设置 — before"> | <img src="web/after/light-36-mobile-settings.png" width="300" alt="Web · 浅色 · 移动端设置 — after"> |
| Web · 深色 · 移动端设置 | <img src="web/before/dark-36-mobile-settings.png" width="300" alt="Web · 深色 · 移动端设置 — before"> | <img src="web/after/dark-36-mobile-settings.png" width="300" alt="Web · 深色 · 移动端设置 — after"> |
| Web · 浅色 · 移动端导航选中设置 | <img src="web/before/light-37-mobile-settings-menu.png" width="300" alt="Web · 浅色 · 移动端导航选中设置 — before"> | <img src="web/after/light-37-mobile-settings-menu.png" width="300" alt="Web · 浅色 · 移动端导航选中设置 — after"> |
| Web · 深色 · 移动端导航选中设置 | <img src="web/before/dark-37-mobile-settings-menu.png" width="300" alt="Web · 深色 · 移动端导航选中设置 — before"> | <img src="web/after/dark-37-mobile-settings-menu.png" width="300" alt="Web · 深色 · 移动端导航选中设置 — after"> |
| Web · 浅色 · 输入区焦点 | <img src="web/before/light-02-composer-focus.png" width="300" alt="Web · 浅色 · 输入区焦点 — before"> | <img src="web/after/light-02-composer-focus.png" width="300" alt="Web · 浅色 · 输入区焦点 — after"> |
| Web · 深色 · 输入区焦点 | <img src="web/before/dark-02-composer-focus.png" width="300" alt="Web · 深色 · 输入区焦点 — before"> | <img src="web/after/dark-02-composer-focus.png" width="300" alt="Web · 深色 · 输入区焦点 — after"> |
| Web · 浅色 · 移动端输入区焦点 | <img src="web/before/light-32-mobile-composer-focus.png" width="300" alt="Web · 浅色 · 移动端输入区焦点 — before"> | <img src="web/after/light-32-mobile-composer-focus.png" width="300" alt="Web · 浅色 · 移动端输入区焦点 — after"> |
| Web · 深色 · 移动端输入区焦点 | <img src="web/before/dark-32-mobile-composer-focus.png" width="300" alt="Web · 深色 · 移动端输入区焦点 — before"> | <img src="web/after/dark-32-mobile-composer-focus.png" width="300" alt="Web · 深色 · 移动端输入区焦点 — after"> |
| Web · 浅色 · 两个待上传文件 | <img src="web/before/light-07-queue.png" width="300" alt="Web · 浅色 · 两个待上传文件 — before"> | <img src="web/after/light-07-queue.png" width="300" alt="Web · 浅色 · 两个待上传文件 — after"> |
| Web · 深色 · 两个待上传文件 | <img src="web/before/dark-07-queue.png" width="300" alt="Web · 深色 · 两个待上传文件 — before"> | <img src="web/after/dark-07-queue.png" width="300" alt="Web · 深色 · 两个待上传文件 — after"> |
| Web · 浅色 · 移动端待上传文件 | <img src="web/before/light-33-mobile-queue.png" width="300" alt="Web · 浅色 · 移动端待上传文件 — before"> | <img src="web/after/light-33-mobile-queue.png" width="300" alt="Web · 浅色 · 移动端待上传文件 — after"> |
| Web · 深色 · 移动端待上传文件 | <img src="web/before/dark-33-mobile-queue.png" width="300" alt="Web · 深色 · 移动端待上传文件 — before"> | <img src="web/after/dark-33-mobile-queue.png" width="300" alt="Web · 深色 · 移动端待上传文件 — after"> |
| Web · 浅色 · 有效期菜单与选中项 | <img src="web/before/light-03-expiry-selection.png" width="300" alt="Web · 浅色 · 有效期菜单与选中项 — before"> | <img src="web/after/light-03-expiry-selection.png" width="300" alt="Web · 浅色 · 有效期菜单与选中项 — after"> |
| Web · 深色 · 有效期菜单与选中项 | <img src="web/before/dark-03-expiry-selection.png" width="300" alt="Web · 深色 · 有效期菜单与选中项 — before"> | <img src="web/after/dark-03-expiry-selection.png" width="300" alt="Web · 深色 · 有效期菜单与选中项 — after"> |
| Web · 浅色 · 已选消息 | <img src="web/before/light-08-selection.png" width="300" alt="Web · 浅色 · 已选消息 — before"> | <img src="web/after/light-08-selection.png" width="300" alt="Web · 浅色 · 已选消息 — after"> |
| Web · 深色 · 已选消息 | <img src="web/before/dark-08-selection.png" width="300" alt="Web · 深色 · 已选消息 — before"> | <img src="web/after/dark-08-selection.png" width="300" alt="Web · 深色 · 已选消息 — after"> |
| Web · 浅色 · 已选消息操作 | <img src="web/before/light-09-selection-actions.png" width="300" alt="Web · 浅色 · 已选消息操作 — before"> | <img src="web/after/light-09-selection-actions.png" width="300" alt="Web · 浅色 · 已选消息操作 — after"> |
| Web · 深色 · 已选消息操作 | <img src="web/before/dark-09-selection-actions.png" width="300" alt="Web · 深色 · 已选消息操作 — before"> | <img src="web/after/dark-09-selection-actions.png" width="300" alt="Web · 深色 · 已选消息操作 — after"> |
| Web · 浅色 · 时间线操作菜单 | <img src="web/before/light-04-action-menu.png" width="300" alt="Web · 浅色 · 时间线操作菜单 — before"> | <img src="web/after/light-04-action-menu.png" width="300" alt="Web · 浅色 · 时间线操作菜单 — after"> |
| Web · 深色 · 时间线操作菜单 | <img src="web/before/dark-04-action-menu.png" width="300" alt="Web · 深色 · 时间线操作菜单 — before"> | <img src="web/after/dark-04-action-menu.png" width="300" alt="Web · 深色 · 时间线操作菜单 — after"> |
| Web · 浅色 · 移动端时间线操作 | <img src="web/before/light-34-mobile-action-menu.png" width="300" alt="Web · 浅色 · 移动端时间线操作 — before"> | <img src="web/after/light-34-mobile-action-menu.png" width="300" alt="Web · 浅色 · 移动端时间线操作 — after"> |
| Web · 深色 · 移动端时间线操作 | <img src="web/before/dark-34-mobile-action-menu.png" width="300" alt="Web · 深色 · 移动端时间线操作 — before"> | <img src="web/after/dark-34-mobile-action-menu.png" width="300" alt="Web · 深色 · 移动端时间线操作 — after"> |
| Web · 浅色 · 消息上下文菜单 | <img src="web/before/light-05-message-menu.png" width="300" alt="Web · 浅色 · 消息上下文菜单 — before"> | <img src="web/after/light-05-message-menu.png" width="300" alt="Web · 浅色 · 消息上下文菜单 — after"> |
| Web · 深色 · 消息上下文菜单 | <img src="web/before/dark-05-message-menu.png" width="300" alt="Web · 深色 · 消息上下文菜单 — before"> | <img src="web/after/dark-05-message-menu.png" width="300" alt="Web · 深色 · 消息上下文菜单 — after"> |
| Web · 浅色 · 标签名称与颜色对话框 | <img src="web/before/light-17-tag-dialog.png" width="300" alt="Web · 浅色 · 标签名称与颜色对话框 — before"> | <img src="web/after/light-17-tag-dialog.png" width="300" alt="Web · 浅色 · 标签名称与颜色对话框 — after"> |
| Web · 深色 · 标签名称与颜色对话框 | <img src="web/before/dark-17-tag-dialog.png" width="300" alt="Web · 深色 · 标签名称与颜色对话框 — before"> | <img src="web/after/dark-17-tag-dialog.png" width="300" alt="Web · 深色 · 标签名称与颜色对话框 — after"> |
| Web · 浅色 · API 令牌管理对话框 | <img src="web/before/light-29-token-dialog.png" width="300" alt="Web · 浅色 · API 令牌管理对话框 — before"> | <img src="web/after/light-29-token-dialog.png" width="300" alt="Web · 浅色 · API 令牌管理对话框 — after"> |
| Web · 深色 · API 令牌管理对话框 | <img src="web/before/dark-29-token-dialog.png" width="300" alt="Web · 深色 · API 令牌管理对话框 — before"> | <img src="web/after/dark-29-token-dialog.png" width="300" alt="Web · 深色 · API 令牌管理对话框 — after"> |
| Web · 浅色 · 移动端标签对话框 | <img src="web/before/light-38-mobile-tag-dialog.png" width="300" alt="Web · 浅色 · 移动端标签对话框 — before"> | <img src="web/after/light-38-mobile-tag-dialog.png" width="300" alt="Web · 浅色 · 移动端标签对话框 — after"> |
| Web · 深色 · 移动端标签对话框 | <img src="web/before/dark-38-mobile-tag-dialog.png" width="300" alt="Web · 深色 · 移动端标签对话框 — before"> | <img src="web/after/dark-38-mobile-tag-dialog.png" width="300" alt="Web · 深色 · 移动端标签对话框 — after"> |
| Web · 浅色 · 已发送文本编辑器 | <img src="web/before/light-06-message-editor.png" width="300" alt="Web · 浅色 · 已发送文本编辑器 — before"> | <img src="web/after/light-06-message-editor.png" width="300" alt="Web · 浅色 · 已发送文本编辑器 — after"> |
| Web · 深色 · 已发送文本编辑器 | <img src="web/before/dark-06-message-editor.png" width="300" alt="Web · 深色 · 已发送文本编辑器 — before"> | <img src="web/after/dark-06-message-editor.png" width="300" alt="Web · 深色 · 已发送文本编辑器 — after"> |
| Web · 浅色 · 外观控件焦点 | <img src="web/before/light-22-field-focus.png" width="300" alt="Web · 浅色 · 外观控件焦点 — before"> | <img src="web/after/light-22-field-focus.png" width="300" alt="Web · 浅色 · 外观控件焦点 — after"> |
| Web · 深色 · 外观控件焦点 | <img src="web/before/dark-22-field-focus.png" width="300" alt="Web · 深色 · 外观控件焦点 — before"> | <img src="web/after/dark-22-field-focus.png" width="300" alt="Web · 深色 · 外观控件焦点 — after"> |
| Web · 浅色 · 标签管理 | <img src="web/before/light-16-tags.png" width="300" alt="Web · 浅色 · 标签管理 — before"> | <img src="web/after/light-16-tags.png" width="300" alt="Web · 浅色 · 标签管理 — after"> |
| Web · 深色 · 标签管理 | <img src="web/before/dark-16-tags.png" width="300" alt="Web · 深色 · 标签管理 — before"> | <img src="web/after/dark-16-tags.png" width="300" alt="Web · 深色 · 标签管理 — after"> |
| Web · 浅色 · 桌面时间线 | <img src="web/before/light-01-timeline.png" width="300" alt="Web · 浅色 · 桌面时间线 — before"> | <img src="web/after/light-01-timeline.png" width="300" alt="Web · 浅色 · 桌面时间线 — after"> |
| Web · 深色 · 桌面时间线 | <img src="web/before/dark-01-timeline.png" width="300" alt="Web · 深色 · 桌面时间线 — before"> | <img src="web/after/dark-01-timeline.png" width="300" alt="Web · 深色 · 桌面时间线 — after"> |
| Web · 浅色 · 删除确认 | <img src="web/before/light-10-delete-confirmation.png" width="300" alt="Web · 浅色 · 删除确认 — before"> | <img src="web/after/light-10-delete-confirmation.png" width="300" alt="Web · 浅色 · 删除确认 — after"> |
| Web · 深色 · 删除确认 | <img src="web/before/dark-10-delete-confirmation.png" width="300" alt="Web · 深色 · 删除确认 — before"> | <img src="web/after/dark-10-delete-confirmation.png" width="300" alt="Web · 深色 · 删除确认 — after"> |
| Web · 浅色 · 内容筛选菜单 | <img src="web/before/light-11-filter-menu.png" width="300" alt="Web · 浅色 · 内容筛选菜单 — before"> | <img src="web/after/light-11-filter-menu.png" width="300" alt="Web · 浅色 · 内容筛选菜单 — after"> |
| Web · 深色 · 内容筛选菜单 | <img src="web/before/dark-11-filter-menu.png" width="300" alt="Web · 深色 · 内容筛选菜单 — before"> | <img src="web/after/dark-11-filter-menu.png" width="300" alt="Web · 深色 · 内容筛选菜单 — after"> |
| Web · 浅色 · 时间线管理 | <img src="web/before/light-12-timeline-management.png" width="300" alt="Web · 浅色 · 时间线管理 — before"> | <img src="web/after/light-12-timeline-management.png" width="300" alt="Web · 浅色 · 时间线管理 — after"> |
| Web · 深色 · 时间线管理 | <img src="web/before/dark-12-timeline-management.png" width="300" alt="Web · 深色 · 时间线管理 — before"> | <img src="web/after/dark-12-timeline-management.png" width="300" alt="Web · 深色 · 时间线管理 — after"> |
| Web · 浅色 · 创建时间线对话框 | <img src="web/before/light-13-new-timeline.png" width="300" alt="Web · 浅色 · 创建时间线对话框 — before"> | <img src="web/after/light-13-new-timeline.png" width="300" alt="Web · 浅色 · 创建时间线对话框 — after"> |
| Web · 深色 · 创建时间线对话框 | <img src="web/before/dark-13-new-timeline.png" width="300" alt="Web · 深色 · 创建时间线对话框 — before"> | <img src="web/after/dark-13-new-timeline.png" width="300" alt="Web · 深色 · 创建时间线对话框 — after"> |
| Web · 浅色 · 搜索结果 | <img src="web/before/light-14-search.png" width="300" alt="Web · 浅色 · 搜索结果 — before"> | <img src="web/after/light-14-search.png" width="300" alt="Web · 浅色 · 搜索结果 — after"> |
| Web · 深色 · 搜索结果 | <img src="web/before/dark-14-search.png" width="300" alt="Web · 深色 · 搜索结果 — before"> | <img src="web/after/dark-14-search.png" width="300" alt="Web · 深色 · 搜索结果 — after"> |
| Web · 浅色 · 共享收藏 | <img src="web/before/light-15-favorites.png" width="300" alt="Web · 浅色 · 共享收藏 — before"> | <img src="web/after/light-15-favorites.png" width="300" alt="Web · 浅色 · 共享收藏 — after"> |
| Web · 深色 · 共享收藏 | <img src="web/before/dark-15-favorites.png" width="300" alt="Web · 深色 · 共享收藏 — before"> | <img src="web/after/dark-15-favorites.png" width="300" alt="Web · 深色 · 共享收藏 — after"> |
| Web · 浅色 · 设备与连接说明 | <img src="web/before/light-18-devices.png" width="300" alt="Web · 浅色 · 设备与连接说明 — before"> | <img src="web/after/light-18-devices.png" width="300" alt="Web · 浅色 · 设备与连接说明 — after"> |
| Web · 深色 · 设备与连接说明 | <img src="web/before/dark-18-devices.png" width="300" alt="Web · 深色 · 设备与连接说明 — before"> | <img src="web/after/dark-18-devices.png" width="300" alt="Web · 深色 · 设备与连接说明 — after"> |
| Web · 浅色 · 导出选项 | <img src="web/before/light-19-export.png" width="300" alt="Web · 浅色 · 导出选项 — before"> | <img src="web/after/light-19-export.png" width="300" alt="Web · 浅色 · 导出选项 — after"> |
| Web · 深色 · 导出选项 | <img src="web/before/dark-19-export.png" width="300" alt="Web · 深色 · 导出选项 — before"> | <img src="web/after/dark-19-export.png" width="300" alt="Web · 深色 · 导出选项 — after"> |
| Web · 浅色 · 移动端内容筛选 | <img src="web/before/light-35-mobile-filter-menu.png" width="300" alt="Web · 浅色 · 移动端内容筛选 — before"> | <img src="web/after/light-35-mobile-filter-menu.png" width="300" alt="Web · 浅色 · 移动端内容筛选 — after"> |
| Web · 深色 · 移动端内容筛选 | <img src="web/before/dark-35-mobile-filter-menu.png" width="300" alt="Web · 深色 · 移动端内容筛选 — before"> | <img src="web/after/dark-35-mobile-filter-menu.png" width="300" alt="Web · 深色 · 移动端内容筛选 — after"> |
| Web · 浅色 · 320 px 时间线 | <img src="web/before/light-39-narrow-timeline.png" width="300" alt="Web · 浅色 · 320 px 时间线 — before"> | <img src="web/after/light-39-narrow-timeline.png" width="300" alt="Web · 浅色 · 320 px 时间线 — after"> |
| Web · 深色 · 320 px 时间线 | <img src="web/before/dark-39-narrow-timeline.png" width="300" alt="Web · 深色 · 320 px 时间线 — before"> | <img src="web/after/dark-39-narrow-timeline.png" width="300" alt="Web · 深色 · 320 px 时间线 — after"> |
| Web · 浅色 · 320 px 导航已展开 | <img src="web/before/light-40-narrow-menu.png" width="300" alt="Web · 浅色 · 320 px 导航已展开 — before"> | <img src="web/after/light-40-narrow-menu.png" width="300" alt="Web · 浅色 · 320 px 导航已展开 — after"> |
| Web · 深色 · 320 px 导航已展开 | <img src="web/before/dark-40-narrow-menu.png" width="300" alt="Web · 深色 · 320 px 导航已展开 — before"> | <img src="web/after/dark-40-narrow-menu.png" width="300" alt="Web · 深色 · 320 px 导航已展开 — after"> |

</details>

<details open>
<summary>Android：更多对比 (66)</summary>

| 场景 | Upstream 调整前 | 最终调整后 |
| --- | --- | --- |
| Android · 浅色 · 访问设置 | <img src="android/before/android-theme-settings-access-light.png" width="300" alt="Android · 浅色 · 访问设置 — before"> | <img src="android/after/android-theme-settings-access-light.png" width="300" alt="Android · 浅色 · 访问设置 — after"> |
| Android · 深色 · 访问设置 | <img src="android/before/android-theme-settings-access-dark.png" width="300" alt="Android · 深色 · 访问设置 — before"> | <img src="android/after/android-theme-settings-access-dark.png" width="300" alt="Android · 深色 · 访问设置 — after"> |
| Android · 浅色 · 外观设置 | <img src="android/before/android-theme-settings-appearance-light.png" width="300" alt="Android · 浅色 · 外观设置 — before"> | <img src="android/after/android-theme-settings-appearance-light.png" width="300" alt="Android · 浅色 · 外观设置 — after"> |
| Android · 深色 · 外观设置 | <img src="android/before/android-theme-settings-appearance-dark.png" width="300" alt="Android · 深色 · 外观设置 — before"> | <img src="android/after/android-theme-settings-appearance-dark.png" width="300" alt="Android · 深色 · 外观设置 — after"> |
| Android · 浅色 · 设置选项的选中状态 | <img src="android/before/android-theme-settings-choice-menu-light.png" width="300" alt="Android · 浅色 · 设置选项的选中状态 — before"> | <img src="android/after/android-theme-settings-choice-menu-light.png" width="300" alt="Android · 浅色 · 设置选项的选中状态 — after"> |
| Android · 深色 · 设置选项的选中状态 | <img src="android/before/android-theme-settings-choice-menu-dark.png" width="300" alt="Android · 深色 · 设置选项的选中状态 — before"> | <img src="android/after/android-theme-settings-choice-menu-dark.png" width="300" alt="Android · 深色 · 设置选项的选中状态 — after"> |
| Android · 浅色 · 外观预览与时间线设置 | <img src="android/before/android-theme-settings-preview-light.png" width="300" alt="Android · 浅色 · 外观预览与时间线设置 — before"> | <img src="android/after/android-theme-settings-preview-light.png" width="300" alt="Android · 浅色 · 外观预览与时间线设置 — after"> |
| Android · 深色 · 外观预览与时间线设置 | <img src="android/before/android-theme-settings-preview-dark.png" width="300" alt="Android · 深色 · 外观预览与时间线设置 — before"> | <img src="android/after/android-theme-settings-preview-dark.png" width="300" alt="Android · 深色 · 外观预览与时间线设置 — after"> |
| Android · 浅色 · 个人资料设置 | <img src="android/before/android-theme-settings-profile-light.png" width="300" alt="Android · 浅色 · 个人资料设置 — before"> | <img src="android/after/android-theme-settings-profile-light.png" width="300" alt="Android · 浅色 · 个人资料设置 — after"> |
| Android · 深色 · 个人资料设置 | <img src="android/before/android-theme-settings-profile-dark.png" width="300" alt="Android · 深色 · 个人资料设置 — before"> | <img src="android/after/android-theme-settings-profile-dark.png" width="300" alt="Android · 深色 · 个人资料设置 — after"> |
| Android · 浅色 · 时间线设置 | <img src="android/before/android-theme-settings-timeline-light.png" width="300" alt="Android · 浅色 · 时间线设置 — before"> | <img src="android/after/android-theme-settings-timeline-light.png" width="300" alt="Android · 浅色 · 时间线设置 — after"> |
| Android · 深色 · 时间线设置 | <img src="android/before/android-theme-settings-timeline-dark.png" width="300" alt="Android · 深色 · 时间线设置 — before"> | <img src="android/after/android-theme-settings-timeline-dark.png" width="300" alt="Android · 深色 · 时间线设置 — after"> |
| Android · 浅色 · 输入区附件菜单 | <img src="android/before/android-theme-composer-attachments-menu-light.png" width="300" alt="Android · 浅色 · 输入区附件菜单 — before"> | <img src="android/after/android-theme-composer-attachments-menu-light.png" width="300" alt="Android · 浅色 · 输入区附件菜单 — after"> |
| Android · 深色 · 输入区附件菜单 | <img src="android/before/android-theme-composer-attachments-menu-dark.png" width="300" alt="Android · 深色 · 输入区附件菜单 — before"> | <img src="android/after/android-theme-composer-attachments-menu-dark.png" width="300" alt="Android · 深色 · 输入区附件菜单 — after"> |
| Android · 浅色 · 输入区有效期菜单 | <img src="android/before/android-theme-composer-expiry-menu-light.png" width="300" alt="Android · 浅色 · 输入区有效期菜单 — before"> | <img src="android/after/android-theme-composer-expiry-menu-light.png" width="300" alt="Android · 浅色 · 输入区有效期菜单 — after"> |
| Android · 深色 · 输入区有效期菜单 | <img src="android/before/android-theme-composer-expiry-menu-dark.png" width="300" alt="Android · 深色 · 输入区有效期菜单 — before"> | <img src="android/after/android-theme-composer-expiry-menu-dark.png" width="300" alt="Android · 深色 · 输入区有效期菜单 — after"> |
| Android · 浅色 · 原生输入区焦点 | <img src="android/before/android-theme-composer-focused-light.png" width="300" alt="Android · 浅色 · 原生输入区焦点 — before"> | <img src="android/after/android-theme-composer-focused-light.png" width="300" alt="Android · 浅色 · 原生输入区焦点 — after"> |
| Android · 深色 · 原生输入区焦点 | <img src="android/before/android-theme-composer-focused-dark.png" width="300" alt="Android · 深色 · 原生输入区焦点 — before"> | <img src="android/after/android-theme-composer-focused-dark.png" width="300" alt="Android · 深色 · 原生输入区焦点 — after"> |
| Android · 浅色 · 菜单交互后未聚焦的原生输入区 | <img src="android/before/android-theme-composer-resting-light.png" width="300" alt="Android · 浅色 · 菜单交互后未聚焦的原生输入区 — before"> | <img src="android/after/android-theme-composer-resting-light.png" width="300" alt="Android · 浅色 · 菜单交互后未聚焦的原生输入区 — after"> |
| Android · 深色 · 菜单交互后未聚焦的原生输入区 | <img src="android/before/android-theme-composer-resting-dark.png" width="300" alt="Android · 深色 · 菜单交互后未聚焦的原生输入区 — before"> | <img src="android/after/android-theme-composer-resting-dark.png" width="300" alt="Android · 深色 · 菜单交互后未聚焦的原生输入区 — after"> |
| Android · 浅色 · 消息、上传队列与连接状态 | <img src="android/before/android-theme-messages-queue-light.png" width="300" alt="Android · 浅色 · 消息、上传队列与连接状态 — before"> | <img src="android/after/android-theme-messages-queue-light.png" width="300" alt="Android · 浅色 · 消息、上传队列与连接状态 — after"> |
| Android · 深色 · 消息、上传队列与连接状态 | <img src="android/before/android-theme-messages-queue-dark.png" width="300" alt="Android · 深色 · 消息、上传队列与连接状态 — before"> | <img src="android/after/android-theme-messages-queue-dark.png" width="300" alt="Android · 深色 · 消息、上传队列与连接状态 — after"> |
| Android · 浅色 · 已选消息工具栏 | <img src="android/before/android-theme-selection-light.png" width="300" alt="Android · 浅色 · 已选消息工具栏 — before"> | <img src="android/after/android-theme-selection-light.png" width="300" alt="Android · 浅色 · 已选消息工具栏 — after"> |
| Android · 深色 · 已选消息工具栏 | <img src="android/before/android-theme-selection-dark.png" width="300" alt="Android · 深色 · 已选消息工具栏 — before"> | <img src="android/after/android-theme-selection-dark.png" width="300" alt="Android · 深色 · 已选消息工具栏 — after"> |
| Android · 浅色 · 已选消息操作 | <img src="android/before/android-theme-selection-actions-menu-light.png" width="300" alt="Android · 浅色 · 已选消息操作 — before"> | <img src="android/after/android-theme-selection-actions-menu-light.png" width="300" alt="Android · 浅色 · 已选消息操作 — after"> |
| Android · 深色 · 已选消息操作 | <img src="android/before/android-theme-selection-actions-menu-dark.png" width="300" alt="Android · 深色 · 已选消息操作 — before"> | <img src="android/after/android-theme-selection-actions-menu-dark.png" width="300" alt="Android · 深色 · 已选消息操作 — after"> |
| Android · 浅色 · 消息上下文菜单 | <img src="android/before/android-theme-message-menu-light.png" width="300" alt="Android · 浅色 · 消息上下文菜单 — before"> | <img src="android/after/android-theme-message-menu-light.png" width="300" alt="Android · 浅色 · 消息上下文菜单 — after"> |
| Android · 深色 · 消息上下文菜单 | <img src="android/before/android-theme-message-menu-dark.png" width="300" alt="Android · 深色 · 消息上下文菜单 — before"> | <img src="android/after/android-theme-message-menu-dark.png" width="300" alt="Android · 深色 · 消息上下文菜单 — after"> |
| Android · 浅色 · 消息删除确认 | <img src="android/before/android-theme-delete-dialog-light.png" width="300" alt="Android · 浅色 · 消息删除确认 — before"> | <img src="android/after/android-theme-delete-dialog-light.png" width="300" alt="Android · 浅色 · 消息删除确认 — after"> |
| Android · 深色 · 消息删除确认 | <img src="android/before/android-theme-delete-dialog-dark.png" width="300" alt="Android · 深色 · 消息删除确认 — before"> | <img src="android/after/android-theme-delete-dialog-dark.png" width="300" alt="Android · 深色 · 消息删除确认 — after"> |
| Android · 浅色 · 撤销设备确认 | <img src="android/before/android-theme-device-revoke-dialog-light.png" width="300" alt="Android · 浅色 · 撤销设备确认 — before"> | <img src="android/after/android-theme-device-revoke-dialog-light.png" width="300" alt="Android · 浅色 · 撤销设备确认 — after"> |
| Android · 深色 · 撤销设备确认 | <img src="android/before/android-theme-device-revoke-dialog-dark.png" width="300" alt="Android · 深色 · 撤销设备确认 — before"> | <img src="android/after/android-theme-device-revoke-dialog-dark.png" width="300" alt="Android · 深色 · 撤销设备确认 — after"> |
| Android · 浅色 · 消息编辑对话框 | <img src="android/before/android-theme-edit-dialog-light.png" width="300" alt="Android · 浅色 · 消息编辑对话框 — before"> | <img src="android/after/android-theme-edit-dialog-light.png" width="300" alt="Android · 浅色 · 消息编辑对话框 — after"> |
| Android · 深色 · 消息编辑对话框 | <img src="android/before/android-theme-edit-dialog-dark.png" width="300" alt="Android · 深色 · 消息编辑对话框 — before"> | <img src="android/after/android-theme-edit-dialog-dark.png" width="300" alt="Android · 深色 · 消息编辑对话框 — after"> |
| Android · 浅色 · 添加时间线对话框 | <img src="android/before/android-theme-timeline-add-dialog-light.png" width="300" alt="Android · 浅色 · 添加时间线对话框 — before"> | <img src="android/after/android-theme-timeline-add-dialog-light.png" width="300" alt="Android · 浅色 · 添加时间线对话框 — after"> |
| Android · 深色 · 添加时间线对话框 | <img src="android/before/android-theme-timeline-add-dialog-dark.png" width="300" alt="Android · 深色 · 添加时间线对话框 — before"> | <img src="android/after/android-theme-timeline-add-dialog-dark.png" width="300" alt="Android · 深色 · 添加时间线对话框 — after"> |
| Android · 浅色 · 移除时间线确认 | <img src="android/before/android-theme-timeline-remove-dialog-light.png" width="300" alt="Android · 浅色 · 移除时间线确认 — before"> | <img src="android/after/android-theme-timeline-remove-dialog-light.png" width="300" alt="Android · 浅色 · 移除时间线确认 — after"> |
| Android · 深色 · 移除时间线确认 | <img src="android/before/android-theme-timeline-remove-dialog-dark.png" width="300" alt="Android · 深色 · 移除时间线确认 — before"> | <img src="android/after/android-theme-timeline-remove-dialog-dark.png" width="300" alt="Android · 深色 · 移除时间线确认 — after"> |
| Android · 浅色 · API 令牌对话框 | <img src="android/before/android-theme-token-dialog-light.png" width="300" alt="Android · 浅色 · API 令牌对话框 — before"> | <img src="android/after/android-theme-token-dialog-light.png" width="300" alt="Android · 浅色 · API 令牌对话框 — after"> |
| Android · 深色 · API 令牌对话框 | <img src="android/before/android-theme-token-dialog-dark.png" width="300" alt="Android · 深色 · API 令牌对话框 — before"> | <img src="android/after/android-theme-token-dialog-dark.png" width="300" alt="Android · 深色 · API 令牌对话框 — after"> |
| Android · 浅色 · 标签名称与颜色对话框 | <img src="android/before/android-theme-tag-editor-light.png" width="300" alt="Android · 浅色 · 标签名称与颜色对话框 — before"> | <img src="android/after/android-theme-tag-editor-light.png" width="300" alt="Android · 浅色 · 标签名称与颜色对话框 — after"> |
| Android · 深色 · 标签名称与颜色对话框 | <img src="android/before/android-theme-tag-editor-dark.png" width="300" alt="Android · 深色 · 标签名称与颜色对话框 — before"> | <img src="android/after/android-theme-tag-editor-dark.png" width="300" alt="Android · 深色 · 标签名称与颜色对话框 — after"> |
| Android · 浅色 · API 令牌权限范围菜单 | <img src="android/before/android-theme-token-scope-menu-light.png" width="300" alt="Android · 浅色 · API 令牌权限范围菜单 — before"> | <img src="android/after/android-theme-token-scope-menu-light.png" width="300" alt="Android · 浅色 · API 令牌权限范围菜单 — after"> |
| Android · 深色 · API 令牌权限范围菜单 | <img src="android/before/android-theme-token-scope-menu-dark.png" width="300" alt="Android · 深色 · API 令牌权限范围菜单 — before"> | <img src="android/after/android-theme-token-scope-menu-dark.png" width="300" alt="Android · 深色 · API 令牌权限范围菜单 — after"> |
| Android · 浅色 · 搜索标签筛选菜单 | <img src="android/before/android-theme-search-tags-menu-light.png" width="300" alt="Android · 浅色 · 搜索标签筛选菜单 — before"> | <img src="android/after/android-theme-search-tags-menu-light.png" width="300" alt="Android · 浅色 · 搜索标签筛选菜单 — after"> |
| Android · 深色 · 搜索标签筛选菜单 | <img src="android/before/android-theme-search-tags-menu-dark.png" width="300" alt="Android · 深色 · 搜索标签筛选菜单 — before"> | <img src="android/after/android-theme-search-tags-menu-dark.png" width="300" alt="Android · 深色 · 搜索标签筛选菜单 — after"> |
| Android · 浅色 · 标签管理 | <img src="android/before/android-theme-tags-light.png" width="300" alt="Android · 浅色 · 标签管理 — before"> | <img src="android/after/android-theme-tags-light.png" width="300" alt="Android · 浅色 · 标签管理 — after"> |
| Android · 深色 · 标签管理 | <img src="android/before/android-theme-tags-dark.png" width="300" alt="Android · 深色 · 标签管理 — before"> | <img src="android/after/android-theme-tags-dark.png" width="300" alt="Android · 深色 · 标签管理 — after"> |
| Android · 浅色 · 设备与连接说明 | <img src="android/before/android-theme-devices-light.png" width="300" alt="Android · 浅色 · 设备与连接说明 — before"> | <img src="android/after/android-theme-devices-light.png" width="300" alt="Android · 浅色 · 设备与连接说明 — after"> |
| Android · 深色 · 设备与连接说明 | <img src="android/before/android-theme-devices-dark.png" width="300" alt="Android · 深色 · 设备与连接说明 — before"> | <img src="android/after/android-theme-devices-dark.png" width="300" alt="Android · 深色 · 设备与连接说明 — after"> |
| Android · 浅色 · 编辑冲突与最新版本 | <img src="android/before/android-theme-edit-conflict-light.png" width="300" alt="Android · 浅色 · 编辑冲突与最新版本 — before"> | <img src="android/after/android-theme-edit-conflict-light.png" width="300" alt="Android · 浅色 · 编辑冲突与最新版本 — after"> |
| Android · 深色 · 编辑冲突与最新版本 | <img src="android/before/android-theme-edit-conflict-dark.png" width="300" alt="Android · 深色 · 编辑冲突与最新版本 — before"> | <img src="android/after/android-theme-edit-conflict-dark.png" width="300" alt="Android · 深色 · 编辑冲突与最新版本 — after"> |
| Android · 浅色 · 导出目标选项 | <img src="android/before/android-theme-export-options-light.png" width="300" alt="Android · 浅色 · 导出目标选项 — before"> | <img src="android/after/android-theme-export-options-light.png" width="300" alt="Android · 浅色 · 导出目标选项 — after"> |
| Android · 深色 · 导出目标选项 | <img src="android/before/android-theme-export-options-dark.png" width="300" alt="Android · 深色 · 导出目标选项 — before"> | <img src="android/after/android-theme-export-options-dark.png" width="300" alt="Android · 深色 · 导出目标选项 — after"> |
| Android · 浅色 · 导航抽屉组件 | <img src="android/before/android-theme-navigation-light.png" width="300" alt="Android · 浅色 · 导航抽屉组件 — before"> | <img src="android/after/android-theme-navigation-light.png" width="300" alt="Android · 浅色 · 导航抽屉组件 — after"> |
| Android · 深色 · 导航抽屉组件 | <img src="android/before/android-theme-navigation-dark.png" width="300" alt="Android · 深色 · 导航抽屉组件 — before"> | <img src="android/after/android-theme-navigation-dark.png" width="300" alt="Android · 深色 · 导航抽屉组件 — after"> |
| Android · 浅色 · 时间线管理弹出菜单 | <img src="android/before/android-theme-navigation-menu-light.png" width="300" alt="Android · 浅色 · 时间线管理弹出菜单 — before"> | <img src="android/after/android-theme-navigation-menu-light.png" width="300" alt="Android · 浅色 · 时间线管理弹出菜单 — after"> |
| Android · 深色 · 时间线管理弹出菜单 | <img src="android/before/android-theme-navigation-menu-dark.png" width="300" alt="Android · 深色 · 时间线管理弹出菜单 — before"> | <img src="android/after/android-theme-navigation-menu-dark.png" width="300" alt="Android · 深色 · 时间线管理弹出菜单 — after"> |
| Android · 浅色 · 搜索结果 | <img src="android/before/android-theme-search-results-light.png" width="300" alt="Android · 浅色 · 搜索结果 — before"> | <img src="android/after/android-theme-search-results-light.png" width="300" alt="Android · 浅色 · 搜索结果 — after"> |
| Android · 深色 · 搜索结果 | <img src="android/before/android-theme-search-results-dark.png" width="300" alt="Android · 深色 · 搜索结果 — before"> | <img src="android/after/android-theme-search-results-dark.png" width="300" alt="Android · 深色 · 搜索结果 — after"> |
| Android · 浅色 · 搜索内容类型菜单 | <img src="android/before/android-theme-search-types-menu-light.png" width="300" alt="Android · 浅色 · 搜索内容类型菜单 — before"> | <img src="android/after/android-theme-search-types-menu-light.png" width="300" alt="Android · 浅色 · 搜索内容类型菜单 — after"> |
| Android · 深色 · 搜索内容类型菜单 | <img src="android/before/android-theme-search-types-menu-dark.png" width="300" alt="Android · 深色 · 搜索内容类型菜单 — before"> | <img src="android/after/android-theme-search-types-menu-dark.png" width="300" alt="Android · 深色 · 搜索内容类型菜单 — after"> |
| Android · 浅色 · 空白移动端时间线 | <img src="android/before/android-theme-timeline-empty-light.png" width="300" alt="Android · 浅色 · 空白移动端时间线 — before"> | <img src="android/after/android-theme-timeline-empty-light.png" width="300" alt="Android · 浅色 · 空白移动端时间线 — after"> |
| Android · 深色 · 空白移动端时间线 | <img src="android/before/android-theme-timeline-empty-dark.png" width="300" alt="Android · 深色 · 空白移动端时间线 — before"> | <img src="android/after/android-theme-timeline-empty-dark.png" width="300" alt="Android · 深色 · 空白移动端时间线 — after"> |
| Android · 浅色 · 时间线操作菜单 | <img src="android/before/android-theme-timeline-more-menu-light.png" width="300" alt="Android · 浅色 · 时间线操作菜单 — before"> | <img src="android/after/android-theme-timeline-more-menu-light.png" width="300" alt="Android · 浅色 · 时间线操作菜单 — after"> |
| Android · 深色 · 时间线操作菜单 | <img src="android/before/android-theme-timeline-more-menu-dark.png" width="300" alt="Android · 深色 · 时间线操作菜单 — before"> | <img src="android/after/android-theme-timeline-more-menu-dark.png" width="300" alt="Android · 深色 · 时间线操作菜单 — after"> |

</details>

## Android 额外状态：仅调整后

这 **11 张原始截图没有对应的上游截图**，不计入成对对比数量。其中七张没有记录所选主题，清单中的主题保留为 null，标题标为“主题未记录”，不会推断为系统模式。

| 状态（仅调整后） | 原始截图 |
| --- | --- |
| Android · 主题未记录 · 附件操作图标 · 仅调整后 | <img src="android/after/android-attachment-actions.png" width="300" alt="Android · 主题未记录 · 附件操作图标 · 仅调整后"> |
| Android · 主题未记录 · 360 dp 输入区 · 仅调整后 | <img src="android/after/android-composer-360.png" width="300" alt="Android · 主题未记录 · 360 dp 输入区 · 仅调整后"> |
| Android · 主题未记录 · 800 dp 输入区 · 仅调整后 | <img src="android/after/android-composer-800.png" width="300" alt="Android · 主题未记录 · 800 dp 输入区 · 仅调整后"> |
| Android · 主题未记录 · 图片尺寸设置 · 仅调整后 | <img src="android/after/android-image-size-settings.png" width="300" alt="Android · 主题未记录 · 图片尺寸设置 · 仅调整后"> |
| Android · 主题未记录 · 消息操作图标 · 仅调整后 | <img src="android/after/android-message-actions.png" width="300" alt="Android · 主题未记录 · 消息操作图标 · 仅调整后"> |
| Android · 主题未记录 · 320 dp 选择操作 · 仅调整后 | <img src="android/after/android-selection-actions-320.png" width="300" alt="Android · 主题未记录 · 320 dp 选择操作 · 仅调整后"> |
| Android · 深色 · 切换主题后保留输入焦点 · 仅调整后 | <img src="android/after/android-theme-focused-composer-dark.png" width="300" alt="Android · 深色 · 切换主题后保留输入焦点 · 仅调整后"> |
| Android · 浅色 · 切换主题后保留输入焦点 · 仅调整后 | <img src="android/after/android-theme-focused-composer-light.png" width="300" alt="Android · 浅色 · 切换主题后保留输入焦点 · 仅调整后"> |
| Android · 深色 · 次要按钮的键盘焦点 · 仅调整后 | <img src="android/after/android-theme-secondary-focus-dark.png" width="300" alt="Android · 深色 · 次要按钮的键盘焦点 · 仅调整后"> |
| Android · 浅色 · 次要按钮的键盘焦点 · 仅调整后 | <img src="android/after/android-theme-secondary-focus-light.png" width="300" alt="Android · 浅色 · 次要按钮的键盘焦点 · 仅调整后"> |
| Android · 主题未记录 · 时间线图片预览设置 · 仅调整后 | <img src="android/after/android-timeline-image-preview.png" width="300" alt="Android · 主题未记录 · 时间线图片预览设置 · 仅调整后"> |

## 历史证据

[此前的细化图库](https://github.com/Xalalau/ferry/tree/93e53697ee590c048c2c4de6ca1b1b1e1d6d3fa5/.github/pr-assets/balanced-themes/refinement-2026-12-11) 保留为历史档案，其中较早的平衡主题截图不作为本次对比的调整前来源。
