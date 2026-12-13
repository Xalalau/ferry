# Ferry 时间显示证据

[English](README.md) | 简体中文

[PR #111](https://github.com/max1874/ferry/pull/111) 的真实截图。Before 指上游 max1874/ferry 提交 ce377d0795f7665b83c8f5d5a668a06484d04855。After 指已实现的时间显示功能，各平台记录实际使用的精确源提交。

| 平台 | 匹配 Before / After 对比 | 仅 After 演示 | 渲染器与图库 |
| --- | ---: | ---: | --- |
| Web | 24 | 14 | [Chromium 桌面、移动与窄屏](web/README.zh-Hans.md) |
| Android | 4 | 10 | [生产 Compose、SDK 36 Native Graphics](android/README.zh-Hans.md) |
| iOS | 4 已接受；2 待完成 | 待完成 | [原生 Simulator timeline/Devices 对比](ios/README.zh-Hans.md)；Settings 正在验证。 |

这 88 张原始截图涵盖两个主题。Web 图库包括 Settings、timeline、收藏、搜索、标签与消息类型筛选。原生与浏览器渲染器分别标注；Android 组件渲染不被视为物理设备或局域网端到端验收。

成对对比使用相同数据、主题和视口。新控件与 UTC/New York 演示单独列出，绝不作为上游 Before。PNG 像素未经修改，清单记录源提交、数据与图像哈希。

服务器保存 UTC 时间点。演示只改变显示，包括跨日与夏令时转换。参见[实现契约](https://github.com/Xalalau/ferry/blob/feat/display-timezones/docs/time-display.zh-Hans.md)。

## 来源与验证记录

- [Web 清单](web/manifest.json)
- [Android 来源](android/source-inputs.json)与[验证记录](android/validation-receipt.json)
- [Android 测试、lint 与构建](https://github.com/Xalalau/ferry/actions/runs/49039516821)

完整验证与证据就绪前，PR 保持草稿状态。
