# Android time display

English | [简体中文](README.zh-Hans.md)

**Historical / superseded.** This gallery and its validation receipts describe the earlier server-default proposal. They do not validate the current local-only source. Any pending/rerun notes below are historical. See the [current 2026-12-13 review](../review-2026-12-13/README.md).

Production Compose UI rendered with Robolectric SDK 36 Native Graphics using synthetic data and transport. This is not physical-device or LAN end-to-end acceptance. Comparisons and Settings use 360×900 dp, timeline demonstrations use 360×640 dp, and picker images capture the native dialog surface.

- Before: `ce377d0795f7665b83c8f5d5a668a06484d04855`
- After: `00aa18020d9f8544052a0e21ab2d35f392b81cd0`
- [Validation run](https://github.com/Xalalau/ferry/actions/runs/49039516821)
- [source-inputs.json](source-inputs.json) · [validation-receipt.json](validation-receipt.json)

Follow-up 0157eb7 changes only three lines of older-server compatibility copy, outside the captured states. The final main Release validation tests that version again.

## Upstream versus implementation

| State | Before | After |
| --- | --- | --- |
| settings-light | ![Before settings-light](before-upstream/android-timezone-comparison-settings-light.png) | ![After settings-light](after-comparison/android-timezone-comparison-settings-light.png) |
| settings-dark | ![Before settings-dark](before-upstream/android-timezone-comparison-settings-dark.png) | ![After settings-dark](after-comparison/android-timezone-comparison-settings-dark.png) |
| timeline-light | ![Before timeline-light](before-upstream/android-timezone-comparison-timeline-light.png) | ![After timeline-light](after-comparison/android-timezone-comparison-timeline-light.png) |
| timeline-dark | ![Before timeline-dark](before-upstream/android-timezone-comparison-timeline-dark.png) | ![After timeline-dark](after-comparison/android-timezone-comparison-timeline-dark.png) |

## After-only demonstrations

The UTC timeline comparison PNGs are identical, confirming no incidental visual changes. The separate demonstrations below show the New York override and DST conversion.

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

