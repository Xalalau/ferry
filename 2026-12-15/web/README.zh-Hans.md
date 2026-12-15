# Web：更有效地利用消息输入区空间

> [English](README.md) | 简体中文

此改动更有效地利用输入区空间。窄布局在静止时收起书写行，为会话保留更多位置；紧凑输入框同时获得之前由 Send 占用的宽度。激活同一个输入框后恢复完整书写行；添加附件后立即提供 Send。

下列图片均为未经编辑的生产 Web 界面截图，环境为 Alpine Linux、Chromium 158.0.8127.107 和 Playwright 1.65.2。窄视口为 390 × 840 CSS 像素，宽视口为 1280 × 840。它们是浏览器截图，不是 Android 或 iOS 截图。

## 静止时节省纵向空间

Before 来自真实上游 [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855)。After 使用已提交到 [4278c79](https://github.com/Xalalau/ferry/commit/4278c79ddddf3f05d2e917be3ca496e9a1c6430e) 的 Web 资源；[集成收据](../integration.json) 核对了精确哈希。

两列使用相同视口、消息正文、主题，以及空且未获焦的编辑器。测试消息时间戳由不同运行生成，因此不声称整幅图片逐像素一致。

| 主题 | 上游：静止时仍保留书写行，高 106 px | After：静止时收起，高 60 px |
| --- | --- | --- |
| Light | ![上游浅色：静止时输入区仍占两行](before/composer-light-resting-narrow.png) | ![After 浅色：Message 和隐藏的 Send 节省空间](after/composer-light-compact.png) |
| Dark | ![上游深色：静止时输入区仍占两行](before/composer-dark-resting-narrow.png) | ![After 深色：Message 和隐藏的 Send 节省空间](after/composer-dark-compact.png) |

**在此配置中，静止输入区为会话归还了 46 个纵向像素。** 原有颜色、边框、圆角、控件尺寸和编辑器继续使用。

## 利用紧凑输入框的宽度，需要时恢复控件

以下是同一提议实现在相同窄视口下的不同状态。紧凑静止输入框拥有 **131 px 可用文字宽度**，而同一紧凑行显示 Send 时为 **85 px**：隐藏 42 px 的按钮及 4 px 间距后，向输入框归还 **46 px**。展开后则提供更大的完整书写行，其可用文字宽度为 269 px。

| 主题 | 紧凑、无附件：Message，隐藏 Send | 编辑：恢复上下文提示和 Send | 紧凑、有附件：Message，显示 Send |
| --- | --- | --- | --- |
| Light | ![浅色紧凑输入框获得 Send 的宽度](after/composer-light-compact.png) | ![浅色编辑器在控件上方展开](after/composer-light-expanded.png) | ![浅色附件队列恢复 Send](after/composer-light-attachment.png) |
| Dark | ![深色紧凑输入框获得 Send 的宽度](after/composer-dark-compact.png) | ![深色编辑器在控件上方展开](after/composer-dark-expanded.png) | ![深色附件队列恢复 Send](after/composer-dark-attachment.png) |

附件仍使用控件上方的普通队列。117 px 总高度包含该队列；没有队列时输入区高 60 px。文件仍需明确按 Send 才会发送。

## 宽输入区保留既有布局

同行书写空间足够时，Send 继续可见，并保留原有上下文占位文字。此处两个版本的高度均为 60 px，可用输入宽度均为 509 px。

| 主题 | 上游宽布局 | After 宽布局 |
| --- | --- | --- |
| Light | ![上游宽布局浅色输入区](before/composer-light-wide.png) | ![After 宽布局浅色输入区保留 Send](after/composer-light-wide.png) |
| Dark | ![上游宽布局深色输入区](before/composer-dark-wide.png) | ![After 宽布局深色输入区保留 Send](after/composer-dark-wide.png) |

## 证据与边界

八种不同的输入区场景均有基于最终生产资源的通过结果。完整运行记录为七项通过、一项测试同步失败；修正该测试后，受影响场景单独通过。其他检查全部通过：五项草稿或命令测试、三项队列/拖放/粘贴测试、两项阅读位置测试、一项主题测试及调色板检查器。[完整收据](receipts/web-review.zh-Hans.md) 保留精确命令、结果及 reduced-motion 焦点问题的修复说明。

- [Before 的源码、二进制、图片哈希及几何数据](before/manifest.json)
- [After 各状态尺寸](after/composer-space-metrics.json)
- [展示的 12 张原始 PNG 校验和](images.json)
- [After 构建输入](receipts/web-after-source.json)
- [源码、测试及日志校验和清单](receipts/web-checksum-manifest.json)

After 二进制在最终资源提交前构建；收据明确记录这一点，并将全部 78 个资源哈希与功能提交匹配。源码校验和清单还列出三张辅助测试截图，它们不属于本页的 12 张图集。上述测量只证明此浏览器配置，不代表 Safari 或物理设备验收。
