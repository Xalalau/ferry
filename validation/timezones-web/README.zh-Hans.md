# 时间显示的服务器与 Web 验证

> [English](README.md) | 简体中文

本辅助工具位于独立的 `ci/ferry-display-timezones-web` 分支，基于上游 `ce377d0795f7665b83c8f5d5a668a06484d04855`，不属于产品分支。手动启动的 `ci.yml` 单独检出 `Xalalau/ferry` 中指定的完整 40 位提交；实际检出提交不符时验证失败。

任务在 Ubuntu 24.04 上固定使用 Go 1.26.3、Node 24、Playwright 1.65.2 与 Chromium。它执行仓库规则、主题调色板、Web 语法、完整的 `go test -race -count=1 ./...`、`go vet ./...`，并构建 Ferry。随后使用该二进制，以 `--test-concurrency=1` 顺序运行所有 `internal/webui/*test.cjs` 和 `scripts/*.test.cjs`。内部目录采用较宽的匹配规则，以包含已有的 confirmation 与 local-lock 测试。某项检查失败后，其他独立检查继续；浏览器测试必须先成功构建 Ferry。跳过或中断不能算作通过。

产物包含命令日志、机器可读的检查结果、请求与实际源码 SHA、辅助工具与工作流身份、实际工具版本、输入及二进制摘要，以及 SHA-256 校验文件。Actions 日志也保留小型清单与结果副本。此任务不执行原生平台验收、Docker 推送、部署、发布或创建 PR。

通过仓库所有者的包装工具启动，并替换为已确认的完整源码提交：

```sh
/root/novidades.sh raposa workflow run ci.yml --repo Xalalau/ferry --ref ci/ferry-display-timezones-web -f source_sha=FULL_40_CHARACTER_SOURCE_SHA
```

声明验证通过之前，检查运行、最终结果和源码清单。源码 SHA 变化后需重新运行，旧提交的成功结果不能证明后续提交。
