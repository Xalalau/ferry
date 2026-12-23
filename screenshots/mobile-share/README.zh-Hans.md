# 在 Android 上分享到 FerryDrop

[English](README.md)

系统分享菜单打开独立的确认界面。此处使用模拟的付款凭证和照片。用户必须选中一条目标时间线才能点 Send。

| 选择时间线 | 浅色模式确认 | 深色模式确认 |
| --- | --- | --- |
| ![尚未选择目标](compose/share-choose-light.png) | ![已选 Receipts，可以发送](compose/share-review-light.png) | ![深色模式下的同一选择](compose/share-review-dark.png) |

这三张 360 × 720 mdpi 截图使用 API 36 的 Robolectric Native Graphics 渲染实际 Compose 界面。这是新增入口，三列展示同一版本的不同状态。渲染测试不涉及跨应用操作或真机。

Android 源码为 [955a2258](https://github.com/Xalalau/ferry/commit/955a2258a64f2e4b94f5fb23e4b2c23fc583d3a7)，目录树为 `34c75654800440e2d6269ce639050da71af81c50`。[专项 JUnit 结果](tests/)来自 sandboxd 的完整测试。59 组 432 个测试全部通过，无跳过。Debug lint 报告 44 条警告、2 条提示，无错误。截图另行在同一份 Android 源码上生成。

```sh
cd android
./gradlew :app:testDebugUnitTest :app:lintDebug :app:assembleDebug
FERRY_SCREENSHOTS=/tmp/share-final ./gradlew :app:testDebugUnitTest --tests '*ShareScreenTest' --tests '*IncomingShareTest' --tests '*ShareViewModelTest'
```
