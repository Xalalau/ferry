# 紧凑消息输入区：更好地利用书写空间

> [English](README.md) | 简体中文

窄输入区只有在未获焦且草稿去除首尾空白后为空时才收起。点击背景和平台取消编辑操作会真正移除焦点；非空白草稿保留完整书写空间。正常宽布局及待发送附件操作继续可用。

## 当前修正 — 2026-12-15

[当前行为、亮色／暗色截图及验证](2026-12-15-focus/README.zh-Hans.md)。

PR 提交 [708a2936](https://github.com/Xalalau/ferry/commit/708a29369074420c6306f2f20499c7be6b70e739) 已集成到 main [cab76663](https://github.com/Xalalau/ferry/commit/cab766637b51f8f609267e81faa8e34fe1cd886d)。Android 在 PR 上通过 19 项输入区测试，在 main 上通过 411 项测试，均为 0 失败、0 错误、0 跳过。Web 通过 9 项输入区场景及 3 项浏览器草稿场景。Linux 环境仍未执行 iOS 原生验证。

## 较早证据

- [原始 2026-12-15 空间对比及验证](README.2026-12-15-before-focus.zh-Hans.md)
- [原始配对 upstream 图集](2026-12-15/README.zh-Hans.md)
- [2026-12-12 概览](README.2026-12-12.zh-Hans.md)

较早截图保留精确源码及执行结果。旧的非空白草稿收起行为已由当前修正取代。
