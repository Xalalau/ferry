# PR 110 Android 交叉审查（只读）

[English](android-cross-review.md) | 简体中文

iOS 审查者没有修改 Android 源码，也没有执行 Android 测试或构建。运行时验证由 Android 负责人／root 的构建记录提供。

## 源码观察

- AdaptiveComposerLayout 每次布局都测量相同的四个子项。即使 Send 没有被放置，窄／宽布局判定也包含它；紧凑布局将这部分精确宽度归还给真实 EditText。
- Send 不参与放置，而不是透明地绘制在回收的输入空间上。已准备的测试检查 layoutInfo.isPlaced 和编辑器的实际宽度。Android 负责人另行检查了 Compose 1.12.1 源码，确认未放置节点会被排除在辅助功能和焦点导航之外。
- FerryApp Composer 在原生编辑器、前置控件组、Camera/Voice 组或 Send 持有焦点时，以及 Send 被按住时，保持展开。已准备的测试使用真实 Tab 导航经过 Camera、Voice 和 Send，并通过触摸按下／取消／抬起覆盖失焦后激活动作仍可完成的情况。
- MessageInput 保留一个原生 EditText 和现有的草稿／选区／IME 更新规则。仅紧凑模式使用的 Message 提示和单行预览有明确状态；展开／宽布局保留上下文提示。
- Files、Photos、粘贴和拖放的准备过程使用同一个 preparingFile 状态和就绪队列。重试项保留在 files 中。Agent 媒体也已纳入。
- finishVoice 同步完成、追加 files，然后清理 voice；不存在可单独观察的异步结束阶段。

## 已发送给 Android 负责人和 root 的发现

FerryViewModel.cameraResult 接受成功结果后，分离相机输出、将私有 camera 设为 null，并在 withContext(ioDispatcher) 中启动 snapshot。在此期间 cameraTicket 仍有值，而 files、preparingFile 和 agent.media 都为空。因此，已收起且未聚焦的输入栏会在已接受的相机输出准备期间隐藏 Send，与待准备附件的约定及 iOS 对 camera.phase == .preparing 的对应处理不一致。

把所有 cameraTicket 都计入还会包含外部相机正在拍摄的状态，而那是另一个状态。范围明确的修正方式，是提供一个表示已接受相机输出正在准备的统一状态信号。现有 finishCameraIfReady 和 discardCamera 转换应清理该信号。截至本记录形成时，此发现仍待负责人解决；这并不是声称某个已执行测试失败。
