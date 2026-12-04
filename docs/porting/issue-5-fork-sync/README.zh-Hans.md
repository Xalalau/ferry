# Fork main 功能保留

[English](README.md) | 简体中文

Main 保留原 fork 历史 89fb8d528312b63b51e9785cd55291f2385176a3，并合并最终 issue-5 系列 b1e08badcc93076d5c8107b299119b032876c79f；上游基线为 e92ddece369ab871f1de1d08242be8852e18a3c0。本同步独立于 13 个上游功能 PR 及其不可变验证报告。

合并采用经过审查的服务器/Web/原生实现，不把维护者已改名或拆分的旧文件当作重复实现复制回来。两个实际 Android 行为通过当前管线上的独立提交恢复：会话内每文件/组的进度与 Saved/Open 状态，以及具有 loaded/busy/error/retry 和诚实不确定写入处理的链接预览设置。其 Android 验证另行记录；系列的 210 项测试不能证明这些新增 fork 专属修改。

保留发布部署示例、旧功能截图、真实连接器/双浏览器/升级工具和文件限制生成器。生成器检查模式比较数值上限与默认值，接受上游格式；显式写入模式不变。本次同步不重排任何生产 binding。两个未使用的原生服务器图标及 iOS 资源元数据作为历史保存在 source-assets，位于构建目标外。

[保留清单](preservation.json) 列出保留路径、归档资源及被当前实现/测试取代的源专有文件。旧测试部分已重组或合并，保留历史并不等于原样复制每个测试文件。可选真实连接器测试仅保留，未在此执行；只运行了一次性隔离升级检查。

工作流文件与起始 fork main 完全一致；没有修改 Actions 设置或手动触发工作流。仅在 fork 原生验证完成后推送 main。iOS 仍需 Apple/Xcode 构建及运行验证。

## Fork 专属验证

Main 代码快照为 **44e80353bb043bc8c6897302d624cb91f98d1dcb**。Android 树与验证快照 **6c9e22a044f57af4e083609d4fec1ad985e14a9a** 完全一致：**29 套中的 224 项，无失败、错误或跳过**，并生成 debug APK。[精确 Android 记录与日志](android-validation.json)。新增 14 项测试属于 fork 功能保留，不属于 13 个上游 PR。两个提交没有改动 iOS；仍需 Apple/Xcode 构建和运行验证。

[同步验证记录](validation.json) 证明源与系列历史均为祖先，Go/Web/API/iOS 相对最终系列不变，工作流相对源 main 不变。四种当前文件限制 binding 均通过检查。临时漂移检查接受 Go 整数移位及 JS 字面量，拒绝 JS int32 移位和错误上限，不修改生产文件。

PR 系列报告保持不可变：[d225b6b](https://github.com/Xalalau/ferry/blob/d225b6b6310055f57bb2cc0d2f935e026106451e/docs/porting/issue-5-final-13/README.md)。此报告覆盖后续 fork 专属保留。Android 源/移植设备截图及系统投递检查仍待验证，此处未配置设备/模拟器运行时。

独立 Backend 审查通过两个 fork 专属提交，没有阻塞问题。审查覆盖不确定确认、过期会话读取、关闭/重开/锁定/后台切换以及下载操作生命周期；224 项测试之后没有修改代码。
