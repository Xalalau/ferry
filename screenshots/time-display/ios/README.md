# iOS time display

English | [简体中文](README.zh-Hans.md)

**Historical / superseded.** This gallery and its validation receipts describe the earlier server-default proposal. They do not validate the current local-only source. Any pending/rerun notes below are historical. See the [current 2026-12-13 review](../review-2026-12-13/README.md).

Real production-app captures from iPhone 17 Pro / iOS 26.5 Simulator, connected to an actual loopback Ferry server. These four accepted pairs cover timeline and Devices in both themes. Settings and feature demonstrations are still being validated.

Both versions use the same semantic fixture and viewport. Message instants and the Harbor laptop connection date are fixed UTC values; presence and free storage can vary with the runtime. PNG pixels are not retouched.

- Before: ce377d0795f7665b83c8f5d5a668a06484d04855
- After: f99a4342c944e62faf2d1c61eafbe28a92003a35
- Server: 9c4289fbb9cfaf57b37be27fdf8d347e69e656cf
- [Manifest](manifest.json) · [Before receipt](receipts/before-accepted-scenes.json) · [After receipt](receipts/after-accepted-scenes.json)

Native unit tests passed 228/228 with no skips. The two original UI runs later failed to reveal Settings in the collapsed menu; those overall UI gates remain recorded as failures. Only scenes with completed display assertions and verified hashes are reused. A corrected helper is rerunning the affected journeys.

- [Unit-test count](receipts/candidate-unit.test-count.json)

| State | Upstream Before | After |
| --- | --- | --- |
| timeline · light · UTC | ![Before timeline light](before/attachments/before-light-paired-timeline-utc.png) | ![After timeline light](after/attachments/after-light-paired-timeline-utc.png) |
| timeline · dark · UTC | ![Before timeline dark](before/attachments/before-dark-paired-timeline-utc.png) | ![After timeline dark](after/attachments/after-dark-paired-timeline-utc.png) |
| devices · light · UTC | ![Before devices light](before/attachments/before-light-paired-devices-utc.png) | ![After devices light](after/attachments/after-light-paired-devices-utc.png) |
| devices · dark · UTC | ![Before devices dark](before/attachments/before-dark-paired-devices-utc.png) | ![After devices dark](after/attachments/after-dark-paired-devices-utc.png) |
