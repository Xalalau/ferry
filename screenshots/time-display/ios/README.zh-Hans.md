# iOS 时间显示

[English](README.md) | 简体中文

**历史 / 已被取代。** 本图库及验证记录描述此前的服务器默认时区方案，不能验证当前仅本机源码。下方待完成或重跑备注均属历史。请查看 [2026-12-13 当前评审](../review-2026-12-13/README.zh-Hans.md)。

iPhone 17 Pro / iOS 26.5 Simulator 中的真实生产应用截图，连接实际本地 Ferry 服务器。这里保留两个主题的 timeline 与 Devices 四组成对截图。Settings 与功能演示仍在验证。

两个版本使用相同的语义数据与视口。消息与 Harbor laptop 的连接时间是固定 UTC 时间；在线状态和空闲存储等系统信息可以随运行变化。没有重绘或修改 PNG 像素。

- Before: ce377d0795f7665b83c8f5d5a668a06484d04855
- After: f99a4342c944e62faf2d1c61eafbe28a92003a35
- Server: 9c4289fbb9cfaf57b37be27fdf8d347e69e656cf
- [Manifest](manifest.json) · [Before receipt](receipts/before-accepted-scenes.json) · [After receipt](receipts/after-accepted-scenes.json)

原生单元测试为 228/228，通过且无跳过。两个原始 UI 运行稍后在收起的菜单中找不到 Settings，整体 UI gate 仍记录为失败。仅复用已通过显示断言并验证哈希的截图；修正后的辅助程序正在重跑受影响场景。

- [Unit-test count](receipts/candidate-unit.test-count.json)

| 场景 | Upstream Before | After |
| --- | --- | --- |
| timeline · light · UTC | ![Before timeline light](before/attachments/before-light-paired-timeline-utc.png) | ![After timeline light](after/attachments/after-light-paired-timeline-utc.png) |
| timeline · dark · UTC | ![Before timeline dark](before/attachments/before-dark-paired-timeline-utc.png) | ![After timeline dark](after/attachments/after-dark-paired-timeline-utc.png) |
| devices · light · UTC | ![Before devices light](before/attachments/before-light-paired-devices-utc.png) | ![After devices light](after/attachments/after-light-paired-devices-utc.png) |
| devices · dark · UTC | ![Before devices dark](before/attachments/before-dark-paired-devices-utc.png) | ![After devices dark](after/attachments/after-dark-paired-devices-utc.png) |
