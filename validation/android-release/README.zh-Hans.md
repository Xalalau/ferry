# Android Release APK — 已验证的最终 fork main

[English](README.md) | 简体中文

最终远端 `Xalalau/ferry:main` 为 **`de76d32af5e707daa8d3dc535145874fa39276d1`**，与此签名 APK 的构建源提交完全一致。[最终 main 验证](final-main-verification.json) 关联完整提交、已通过验收的平台 CI、未改动的 fork 专属 Compose 文件、APK 摘要和原始构建回执。

构建从固定的集成候选提交启动，与 iOS 验证并行。产品验收通过后才推进 main。原始构建来源记录仍保留构建时的候选分支及待交付状态，没有被改写为 main 检出。单独的最终验证回执完成该交付条件。

## APK 与验证

- 文件：**`ferry-release-de76d32af5e7.apk`**；10,511,995 字节。
- SHA-256：`70d43fa8095db7842f595a8d5b8c6312efbabdccfe11faa2bf1f9be4509e1d68`。
- Release 1.0.3（版本代码 5），包名 `com.max1874.ferry`；不可调试。
- 最低 Android API 26；target 35；compile 37。
- [Release CI](https://github.com/Xalalau/ferry/actions/runs/48942418902)：52 个套件中的 376 项测试通过，无失败、错误或跳过。Release lint 为 40 项 Warning、2 项 Hint，没有 Error/Fatal。
- APK v2 签名与 ZIP 对齐验证通过。审查证书 SHA-256：`49f3eb62920f72a4cedab43d355baf21f26abb1bc733cb13073c83c58186d6d7`。
- 188 个 Android 构建输入的哈希与该精确源提交的 Git archive 完全一致。

APK 使用与此前 Release 审查构建相同的专用测试证书，并非生产签名密钥。公开回执不包含私密签名材料。

## 公开证据

[候选验收](candidate-acceptance.json) 记录原始 artifact ZIP 摘要、文件允许列表、Git archive 对照及签名检查。[构建来源](build/provenance.json) 记录实际 workflow 和检出版本。[原始 artifact 校验和](build/original-artifact-SHA256SUMS) 对应完整 CI artifact，包括 APK。APK 二进制由所链接的 CI artifact 和本次任务交付提供，不放入此证据分支。

[iOS After 验收](ios-after-acceptance.json) 及其[冻结的集成证明](integration-source-proof-at-ios-acceptance.json) 保留 main 推进前的验收状态；[交付时证明](integration-source-proof-at-delivery.json) 记录最终 main。各回执中的 SHA-256 字段关联这些文件的原始字节。

[SHA256SUMS](SHA256SUMS) 覆盖本目录内全部公开文件，与原始完整 artifact 的校验清单分别记录。
