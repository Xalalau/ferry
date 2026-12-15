# PR 110 iOS 静态审查

[English](static-review.md) | 简体中文

状态：已在 sandboxd 中完成源码审查。没有执行 iOS 构建、原生单元／UI 测试或模拟器运行，也没有生成 iOS 截图。Linux sandbox 没有 Xcode 或 Swift 编译器。本记录不属于原生运行时证据。

源码基准：d492c6523ee2e99b7775d55b2ed1b7b2cce789a4，分支 feat/compact-composer。随附的 static-files.json 记录了 root 集成之前七个修改／新增 iOS 文件的哈希。

## 已审查的设计

- AdaptiveComposer 保留一个 ComposerLayout 和一个原生 MessageInput/UITextView。布局有四个固定子项：前置控件、编辑器、麦克风、Send。生产代码中唯一直接调用 ComposerLayout 的位置包含全部四个子项；集成测试使用同一个 AdaptiveComposer。
- 窄／宽布局的判定包括测量得到的 Send 宽度和正常间距。紧凑布局将这部分空间交给编辑器；移除 Send 不会改变判定边界并导致宽／窄布局反复切换。
- 同一个可观察的布局尺寸状态负责紧凑占位文字、原生单行文字遮罩、Send 绘制／交互／辅助功能和放置。紧凑占位文字严格为 Message。展开与宽布局保留现有的上下文提示。
- 隐藏的 Send 保留自然尺寸测量，但不占据布局槽位。它透明、禁用、不参与命中测试，并对辅助功能隐藏。初始尺寸未知时保持展开，直到取得控件测量值。
- 麦克风和 Send 共享尾部 FocusState，因此 UITextView 结束编辑后，原生键盘导航经过麦克风时仍保持编辑行展开。原生文本绑定、选区和输入法组合文本的更新逻辑没有变化。
- 附件可见性依据 model.files、model.preparingFiles、model.agent.media、camera.phase == .preparing 和 voice.phase == .finishing。现有重试项保留在 files 中。仅出现权限提示或正在录制，不算已有附件。

## 已准备的测试（未执行）

ComposerLayoutTests 有 10 个测试，覆盖回收宽度、完整控件判定边界保持不变、附件／移除行为，以及极窄布局回退。

AdaptiveComposerTests 增加 2 个真实 UIHostingController/UITextView 测试环境。它们检查实际编辑器实例、选区、输入法组合文本、宽度变化、显式紧凑遮罩、Send 的启用环境、移除附件和上下文提示。每个测试环境在清理时恢复原来的主窗口并结束编辑；不更改全局偏好设置。

ComposerUITests 增加 1 个原生键盘流程，使用真实 Tab 事件从编辑器经过麦克风到达 Send，再用 Space 激活。它检查收起状态下 Send 不出现在辅助功能中，并确认激活后发出草稿。该测试需要显式启用，因为它要求隔离的 iOS 26+ 模拟器、硬件键盘、Full Keyboard Access，以及现有真实服务端测试环境。除非 FERRY_UI_COMPOSER_KEYBOARD 构建设置为 1，否则在启动应用前跳过。测试会恢复设备方向。

标准 .github/workflows/ci.yml 的 iOS 作业在 macos-26 上选择 Xcode 26.6，使用 iPhone 17 Pro 模拟器，且仅运行 FerryTests。仓库没有提交测试计划或共享 xcscheme。此改动不修改 CI，也不要求标准单元测试作业配置键盘设置。

已准备的命令仅适用于 macOS：

```sh
xcodebuild test \
  -project ios/Ferry/Ferry.xcodeproj \
  -scheme Ferry \
  -derivedDataPath /tmp/ferry-pr110-ios.noindex \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=latest' \
  -only-testing:FerryUITests/ComposerUITests \
  FERRY_UI_COMPOSER_KEYBOARD=1 \
  FERRY_UI_SERVER='<isolated fixture URL>' \
  FERRY_UI_PASSWORD='<fixture password>'
```

必须事先启用模拟器硬件键盘和 Full Keyboard Access。此处没有执行该命令。

## 静态检查与限制

- 检查了生产源码和两个新增测试文件中的 Swift 类型／隔离、视图实例、测量反馈、统一附件状态、焦点和清理。源码审查未发现明确的编译／类型隔离问题；编译仍未验证。
- 修改后的 UI 测试属性列表可由 Python plistlib 解析为 XML/plist。修改／新增的 iOS 文件都有末尾换行，且没有行尾空白。包装器 diff --check 没有报告问题。
- Apple 公开的 XCUIAutomation DocC 元数据声明了两个 typeKey 重载和 hasFocus 对 iOS 的支持，并标注其随 Xcode 16.3 引入；本地所有 iOS target 的部署目标均为 26.0，CI 选择 Xcode 26.6。这核对的是文档中的可用性，不是编译或焦点行为。
- 原生 SwiftUI 焦点顺序、真实 Full Keyboard Access 行为、辅助功能输出、Liquid Glass 外观和模拟器布局仍待原生执行。没有把之前 PR 的测试结果或截图复用为本次修改的证据。

通过 sandboxd 读取的 API 元数据：

- https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuielement/typekey(_:modifierflags:)-6gaoi.json
- https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuielement/typekey(_:modifierflags:)-9ubn.json
- https://developer.apple.com/tutorials/data/documentation/xcuiautomation/xcuielementattributes/hasfocus.json
