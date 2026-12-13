# Android 时间显示

[English](README.md) | 简体中文

**历史 / 已被取代。** 本图库及验证记录描述此前的服务器默认时区方案，不能验证当前仅本机源码。下方待完成或重跑备注均属历史。请查看 [2026-12-13 当前评审](../review-2026-12-13/README.zh-Hans.md)。

生产 Compose 界面由 Robolectric SDK 36 Native Graphics 渲染，使用合成数据和传输。这不是物理设备或局域网端到端验收。对比与 Settings 为 360×900 dp，时间演示为 360×640 dp；picker 图像仅包含原生对话框表面。

- Before: `ce377d0795f7665b83c8f5d5a668a06484d04855`
- After: `00aa18020d9f8544052a0e21ab2d35f392b81cd0`
- [测试运行](https://github.com/Xalalau/ferry/actions/runs/49039516821)
- [source-inputs.json](source-inputs.json) · [validation-receipt.json](validation-receipt.json)

后续提交 0157eb7 仅修改旧服务器兼容性提示的三行文字，不涉及这些截图场景。主分支最终 Release 会再次测试该版本。

## 上游与实现的对比

| 场景 | Before | After |
| --- | --- | --- |
| settings-light | ![Before settings-light](before-upstream/android-timezone-comparison-settings-light.png) | ![After settings-light](after-comparison/android-timezone-comparison-settings-light.png) |
| settings-dark | ![Before settings-dark](before-upstream/android-timezone-comparison-settings-dark.png) | ![After settings-dark](after-comparison/android-timezone-comparison-settings-dark.png) |
| timeline-light | ![Before timeline-light](before-upstream/android-timezone-comparison-timeline-light.png) | ![After timeline-light](after-comparison/android-timezone-comparison-timeline-light.png) |
| timeline-dark | ![Before timeline-dark](before-upstream/android-timezone-comparison-timeline-dark.png) | ![After timeline-dark](after-comparison/android-timezone-comparison-timeline-dark.png) |

## 仅 After：功能演示

UTC timeline 对比的 PNG 完全相同，说明没有额外视觉变化；下面独立展示 New York 覆盖与 DST 转换。

### server

| Light | Dark |
| --- | --- |
| ![server light](after-demonstrations/android-timezone-server-light.png) | ![server dark](after-demonstrations/android-timezone-server-dark.png) |

### device

| Light | Dark |
| --- | --- |
| ![device light](after-demonstrations/android-timezone-device-light.png) | ![device dark](after-demonstrations/android-timezone-device-dark.png) |

### picker

| Light | Dark |
| --- | --- |
| ![picker light](after-demonstrations/android-timezone-picker-light.png) | ![picker dark](after-demonstrations/android-timezone-picker-dark.png) |

### timeline-utc

| Light | Dark |
| --- | --- |
| ![timeline-utc light](after-demonstrations/android-timezone-timeline-utc-light.png) | ![timeline-utc dark](after-demonstrations/android-timezone-timeline-utc-dark.png) |

### timeline-new-york

| Light | Dark |
| --- | --- |
| ![timeline-new-york light](after-demonstrations/android-timezone-timeline-new-york-light.png) | ![timeline-new-york dark](after-demonstrations/android-timezone-timeline-new-york-dark.png) |

