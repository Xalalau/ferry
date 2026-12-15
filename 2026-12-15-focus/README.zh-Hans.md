# 紧凑输入区：移除焦点后回收空间

> [English](README.md) | 简体中文

窄输入区只有在编辑器及操作控件均未获焦，且草稿去除首尾空白及换行后为空时，才收起暂未使用的书写行。非空白草稿失焦后保持展开。空白判断不会修改已保存的文字。

本次修正为 [PR 提交 708a2936](https://github.com/Xalalau/ferry/commit/708a29369074420c6306f2f20499c7be6b70e739)，已集成到 [main cab76663](https://github.com/Xalalau/ferry/commit/cab766637b51f8f609267e81faa8e34fe1cd886d)。main 包含 upstream `bf7fff72874e7aac8078a123231931056b095bbc` 和完整的开放 PR。[源码及祖先关系收据](integration.json)。

## 行为

| 窄布局状态 | 书写行 | Send |
| --- | --- | --- |
| 未获焦、为空或只有空白、无附件 | 收起；占位文字严格为 `Message` | 隐藏，宽度归还编辑器 |
| 获焦，包括空草稿 | 展开 | 可见 |
| 未获焦、有非空白草稿 | 展开，保留草稿及选区 | 可见 |
| 未获焦、空白草稿、有待发送附件 | 可以保持紧凑 | 可见 |
| 宽度足够使用正常同行布局 | 保留原有同行布局 | 照常可见 |

点击背景会真正移除焦点。Android 返回操作及软键盘从可见变为隐藏也会结束编辑。Web 在菜单、对话框或输入法没有占用 Escape 时用该按键结束编辑。原生导航同时结束编辑器和控件焦点。键盘导航及正在进行的 Send 仍可完成。

Android 还需要防止键盘模式下按返回后，系统默认焦点搜索立即重新选择原生编辑器。取消焦点时暂时优先选择已有窗口根视图，然后恢复正常的后代焦点顺序。[原生键盘记录](android/android-composer-empty-keyboard.json) 显示返回后编辑器和控件均未获焦，原生焦点位于窗口根视图，编辑器恢复单行紧凑状态。

## 当前亮色／暗色截图

每组展示同一个修订、同一视口中的两个状态，不把不同文字内容当作版本前后对比。

| 平台／主题 | 空白且未获焦：回收紧凑空间 | 非空白且未获焦：保留完整书写行 |
| --- | --- | --- |
| Web／亮色／390 × 840 | ![空白 Web 亮色输入区收起并回收 Send 宽度](web/composer-light-compact.png) | ![失焦 Web 亮色草稿保持展开](web/composer-light-unfocused-draft.png) |
| Web／暗色／390 × 840 | ![空白 Web 暗色输入区收起并回收 Send 宽度](web/composer-dark-compact.png) | ![失焦 Web 暗色草稿保持展开](web/composer-dark-unfocused-draft.png) |
| Android／亮色／360 dp | ![空白 Android 亮色输入区为紧凑状态](android/android-composer-compact-light.png) | ![失焦 Android 亮色草稿保持展开](android/android-composer-unfocused-draft-light.png) |
| Android／暗色／360 dp | ![空白 Android 暗色输入区为紧凑状态](android/android-composer-compact-dark.png) | ![失焦 Android 暗色草稿保持展开](android/android-composer-unfocused-draft-dark.png) |

当前 Web 测量表明，收起空书写行仍回收 **46 px 纵向空间**；隐藏紧凑状态的 Send 仍回收 **46 px 编辑器横向宽度**。Android 仍回收 **48 dp 横向宽度**。参见 [Web 几何测量](web/composer-space-metrics.json) 和 [Android 测量](android/android-composer-measurements.json)。较早的[配对 upstream 对比](../2026-12-15/README.zh-Hans.md) 保留原始源码归属；其中非空白草稿也收起的旧行为已被本次修正取代。

Web 截图来自 Chromium 158.0.8127.107 中打包后的生产界面，由 Patchright 1.64.3 驱动。Android 截图使用生产 Compose 输入区及真实 EditText，运行于 Robolectric 4.18.1、Android SDK 36 Native Graphics、正常字号及 mdpi。Android 图片为包含既有页脚的组件截图，不是整台设备画面。窄布局附件状态仍可能裁剪提示的可见文字，其实际占位值保持为 `Message`。所有 PNG 均未编辑。[图片哈希和尺寸](images.json)。

## 验证及限制

- **Web：** 重新构建的最终二进制通过 9 个输入区场景，浏览器草稿测试通过 3 项，草稿单元测试通过 10 项，调色板单元测试通过 1 项。亮色／暗色截图场景改为真实背景点击后再次通过。最终日志：[输入区](receipts/web-composer-final.log)、[草稿](receipts/web-drafts-final.log)、[截图](receipts/web-gallery-final.log)。
- **Android PR 源码：** **19 项输入区测试全部通过，0 失败、0 错误、0 跳过**。覆盖空／有消息时间线的背景点击、返回、IME 可见性变化、抽屉返回、空白／非空白草稿和键盘控件导航，并验证真实原生焦点。[XML](receipts/android-feature-tests.xml)、[构建日志](receipts/android-feature-final.log)。
- **集成 main：** **411 项测试通过，0 失败、0 错误、0 跳过**。Release lint、APK 构建及文件验证记录见 [main 收据](main/receipt.json)。
- **iOS：** 已更新实现和原生回归测试，并完成独立静态审查。**Linux 环境未执行 iOS 原生编译、测试或新的模拟器截图。**
- 不声称完成物理设备安装、真实键盘／手势验收或 Safari 验收。PR 和 main 的完整 Android 树不同，因为 main 还包含已接受的时间显示变更；精确版本见集成收据。

保留[首次 Web 执行](receipts/web-first-run.log)作为失败的中间记录。其中 IME 断言使用的二进制早于最终 IME 保护逻辑；最终二进制已重新构建。容量限制测试原先修改了浏览器的隔离执行环境，随后把钩子移到应用执行环境，草稿套件重跑通过。失败记录不计为通过。
