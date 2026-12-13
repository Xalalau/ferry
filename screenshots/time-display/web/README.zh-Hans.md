# Web 时间显示

[English](README.md) | 简体中文

**历史 / 已被取代。** 本图库及验证记录描述此前的服务器默认时区方案，不能验证当前仅本机源码。下方待完成或重跑备注均属历史。请查看 [2026-12-13 当前评审](../review-2026-12-13/README.zh-Hans.md)。

这些是独立构建的 Ferry 服务器在 Chromium 中的直接截图。桌面与移动视口属于 Web 证据，不是原生应用截图。没有替换页面、样式或像素。

Before 是上游固定提交，使用操作系统时区 America/Sao_Paulo。After 默认遵循服务器 UTC；New York 示例明确启用本地覆盖。同一组合使用相同 UTC 数据、主题和视口。

- Before: `ce377d0795f7665b83c8f5d5a668a06484d04855`
- After: `13568ed44ba4e9b229fbd9ad5fda0215a99041b6`
- [完整清单、哈希和运行信息](manifest.json)

## 上游与实现的对比

<details>
<summary>settings</summary>

| 视口 / 主题 | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light settings](before/desktop-light-settings-comparison.png) | ![After desktop light settings](after/desktop-light-settings-comparison.png) |
| desktop · dark | ![Before desktop dark settings](before/desktop-dark-settings-comparison.png) | ![After desktop dark settings](after/desktop-dark-settings-comparison.png) |
| mobile · light | ![Before mobile light settings](before/mobile-light-settings-comparison.png) | ![After mobile light settings](after/mobile-light-settings-comparison.png) |
| mobile · dark | ![Before mobile dark settings](before/mobile-dark-settings-comparison.png) | ![After mobile dark settings](after/mobile-dark-settings-comparison.png) |

</details>

<details>
<summary>timeline</summary>

| 视口 / 主题 | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light timeline](before/desktop-light-timeline-comparison.png) | ![After desktop light timeline](after/desktop-light-timeline-comparison.png) |
| desktop · dark | ![Before desktop dark timeline](before/desktop-dark-timeline-comparison.png) | ![After desktop dark timeline](after/desktop-dark-timeline-comparison.png) |
| mobile · light | ![Before mobile light timeline](before/mobile-light-timeline-comparison.png) | ![After mobile light timeline](after/mobile-light-timeline-comparison.png) |
| mobile · dark | ![Before mobile dark timeline](before/mobile-dark-timeline-comparison.png) | ![After mobile dark timeline](after/mobile-dark-timeline-comparison.png) |

</details>

<details>
<summary>favorites</summary>

| 视口 / 主题 | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light favorites](before/desktop-light-favorites-comparison.png) | ![After desktop light favorites](after/desktop-light-favorites-comparison.png) |
| desktop · dark | ![Before desktop dark favorites](before/desktop-dark-favorites-comparison.png) | ![After desktop dark favorites](after/desktop-dark-favorites-comparison.png) |
| mobile · light | ![Before mobile light favorites](before/mobile-light-favorites-comparison.png) | ![After mobile light favorites](after/mobile-light-favorites-comparison.png) |
| mobile · dark | ![Before mobile dark favorites](before/mobile-dark-favorites-comparison.png) | ![After mobile dark favorites](after/mobile-dark-favorites-comparison.png) |

</details>

<details>
<summary>search</summary>

| 视口 / 主题 | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light search](before/desktop-light-search-comparison.png) | ![After desktop light search](after/desktop-light-search-comparison.png) |
| desktop · dark | ![Before desktop dark search](before/desktop-dark-search-comparison.png) | ![After desktop dark search](after/desktop-dark-search-comparison.png) |
| mobile · light | ![Before mobile light search](before/mobile-light-search-comparison.png) | ![After mobile light search](after/mobile-light-search-comparison.png) |
| mobile · dark | ![Before mobile dark search](before/mobile-dark-search-comparison.png) | ![After mobile dark search](after/mobile-dark-search-comparison.png) |

</details>

<details>
<summary>tags</summary>

| 视口 / 主题 | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light tags](before/desktop-light-tags-comparison.png) | ![After desktop light tags](after/desktop-light-tags-comparison.png) |
| desktop · dark | ![Before desktop dark tags](before/desktop-dark-tags-comparison.png) | ![After desktop dark tags](after/desktop-dark-tags-comparison.png) |
| mobile · light | ![Before mobile light tags](before/mobile-light-tags-comparison.png) | ![After mobile light tags](after/mobile-light-tags-comparison.png) |
| mobile · dark | ![Before mobile dark tags](before/mobile-dark-tags-comparison.png) | ![After mobile dark tags](after/mobile-dark-tags-comparison.png) |

</details>

<details>
<summary>types</summary>

| 视口 / 主题 | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light types](before/desktop-light-types-comparison.png) | ![After desktop light types](after/desktop-light-types-comparison.png) |
| desktop · dark | ![Before desktop dark types](before/desktop-dark-types-comparison.png) | ![After desktop dark types](after/desktop-dark-types-comparison.png) |
| mobile · light | ![Before mobile light types](before/mobile-light-types-comparison.png) | ![After mobile light types](after/mobile-light-types-comparison.png) |
| mobile · dark | ![Before mobile dark types](before/mobile-dark-types-comparison.png) | ![After mobile dark types](after/mobile-dark-types-comparison.png) |

</details>

## 仅 After：新设置与时区转换

以下不是 Before 对比。相同 UTC 时间显示为纽约的前一天和夏令时跃变时间。

<details>
<summary>desktop</summary>

### light · settings · server-default

![server-default light](after/desktop-light-settings-server-default.png)

### light · settings · device-override

![device-override light](after/desktop-light-settings-device-override.png)

### light · timeline · new-york-midnight-dst

![new-york-midnight-dst light](after/desktop-light-timeline-new-york-midnight-dst.png)

### dark · settings · server-default

![server-default dark](after/desktop-dark-settings-server-default.png)

### dark · settings · device-override

![device-override dark](after/desktop-dark-settings-device-override.png)

### dark · timeline · new-york-midnight-dst

![new-york-midnight-dst dark](after/desktop-dark-timeline-new-york-midnight-dst.png)

</details>

<details>
<summary>mobile</summary>

### light · settings · server-default

![server-default light](after/mobile-light-settings-server-default.png)

### light · settings · device-override

![device-override light](after/mobile-light-settings-device-override.png)

### light · timeline · new-york-midnight-dst

![new-york-midnight-dst light](after/mobile-light-timeline-new-york-midnight-dst.png)

### dark · settings · server-default

![server-default dark](after/mobile-dark-settings-server-default.png)

### dark · settings · device-override

![device-override dark](after/mobile-dark-settings-device-override.png)

### dark · timeline · new-york-midnight-dst

![new-york-midnight-dst dark](after/mobile-dark-timeline-new-york-midnight-dst.png)

</details>

<details>
<summary>small</summary>

### light · settings · device-override

![device-override light](after/small-light-settings-device-override.png)

### dark · settings · device-override

![device-override dark](after/small-dark-settings-device-override.png)

</details>

