# Android 紧凑输入区证据

> **历史证据：2026-12-12。** 本图集早于 Send 可见性与 Message 占位文字的细化修改；测试和截图仅属于下文标明的源版本。当前变更见 [2026-12-15 审查](../2026-12-15/README.zh-Hans.md)。

[English](README.md) | 简体中文

**已接受源码：** [208f638ec3bf8e2de6471e7a146ac0ee4d856345](https://github.com/Xalalau/ferry/commit/208f638ec3bf8e2de6471e7a146ac0ee4d856345)。Android 树：6f32e832a7c2c4efa6fbce43542779a02243ca0e。

**Before：** 精确上游 [ce377d0795f7665b83c8f5d5a668a06484d04855](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855)，不是此前的审查实现。

**CI：** [48982512378](https://github.com/Xalalau/ferry/actions/runs/48982512378)，工具提交 b16537f36a67e8426266439710b4779dbd95939c。完整候选运行通过 53 个套件中的 379 个测试（仓库原有 376 个测试，加 3 个外部截图方法），无失败、错误或跳过；Debug lint 和构建通过。Lint 为 41 个警告、2 个提示，无 Error/Fatal。新增的唯一警告建议用 KTX Canvas.withClip 简化标准 save/clip/restore 代码。Before 只执行 3 个外部截图方法，不代表完整上游测试套件。

## 范围与结果

28 张原始 PNG 构成明暗两种主题下的 14 对 Before/After。七种状态包括窄屏空闲、空编辑器聚焦、带草稿聚焦、草稿失焦、草稿再次聚焦、宽屏空闲和宽屏聚焦。截图中的实际输入区宽度为 360dp 或 800dp，使用正常字体比例。现有测试及外部工具还验证放大字体、极窄宽度回退、编辑器身份、草稿、选择范围与 IME 连续性。

窄屏输入区失焦时仅占一行；聚焦后恢复原有写作区。原生草稿预览仅在绘制时裁剪到当前原生文字行，不修改文字、选择、输入类型、滚动状态或触控目标。聚焦、宽屏和再次聚焦的十对图像与上游逐字节相同。仅窄屏空闲提示及草稿的四对图像发生变化。

这些图像来自真实生产 Compose Composer 子树，使用 Robolectric 4.18.1、Android SDK 36、Native Graphics 和实际 EditText 渲染，未经编辑。它们不是物理设备或完整应用截图。工具使用合成文字和原生焦点、文字、选择 API。APK 另行执行 Release 构建及最终 main 来源验证。

## 回执

- [CI 验证](validation.json)、[源码输入](source-inputs.json)、[图像清单](manifest.json)与[原始校验和](SHA256SUMS)完整保留 CI 制品内容。
- [视觉审查](visual-review.json)单独记录完成的检查；原始 CI 文件中的待审查字段不作修改。
- [审查校验和](REVIEW_SHA256SUMS)覆盖整个证据目录。
- GitHub 制品 16620431970 ZIP SHA-256：e0dea405fc4954478f502b668e4af78f2195df3ad4181c9c50e000802f147f16。

## Before 与 After

### 窄屏空闲 — 360dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-narrow-idle-light.png) | ![浅色 After](after/android-compact-composer-narrow-idle-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-narrow-idle-dark.png) | ![深色 After](after/android-compact-composer-narrow-idle-dark.png) |

### 窄屏聚焦 — 360dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-narrow-focused-light.png) | ![浅色 After](after/android-compact-composer-narrow-focused-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-narrow-focused-dark.png) | ![深色 After](after/android-compact-composer-narrow-focused-dark.png) |

### 窄屏草稿聚焦 — 360dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-narrow-draft-focused-light.png) | ![浅色 After](after/android-compact-composer-narrow-draft-focused-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-narrow-draft-focused-dark.png) | ![深色 After](after/android-compact-composer-narrow-draft-focused-dark.png) |

### 窄屏草稿失焦 — 360dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-narrow-draft-blurred-light.png) | ![浅色 After](after/android-compact-composer-narrow-draft-blurred-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-narrow-draft-blurred-dark.png) | ![深色 After](after/android-compact-composer-narrow-draft-blurred-dark.png) |

### 窄屏草稿再次聚焦 — 360dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-narrow-draft-refocused-light.png) | ![浅色 After](after/android-compact-composer-narrow-draft-refocused-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-narrow-draft-refocused-dark.png) | ![深色 After](after/android-compact-composer-narrow-draft-refocused-dark.png) |

### 宽屏空闲 — 800dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-wide-idle-light.png) | ![浅色 After](after/android-compact-composer-wide-idle-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-wide-idle-dark.png) | ![深色 After](after/android-compact-composer-wide-idle-dark.png) |

### 宽屏聚焦 — 800dp

| 主题 | Before 上游 | After |
|---|---|---|
| 浅色 | ![浅色 Before](before/android-compact-composer-wide-focused-light.png) | ![浅色 After](after/android-compact-composer-wide-focused-light.png) |
| 深色 | ![深色 Before](before/android-compact-composer-wide-focused-dark.png) | ![深色 After](after/android-compact-composer-wide-focused-dark.png) |
