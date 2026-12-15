# PR 110 — Web 实现与验证记录

[English](web-review.md) | 简体中文

## 范围与结果

窄布局中静止的输入栏只在没有排队附件时隐藏 Send。隐藏的按钮退出正常布局流、命中测试、Tab 顺序和辅助功能树，因此它的宽度及相邻间距都可供 Message 输入框使用。现有的完整控件宽度预算仍可测量该按钮；隐藏按钮不会让这套预算将该行判定为宽布局，进而反复切换。

紧凑模式使用字面占位文字 `Message`，带有附件的紧凑模式也一样。展开模式和正常宽布局保留普通消息、回复、Agent 和可选说明的提示。同一个 textarea 始终保持挂载。编辑路径包括 textarea、Voice 和 Send；使用 Tab 在这些控件间移动，或按住 Send 时，展开的输入行会保持可用。离开这条路径后才允许收起。正常宽布局保留 Send。

生产代码修改仅限于 `internal/webui/assets/app.css`、`composer-layout.js` 和 `timeline-interactions.js`。回归覆盖位于 `scripts/web-composer-layout.test.cjs`。新增的 `scripts/capture-composer-before.cjs` 用于捕获真实的上游证据。本代理没有暂存、提交或推送任何内容。Android、iOS、仓库文档和集成由上级代理负责。

## 统一的附件状态与即时焦点

没有引入另一套附件状态。现有 `app.js` 函数 `stageAttachments`（第 735 行）将文件选择器、照片选择器、拖放、图片粘贴、长文本文件和录音的结果放入现有队列，然后调用 `updateComposer`。后者读取 `attachmentQueue.childElementCount`，在第 1187 行设置 `has-attachment`，之后才禁用文本框，并在第 1193 行将焦点交给 Send。Agent 交互已经使用 `changed: updateComposer`（第 470 行）。语音入队也使用同一个函数（第 376 行）。现有路径处理添加、移除和 Agent 媒体完成；无需修改 `app.js`。

新的可见性规则暴露了减少动态效果设置下的真实焦点竞态：全局 `.01ms` 过渡时长与 CSS 默认的 `transition-property: all` 结合，使 `has-attachment` 已变化的同一个任务内，计算样式短暂保留 `visibility: hidden`。已启用的 Send 在仍然隐藏时接收到 `focus()`，因此焦点没有转移。修复为 Send 设置 `transition-property: none`；此前没有需要保留的 Send 过渡效果。图片粘贴测试保留了同步断言，确认焦点从编辑器移到 Send。没有增加超时、强制点击或延迟聚焦的变通处理。

## 来源

Before 使用 `/root/ferry-before` 中未经修改的上游 `ce377d0795f7665b83c8f5d5a668a06484d04855`，由 `ferry-before` 提供服务。截图脚本将实际提供的三个输入栏资源与该检出版本核对，并在 `web-before/manifest.json` 中记录全部资源哈希和二进制哈希。最终来源检查还要求整个资源树的摘要等于已知的 ce377 摘要，才可标记证据；已捕获清单与该精确值一致，因此无需再次运行浏览器截图。

After 使用基于父提交 `d492c6523ee2e99b7775d55b2ed1b7b2cce789a4` 准备的最终生产资源树。构建和测试时这些修改尚未提交（`vcs.modified=true`）；源码通过每个文件的精确哈希标识，不会错误地归属于父提交。`web-after-source.json` 记录源码和二进制信息。最终生产文件已经冻结，并在全部测试和截图后核验了完整资源树哈希保持不变。上级代理可将这些哈希与其提交核对。

- 最终资源树 SHA-256：`810afb43724cf53776a87c9faa1209e904fdb429118a4250e8ad9f6ffd3fc71f`
- 最终候选二进制 SHA-256：`9916bfd15a0fc46916925fd389a38842da3050e80741b16290e8b2a87328f0af`
- Before 二进制 SHA-256：`dfb68db78f3cc9597cc5cae5852a5f5d2a39524368919150e5cc964f17f483b5`
- Before 资源树 SHA-256：`a53dc19539364146dc82179e8c85eb8dc7282e73b2a1a6eed548f6473fa093a0`
- 渲染器：Alpine Linux 上的 Chromium 158.0.8127.107；驱动：Playwright 1.65.2。

资源树哈希是对按相对路径排序的记录计算 SHA-256；每条记录为 `path + NUL + sha256 + newline`。`web-checksum-manifest.json` 记录本代理负责的最终文件、截图和日志的哈希。

## 布局测量与视觉证据

Before 和 After 使用相同的合成对端消息正文、视口、浅色／深色选择、区域设置、减少动态效果设置，以及空白静止编辑器。两者的消息时间戳来自各自的一次性测试数据运行（Before 约为 10:57 AM，After 约为 10:55 AM）；这里不声称整张图片逐像素一致。Before 是上游 ce377，不是较早的 PR 实现。

| 状态 | 视口 | 输入栏高度 | 输入框可用宽度 | Send |
|---|---|---:|---:|---|
| Before：窄布局静止状态 | 390 × 840 | 106 px | 269 px | 可见 |
| After：紧凑静止状态 | 390 × 840 | 60 px | 131 px | 隐藏 |
| After：展开状态 | 390 × 840 | 106 px | 269 px | 可见 |
| After：带附件的紧凑状态 | 390 × 840 | 117 px，包含附件队列 | 85 px | 可见 |
| Before 与 After：宽布局 | 1280 × 840 | 60 px | 509 px | 可见 |

