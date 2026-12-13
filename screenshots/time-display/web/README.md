# Web time display

English | [简体中文](README.zh-Hans.md)

**Historical / superseded.** This gallery and its validation receipts describe the earlier server-default proposal. They do not validate the current local-only source. Any pending/rerun notes below are historical. See the [current 2026-12-13 review](../review-2026-12-13/README.md).

Direct Chromium captures of independently built Ferry servers. Desktop and mobile viewports are Web evidence, not native application captures. No page markup, styles or pixels are replaced.

Before is the pinned upstream using the OS timezone America/Sao_Paulo. After follows the server default UTC; New York examples explicitly enable the local override. Matching pairs use the same UTC data, theme and viewport.

- Before: `ce377d0795f7665b83c8f5d5a668a06484d04855`
- After: `13568ed44ba4e9b229fbd9ad5fda0215a99041b6`
- [Complete manifest, hashes and run metadata](manifest.json)

## Upstream versus implementation

<details>
<summary>settings</summary>

| Viewport / theme | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light settings](before/desktop-light-settings-comparison.png) | ![After desktop light settings](after/desktop-light-settings-comparison.png) |
| desktop · dark | ![Before desktop dark settings](before/desktop-dark-settings-comparison.png) | ![After desktop dark settings](after/desktop-dark-settings-comparison.png) |
| mobile · light | ![Before mobile light settings](before/mobile-light-settings-comparison.png) | ![After mobile light settings](after/mobile-light-settings-comparison.png) |
| mobile · dark | ![Before mobile dark settings](before/mobile-dark-settings-comparison.png) | ![After mobile dark settings](after/mobile-dark-settings-comparison.png) |

</details>

<details>
<summary>timeline</summary>

| Viewport / theme | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light timeline](before/desktop-light-timeline-comparison.png) | ![After desktop light timeline](after/desktop-light-timeline-comparison.png) |
| desktop · dark | ![Before desktop dark timeline](before/desktop-dark-timeline-comparison.png) | ![After desktop dark timeline](after/desktop-dark-timeline-comparison.png) |
| mobile · light | ![Before mobile light timeline](before/mobile-light-timeline-comparison.png) | ![After mobile light timeline](after/mobile-light-timeline-comparison.png) |
| mobile · dark | ![Before mobile dark timeline](before/mobile-dark-timeline-comparison.png) | ![After mobile dark timeline](after/mobile-dark-timeline-comparison.png) |

</details>

<details>
<summary>favorites</summary>

| Viewport / theme | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light favorites](before/desktop-light-favorites-comparison.png) | ![After desktop light favorites](after/desktop-light-favorites-comparison.png) |
| desktop · dark | ![Before desktop dark favorites](before/desktop-dark-favorites-comparison.png) | ![After desktop dark favorites](after/desktop-dark-favorites-comparison.png) |
| mobile · light | ![Before mobile light favorites](before/mobile-light-favorites-comparison.png) | ![After mobile light favorites](after/mobile-light-favorites-comparison.png) |
| mobile · dark | ![Before mobile dark favorites](before/mobile-dark-favorites-comparison.png) | ![After mobile dark favorites](after/mobile-dark-favorites-comparison.png) |

</details>

<details>
<summary>search</summary>

| Viewport / theme | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light search](before/desktop-light-search-comparison.png) | ![After desktop light search](after/desktop-light-search-comparison.png) |
| desktop · dark | ![Before desktop dark search](before/desktop-dark-search-comparison.png) | ![After desktop dark search](after/desktop-dark-search-comparison.png) |
| mobile · light | ![Before mobile light search](before/mobile-light-search-comparison.png) | ![After mobile light search](after/mobile-light-search-comparison.png) |
| mobile · dark | ![Before mobile dark search](before/mobile-dark-search-comparison.png) | ![After mobile dark search](after/mobile-dark-search-comparison.png) |

</details>

<details>
<summary>tags</summary>

| Viewport / theme | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light tags](before/desktop-light-tags-comparison.png) | ![After desktop light tags](after/desktop-light-tags-comparison.png) |
| desktop · dark | ![Before desktop dark tags](before/desktop-dark-tags-comparison.png) | ![After desktop dark tags](after/desktop-dark-tags-comparison.png) |
| mobile · light | ![Before mobile light tags](before/mobile-light-tags-comparison.png) | ![After mobile light tags](after/mobile-light-tags-comparison.png) |
| mobile · dark | ![Before mobile dark tags](before/mobile-dark-tags-comparison.png) | ![After mobile dark tags](after/mobile-dark-tags-comparison.png) |

</details>

<details>
<summary>types</summary>

| Viewport / theme | Before | After |
| --- | --- | --- |
| desktop · light | ![Before desktop light types](before/desktop-light-types-comparison.png) | ![After desktop light types](after/desktop-light-types-comparison.png) |
| desktop · dark | ![Before desktop dark types](before/desktop-dark-types-comparison.png) | ![After desktop dark types](after/desktop-dark-types-comparison.png) |
| mobile · light | ![Before mobile light types](before/mobile-light-types-comparison.png) | ![After mobile light types](after/mobile-light-types-comparison.png) |
| mobile · dark | ![Before mobile dark types](before/mobile-dark-types-comparison.png) | ![After mobile dark types](after/mobile-dark-types-comparison.png) |

</details>

## After-only: new settings and time conversion

These are demonstrations, not upstream Before comparisons. The same UTC instants show New York’s previous date and daylight-saving jump.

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

