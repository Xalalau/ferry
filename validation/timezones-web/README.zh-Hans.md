# 时间显示的服务器与 Web 验证

> [English](README.md) | 简体中文

本辅助工具位于独立的 `ci/ferry-display-timezones-web` 分支，基于上游 `ce377d0795f7665b83c8f5d5a668a06484d04855`，不属于产品分支。手动启动的 `ci.yml` 单独检出 `Xalalau/ferry` 中指定的完整 40 位提交；实际检出提交不符时验证失败。

## 检查与证据

两种模式都在 Ubuntu 24.04 上固定使用 Go 1.26.3、Node 24、Playwright 1.65.2 与 Chromium。它们执行仓库规则、主题调色板、Web 语法，并重新构建 Ferry。随后使用该二进制，以 `--test-concurrency=1` 顺序运行所有 `internal/webui/*test.cjs` 和 `scripts/*.test.cjs`。内部目录采用较宽的匹配规则，以包含已有的 confirmation 与 local-lock 测试。某项检查失败后，其他独立检查继续；浏览器测试必须先成功构建 Ferry。跳过或中断不能算作通过。

显式安装 FFmpeg，并在工具链检查中要求 AAC、MP3、FLAC 和 Opus 编码器可用。完整 Web 测试必须完成六种压缩音频格式（m4a、mp3、flac、ogg、weba、aac）已有的播放、暂停、跳转和原始文件下载断言。辅助工具将对应诊断与 Node 汇总写入 `media-coverage.json`；缺失任何格式或存在跳过项都会使该检查失败。生成音频样例后，六个此前跳过的嵌套测试不再创建，因此总测试数可能减少，但实际媒体覆盖增加。

**Full 模式**还执行 `go test -race -count=1 ./...` 和 `go vet ./...`。

**Web 模式**要求明确指定已审查的完整检查辅助工具 `5bc4ff2575877cd61c125c99de242c849817fd42` 所产生的旧回执。它通过官方 action 下载所选产物，摘要不符即失败，并检查内部校验和、运行编号及次数、精确源码、Go 版本、命令，以及 Go race/vet 成功退出码。旧运行可以在 Web 阶段失败或中断；只复用其中已完成的 Go 检查。

Web 模式检出两个精确源码提交，计算所有已跟踪文件的摘要，包括可执行标志与符号链接目标，仅允许 `internal/webui/*test.cjs` 或 `scripts/*.test.cjs` 出现差异。其他文件，包括 Go 源码、Go 测试、依赖和嵌入的 Web 资源，必须完全一致。它记录逐文件指纹、明确差异以及相等的产品/Go 树摘要，并在新测试完成后再次确认产品摘要。更广泛的更改必须使用 Full 模式。

产物包含命令日志、机器可读的检查结果、请求与实际源码 SHA、辅助工具与工作流身份、实际工具版本、输入及二进制摘要，以及递归 SHA-256 校验文件。Web 模式还保留原始 Go 回执及源码一致性证据。其 race/vet 状态为 **reused**，并注明 `executed_in_this_run: false`，不能当作本次执行通过。`validation_complete` 描述所选模式；Web 模式下 `all_required_checks_passed` 保持 false，因为完整检查集未在本次执行。任务摘要明确说明这种区别。

Actions 日志也保留小型清单与结果副本。此任务不执行原生平台验收、Docker 推送、部署、发布或创建 PR。

## 启动

通过仓库所有者的包装工具启动，并使用已确认的完整提交：

```sh
/root/novidades.sh raposa workflow run ci.yml --repo Xalalau/ferry --ref ci/ferry-display-timezones-web -f source_sha=FULL_40_CHARACTER_SOURCE_SHA -f mode=full
```

完成 Go 验证后仅修改 Web 测试时：

```sh
/root/novidades.sh raposa workflow run ci.yml --repo Xalalau/ferry --ref ci/ferry-display-timezones-web -f source_sha=FINAL_40_CHARACTER_SOURCE_SHA -f mode=web -f go_receipt_run=GO_VALIDATION_RUN_ID -f go_source_sha=GO_VALIDATED_40_CHARACTER_SOURCE_SHA -f go_receipt_attempt=1
```

声明验证通过之前，检查运行、最终结果、精确源码清单和复用证据。其他提交的成功结果不能自动证明后续更改。