浅色与深色的测量值相同。静止的紧凑模式为对话归还 46 个垂直像素。比较没有附件的紧凑行与相同宽度、Send 可见的紧凑行，隐藏 Send 还释放了 46 个水平像素（42 像素按钮加 4 像素间距）。紧凑输入框并不比展开后的完整输入行更宽；展开操作会有意恢复后者 269 像素的可用宽度。这些数值描述的是本次测量的 390 像素视口，不代表所有屏幕尺寸。

主要 After 序列包含八张 PNG：两种主题下的紧凑、展开、附件和宽布局状态。原测试套件还生成了三张辅助截图（行内、手机和大字体）。Before 包含四张 PNG：两种主题下的窄布局静止状态与宽布局。原始测量位于 `web-after/composer-space-metrics.json` 和 `web-before/manifest.json`。

视觉检查涵盖浅色／深色的紧凑与展开状态、附件展示和宽布局行。隐藏的 Send 没有留下占位空洞，字面提示 Message 清晰可读，焦点样式沿用现有设计，文件标签不与控件重叠，宽布局输入栏保持视觉一致。上级代理还检查了 Before 浅色窄布局，以及 After 浅色紧凑／深色展开／深色附件状态。浏览器证据来自 Chromium 自动化，不声称完成了真机或 Safari 验证。

## 验证结果与准确的运行记录

最终生产资源树上的八个不同输入栏流程均已获得验证。完整套件先记录七个通过、一个失败；修正仅涉及测试的同步后，受影响的测试单独运行通过。完整运行中的失败是在 `focus()` 后立即检查可见性，而布局更新通过 requestAnimationFrame 调度；修正后在断言前使用现有的布局等待。这与减少动态效果下的真实产品竞态是两个问题，后者已在最终构建前修复。完整运行之后，生产资源和截图流程均未改变。

| 检查项 | 实际结果 | 日志 |
|---|---|---|
| 完整输入栏运行 | 测试同步修正前，7 个通过、1 个失败 | `web-composer-final.log` |
| 修正后的指针／键盘／发送失败流程 | 1 个通过、0 个失败 | `web-composer-send-final.log` |
| 命令层与输入栏草稿 | 5 个通过 | `web-draft-command.log` |
| 文件拖放、选择／拖放入队和长文本粘贴 | 3 个通过 | `web-queue.log` |
| 自己发送消息后的阅读位置：桌面与窄屏触控 | 2 个通过 | `web-reading-position.log` |
| 共享主题调色板测试 | 1 个通过 | `web-palette-test.log` |
| 调色板检查器 | 通过：16 个通用、12 个 Web 扩展和 48 个 Material 角色；2 种语言 | `web-palette-check.log` |
| 真实上游截图 | 4 张 PNG，退出码 0 | `web-before-capture.log` |
| 最终源码构建 | 退出码 0 | `web-build-final.log` |
| 本代理负责文件的空白检查 | 退出码 0 | 包装器 `diff --check` |

八个输入栏流程覆盖现有编辑器实例／草稿／选区／IME、布局对控件／侧栏／字体的响应、正常宽布局行为、连续 24 帧的完整宽度预算稳定性、指针按住与键盘发送、全部附件入口（包括使用 Chromium 模拟麦克风的 MediaRecorder）、回复／Agent／可选说明提示，以及两种视觉主题。没有把失败用例计作通过的执行，也没有声称一次完整运行取得了全部通过的 8/8。八个不同用例都在最终生产资源上取得了通过结果；另外十一个测试用例分别通过。

## 复现命令

所有命令均在 `/root/ferry-pr110` 中串行运行，设置了 `ulimit -c 0`，After 使用以下环境：

```sh
export FERRY_BIN=/tmp/ferry-pr110-validation/ferry-after
export FERRY_BROWSER_DRIVER=/tmp/ferry-compact-driver/node_modules/playwright
export FERRY_CHROMIUM=/usr/bin/chromium
```

```sh
FERRY_SCREENSHOTS=/tmp/ferry-pr110-validation/web-after node --test --test-concurrency=1 scripts/web-composer-layout.test.cjs
node --test --test-concurrency=1 --test-name-pattern='compact text sending' scripts/web-composer-layout.test.cjs
node --test --test-concurrency=1 internal/webui/chat-commands.test.cjs scripts/web-composer-drafts.test.cjs
node --test --test-concurrency=1 --test-name-pattern='a dropped file|picks and drops|long Paste' scripts/web-drop-queue.test.cjs
node --test --test-concurrency=1 --test-name-pattern='Own send follows' scripts/web-jump-to-bottom.test.cjs
node scripts/check-theme-palette.cjs
node --test scripts/theme-palette.test.cjs
FERRY_BIN=/tmp/ferry-pr110-validation/ferry-before FERRY_CAPTURE_SOURCE=/root/ferry-before FERRY_SCREENSHOTS=/tmp/ferry-pr110-validation/web-before node scripts/capture-composer-before.cjs
```

最终源文件 SHA-256：

- `internal/webui/assets/app.css`：`2984b69f645710868946360e0ba978ad74cedc41e4f0056aca34da9fb0b14a0d`
- `internal/webui/assets/composer-layout.js`：`7b88f94c1903b45db02ff0b2b0c9264289a0cd67c7c1b50a948e2c8dafe43cda`
- `internal/webui/assets/timeline-interactions.js`：`cb6ce192d70f62af3b85a6f17e56936dce9b83368c6ebdb9813aaeaa5d87d4c7`
- `scripts/web-composer-layout.test.cjs`：`9ace0ea16bde47004810060af3259bf2ae6ceddf81084faea7f027753e35bc6a`
- `scripts/capture-composer-before.cjs`：`5f7d7e904c379c6abe3ff6adfe98c776a0b4b507d5e59403beed4b9f3acdc190`

串行检查完成、UI／构建执行名额交还上级代理后，没有再启动浏览器或构建工作。
