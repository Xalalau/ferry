# iOS：实现审查与原生验证边界

> [English](README.md) | 简体中文

修订后的 iOS 输入区采用与 Web 和 Android 相同的空间规则：窄布局静止编辑器仅显示 Message，将 Send 的宽度归还输入框，并在编辑或存在待发送附件时恢复 Send。是否能采用宽布局仍由完整控件尺寸决定。同一个 UITextView 和既有原生控件保持不变。

**本次修订没有产生新的 iOS 构建、原生测试运行或截图。** 全部工作在没有 Xcode 的 Linux sandboxd 中完成。源码经过两轮独立静态审查；这些审查不能证明原生焦点、辅助功能、布局或 Liquid Glass 行为。

已准备的覆盖包括 10 项几何测试、2 项使用 UIHostingController 与生产 UITextView 的测试，以及 1 项需明确启用的硬件键盘旅程。后者要求文档中的硬件键盘、Full Keyboard Access 和隔离服务器环境。跳过或未执行的测试均未计为通过。

- [静态审查、准备的精确调用及边界](static-review.zh-Hans.md)
- [七个 iOS 文件的哈希](static-files.json)
- [与功能提交及集成 main 的核对](../integration.json)
- [之前修订的历史 iOS 图集](../../ios/README.zh-Hans.md)

历史模拟器图片仅为其原始源码版本保留，不展示或验证新隐藏 Send 与 Message 占位文字的行为。

[Android 交叉审查](android-cross-review.zh-Hans.md) 记录源码审查时发现的已接受相机结果准备状态缺口。这是当时的观察；当前集成记录和 Android 运行收据记录其解决情况。
