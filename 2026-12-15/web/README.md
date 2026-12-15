# Web: more room in the message composer

> English | [简体中文](README.zh-Hans.md)

This change uses the composer's space more efficiently. At rest, the narrow writing row folds to leave more room for the conversation. The compact field also receives the width previously occupied by Send. Activating the same field restores its full writing row; an attachment makes Send available immediately.

The captures below are unedited production Web UI in Chromium 158.0.8127.107 on Alpine Linux, driven by Playwright 1.65.2. Narrow captures use a 390 × 840 CSS-pixel viewport, and wide captures use 1280 × 840. They are browser captures, not Android or iOS screenshots.

## Save vertical space while the editor is at rest

Before is genuine upstream [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855). After uses the Web assets committed in [4278c79](https://github.com/Xalalau/ferry/commit/4278c79ddddf3f05d2e917be3ca496e9a1c6430e); the [integration receipt](../integration.json) checks their exact hashes.

Both columns have the same viewport, message body, theme and empty, unfocused editor. Fixture message timestamps come from separate runs; no full-image pixel-identity claim is made.

| Theme | Upstream: writing row stays open, 106 px high | After: compact at rest, 60 px high |
| --- | --- | --- |
| Light | ![Upstream light: two composer rows at rest](before/composer-light-resting-narrow.png) | ![After light: Message and no Send leave more room](after/composer-light-compact.png) |
| Dark | ![Upstream dark: two composer rows at rest](before/composer-dark-resting-narrow.png) | ![After dark: Message and no Send leave more room](after/composer-dark-compact.png) |

**The resting composer returns 46 vertical pixels to the conversation in this configuration.** Its existing colors, border, corners, control sizes and editor remain in use.

## Use the compact field's width, then restore controls when needed

These are different states of the same proposed implementation at the same narrow width. The compact idle field has **131 px of usable text width**, versus **85 px** when Send is visible in the compact row: hiding its 42 px button and 4 px gap gives **46 px back to the field**. The expanded editor deliberately provides a larger, full writing row with 269 px of usable text width.

| Theme | Compact, no attachment: Message, Send hidden | Editing: contextual hint and Send return | Compact with attachment: Message, Send visible |
| --- | --- | --- | --- |
| Light | ![Light compact field reclaims Send width](after/composer-light-compact.png) | ![Light editor expanded above the controls](after/composer-light-expanded.png) | ![Light queued attachment restores Send](after/composer-light-attachment.png) |
| Dark | ![Dark compact field reclaims Send width](after/composer-dark-compact.png) | ![Dark editor expanded above the controls](after/composer-dark-expanded.png) | ![Dark queued attachment restores Send](after/composer-dark-attachment.png) |

An attachment retains the ordinary queue above the controls. Its 117 px total height includes that queue; the composer without a queue is 60 px high. Files still require an explicit Send.

## Wide composers keep their existing layout

When enough inline writing space exists, Send remains visible and the original contextual placeholder stays. Both versions measure 60 px in height and 509 px of usable field width here.

| Theme | Upstream wide | After wide |
| --- | --- | --- |
| Light | ![Upstream wide light composer](before/composer-light-wide.png) | ![After wide light composer retains Send](after/composer-light-wide.png) |
| Dark | ![Upstream wide dark composer](before/composer-dark-wide.png) | ![After wide dark composer retains Send](after/composer-dark-wide.png) |

## Evidence and limits

Eight distinct composer scenarios have passing results on the final production assets. The full invocation recorded seven passes and one test synchronization failure; the corrected affected journey then passed individually. Additional gates passed: five draft/command tests, three queue/drop/paste tests, two reading-position tests, one theme test and the palette checker. The [complete receipt](receipts/web-review.md) preserves exact commands, results and the reduced-motion focus fix.

- [Before source, binary, image hashes and geometry](before/manifest.json)
- [After state measurements](after/composer-space-metrics.json)
- [Checksums of the 12 displayed original PNGs](images.json)
- [After build inputs](receipts/web-after-source.json)
- [Source/test/log checksum manifest](receipts/web-checksum-manifest.json)

The After binary was built from the final assets before they were committed; the receipt records that fact and matches all 78 asset hashes to the feature commit. The source checksum manifest also lists three auxiliary test captures which are not part of this 12-image gallery. These measurements establish the documented browser configuration; they do not establish Safari or physical-device acceptance.
