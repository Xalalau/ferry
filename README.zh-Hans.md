# 筛选结果消息操作：评审证据

[English](README.md) | 简体中文

此分支保存结果视图操作 PR 的真实界面截图及公开验证回执。**Before 为上游 `max1874/ferry@b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`**，已在开始工作及发布 PR 前核对上游 main。Before 不是 fork 或视觉改造的较早版本。

## 已提供的图库

| 客户端 | Before | After | 方式 | 图库 |
| --- | ---: | ---: | --- | --- |
| Web | 16 | 64 | 独立打包 Ferry 服务器及 Chromium；桌面与 320 px 移动视口 | [English](web/README.md) · [简体中文](web/README.zh-Hans.md) |
| Android | 16 | 32 | 生产 FerryApp/Compose，Robolectric Native Graphics | [English](android/README.md) · [简体中文](android/README.zh-Hans.md) |

这 **128 张 PNG** 覆盖浅色和深色主题下的收藏、搜索、标签及消息类型筛选。可直接比较的浏览或菜单状态成对展示；上游没有对应状态的新选择界面标为 After-only。iOS 模拟器验证及上游对照仍在执行，确认后的截图会加入此分支。

## 验证

- [Web 与服务器 CI](https://github.com/Xalalau/ferry/actions/runs/48929463074)：306 项 Web 测试通过，无失败或跳过；仓库规则、Go race 测试及 vet 通过。
- [Android CI](https://github.com/Xalalau/ferry/actions/runs/48933518601)：376 项单元/UI 测试通过，无失败、错误或跳过；Debug 构建及 lint 通过，没有 Error/Fatal。回执记录 40 项 Warning 及 2 项 Hint。
- [Web/服务器验证摘要](validation/web-server/summary.json) 保留源码与 workflow 身份及证据哈希。
- [集成源码对照](validation/integration-source-equivalence.json) 记录各平台的确切源码树及未改动的 fork 专属 Compose 文件。源码一致性与尚待完成的验证结果分别记录。

原生组件渲染及移动浏览器视口不代表物理设备或跨设备局域网验收。各图库清单注明实际截图提交；后续合并仅在相关生产树或资源哈希相同时复用截图。
