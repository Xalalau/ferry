# Ferry Android Release 审查 APK — 集成候选版本

[English](README.md)

源版本：Xalalau/ferry refs/heads/work/ferry-compact-composer-main-integration，提交 77297c6aa00098bdc8c61e886aa0b5b128406790。
构建或签名前，集成分支的检出版本已与此精确固定提交核对一致。这不代表已验证或推进 fork 的 main。
构建变体：release。可调试：否。最低 Android API：26（Android 8.0）。
最终 main 验证：待完成。只有单独的 final-main-verification.json 收据确认远端 Xalalau/ferry refs/heads/main 与上述源提交完全一致后，才可将此 APK 作为最终 main 的 APK 交付。仅 Android 树一致并不充分。如果最终源提交发生变化，此制品即被取代，必须从该提交重新构建。
此制品仅包含 APK 和公开构建证据。
APK 使用专用且持久的审查测试 Release 签名身份，不是生产密钥。其公开签名证书与此前 de76d32 Release APK 相同，不能直接覆盖此前的 Debug APK。
本次运行已验证候选检出提交、Debug 单元测试、Release lint/构建、APK 签名及证书、不可调试标志、对齐和摘要。
