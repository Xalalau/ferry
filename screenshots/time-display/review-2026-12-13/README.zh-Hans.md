# 本机时间显示评审 — 2026-12-13

[English](README.md) | 简体中文

[PR #111](https://github.com/max1874/ferry/pull/111) 在 [Max 明确范围](https://github.com/max1874/ferry/pull/111#issuecomment-7665543650)后的当前证据：时间戳仍为 UTC，移除服务器统一显示时区，每个浏览器或原生安装可自行覆盖其系统显示时区。本机覆盖默认关闭。

## 来源与证据边界

- PR 源码及干净的 Web 截图二进制：[60777d419b9fffd035dcbcda6d503051b9c8f6e6](https://github.com/Xalalau/ferry/commit/60777d419b9fffd035dcbcda6d503051b9c8f6e6)。
- Fork main 集成：[d1212afa340fb9363f3edbf457d33d6cfcdaafe0](https://github.com/Xalalau/ferry/commit/d1212afa340fb9363f3edbf457d33d6cfcdaafe0)。Android 测试、lint、APK 与截图使用此集成的 `android` 树 `11abf7196b5833bc9d662f71b20ed29f6ab04ff7`。其中保留 fork 原有的编辑器改进；PR 的时区实现与专项测试未改变。
- Web 渲染器：**Playwright 1.65.2 配合 Chromium 158.0.8127.107**（`/usr/bin/chromium`，Alpine Linux），连接实际本机构建的 Ferry 服务器。合成浏览器样本使用 `en-GB` 和系统时区 `America/Sao_Paulo`。两个最终服务器二进制均报告 `vcs.modified=false`；完整源提交与哈希见[二进制来源](validation/binary-provenance.json)。
- Android 渲染器：**Robolectric 4.18.1 Native Graphics，Android SDK 36**，使用合成内容与传输渲染生产 Compose UI。这是 Linux 中的屏幕/组件截图，不是物理设备或局域网验收。
- 下方 **22 张原始 PNG**包括 **12 张 Web** 和 **10 张 Android** 截图，均为当前演示，不是上游 Before/After 对比。PNG 字节未修改。[清单](manifest.json) · [SHA-256 校验和](SHA256SUMS) · [验证记录](validation-receipt.json)。

界面不再包含服务器默认时区选择器以及时区 Save/冲突控件。现有本机 Settings 控件仅在开启自定义选项后显示 **Device time zone**。关闭后恢复系统时区，同时保留已保存的选择。

## Web Settings

截图涵盖浅色、深色及 **1280 × 900**、**390 × 844**、**320 × 760** 三种视口。两种显示状态都使用 `America/Sao_Paulo`：一种跟随系统，另一种明确保存本机选择。这些截图展示控件范围与响应式布局。跨时区转换、系统时区变化、持久化以及 UTC 传输不变由下方记录的浏览器测试覆盖。

### 浅色

| 视口 | 跟随系统时区 | 开启本机覆盖 |
| --- | --- | --- |
| 1280 × 900 | ![浅色 1280 × 900 跟随系统](web/light-desktop-system-default.png) | ![浅色 1280 × 900 本机覆盖](web/light-desktop-device-override.png) |
| 390 × 844 | ![浅色 390 × 844 跟随系统](web/light-mobile-system-default.png) | ![浅色 390 × 844 本机覆盖](web/light-mobile-device-override.png) |
| 320 × 760 | ![浅色 320 × 760 跟随系统](web/light-small-system-default.png) | ![浅色 320 × 760 本机覆盖](web/light-small-device-override.png) |

### 深色

| 视口 | 跟随系统时区 | 开启本机覆盖 |
| --- | --- | --- |
| 1280 × 900 | ![深色 1280 × 900 跟随系统](web/dark-desktop-system-default.png) | ![深色 1280 × 900 本机覆盖](web/dark-desktop-device-override.png) |
| 390 × 844 | ![深色 390 × 844 跟随系统](web/dark-mobile-system-default.png) | ![深色 390 × 844 本机覆盖](web/dark-mobile-device-override.png) |
| 320 × 760 | ![深色 320 × 760 跟随系统](web/dark-small-system-default.png) | ![深色 320 × 760 本机覆盖](web/dark-small-device-override.png) |

## Android

Settings 使用 **360 × 900 dp、mdpi** 样本，系统时区为 `America/Sao_Paulo`。本机覆盖演示选择 `Asia/Kathmandu`。搜索 Kathmandu 时，选择器仍保留已选中的 São Paulo 行；该对话框直接捕获为 **338 × 312 px** 节点。

消息行表面使用 **360 × 640 dp、mdpi**，包含两个固定 UTC 时间点：`2026-01-01T00:30:00Z` 与 `2026-03-08T07:00:00Z`。跟随样本的 UTC 系统时显示 **00:30 / 07:00**；启用已保存的 `America/New_York` 选择后显示 **19:30 / 03:00**。测试断言原始 UTC 字符串不变，并在关闭覆盖后恢复 UTC 显示。

| 当前演示 | 浅色 | 深色 |
| --- | --- | --- |
| 跟随 Android 系统时区 | ![Android 浅色跟随系统](android/android-timezone-system-light.png) | ![Android 深色跟随系统](android/android-timezone-system-dark.png) |
| Kathmandu 本机覆盖 | ![Android 浅色本机覆盖](android/android-timezone-device-light.png) | ![Android 深色本机覆盖](android/android-timezone-device-dark.png) |
| 可搜索的原生选择器 | ![Android 浅色选择器](android/android-timezone-picker-light.png) | ![Android 深色选择器](android/android-timezone-picker-dark.png) |
| 跟随 UTC 的消息行 | ![Android 浅色 UTC 消息行](android/android-timezone-timeline-utc-light.png) | ![Android 深色 UTC 消息行](android/android-timezone-timeline-utc-dark.png) |
| 同一时间点在纽约的显示 | ![Android 浅色纽约消息行](android/android-timezone-timeline-new-york-light.png) | ![Android 深色纽约消息行](android/android-timezone-timeline-new-york-dark.png) |

## 验证记录

| 检查 | 记录结果 | 来源与记录 |
| --- | --- | --- |
| Web 时间显示单元测试 | **5 / 5 通过**，无跳过 | 最终 PR；[日志](validation/web-time-display-unit.log) |
| Web 模拟服务回归场景 | **52 / 52 通过**，无跳过 | PR 生产资源与实际运行的四个测试文件同最终 PR 完全一致；[日志](validation/web-mocked-regressions.log) |
| 最终 Web 截图运行 | **1 / 1 通过**，无跳过 | 干净的最终 PR 二进制；[日志](validation/web-final-captures.log) |
| Web 时间显示与过期集成测试 | **最终单次运行 11 / 11 通过**，无跳过：8 个时区、3 个过期场景 | 干净的最终 main 二进制；[日志](validation/main-web-time-display-and-expiry.log) |
| Android 单元与 Compose 测试 | **397 / 397 通过**，失败/错误/跳过均为 0；其中包括 **21** 个时区专项测试 | 上述 main Android 树；[记录](validation/ferry-android-validation.json)与[构建日志](validation/ferry-android-final-glibc.log) |
| Android release lint 与构建 | 均通过；lint 有 **0 个错误、43 个警告**，`TimeDisplay.kt` 与 `TimeZoneSettings.kt` 无问题记录 | 同一份 [Android 记录](validation/ferry-android-validation.json)列出警告类别与已验证 APK |
| Go 测试套件 | 在 `TZ=Pacific/Kiritimati`、`GOMAXPROCS=2` 下执行 `go test -p 2 -count=1 ./...` 通过 | 生产提交 `fed13c38917d11b29fbe968b3bd40044d2a10f23`；全部 Go 文件、`go.mod` 与 `go.sum` 在最终 PR/main 中均未改变；[日志](validation/go-tests.log) |
| Go vet | 通过，退出码 0，输出为空 | 最终 PR；[记录](validation-receipt.json) |
| 共享主题调色板 | 检查器通过，**1 / 1 测试通过**，无跳过 | 最终 main；[日志](validation/theme-palette.log) |
| 仓库策略与源码空白检查 | 均通过，退出码 0 | 最终 main；[策略日志](validation/repository-policy.log)与[记录](validation-receipt.json) |

最终 Web 集成运行在修正此前浏览器测试的时区模拟控制冲突后完成。**11 / 11** 来自一次干净的完整重跑，并非拼接多个部分运行的结果。策略日志保留了一条 `xargs` 选项警告，同时记录检查成功。

另行提供的 Android 评审 APK 为 **FerryDrop 1.0.3（版本代码 5）**，大小 **10,528,379 字节**，SHA-256 为 `0db6d97de87ea1db33bfca12fd6c38633421f6f5897d87d71c8a95313aa88e7f`。该 APK 使用临时本机评审签名身份。签名验证与 16 KiB 原生库页对齐检查均通过；证书详情及 Android 要求见 Android 记录。此证据分支不保存 APK。

## iOS

当前仅本机时区源码已进行静态评审。本任务完全在 Linux sandboxd 中执行，因此**没有**生成当前原生构建、模拟器测试运行或更新后的 iOS 截图。本环境无法进行原生验证。此前 iOS 截图和旧测试总数属于已被取代的实现，不能验证当前源码。

## 历史证据

此前的 [Web](../web/README.zh-Hans.md)、[Android](../android/README.zh-Hans.md) 与 [iOS](../ios/README.zh-Hans.md) 图库保留已被取代的服务器默认时区方案及其原始来源记录。本次评审范围应以上方当前章节为准。[证据总览](../README.zh-Hans.md)。
