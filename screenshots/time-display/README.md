# Ferry time display evidence

English | [简体中文](README.zh-Hans.md)

## Current review — local preferences only

**[Open the current 2026-12-13 review](review-2026-12-13/README.md).** It contains 12 Web Settings captures and 10 Android production UI captures for the revised local-only scope, with final validation receipts and iOS limited to static review.

## Historical galleries — superseded server-default proposal

The galleries and receipts below belong to the earlier proposal with a shared server display default. They are retained for history and do not validate the current local-only revision. Any pending/rerun statements below describe that historical capture session.

Real screenshots for [PR #111](https://github.com/max1874/ferry/pull/111). Before means upstream max1874/ferry at ce377d0795f7665b83c8f5d5a668a06484d04855. After means the implemented time display feature; every platform records the exact source used.

| Platform | Matching Before / After pairs | After-only demonstrations | Renderer and gallery |
| --- | ---: | ---: | --- |
| Web | 24 | 14 | [Chromium desktop, mobile and narrow layouts](web/README.md) |
| Android | 4 | 10 | [Production Compose, SDK 36 Native Graphics](android/README.md) |
| iOS | 4 accepted; 2 pending | Pending | [Native Simulator timeline/Devices pairs](ios/README.md); Settings validation is in progress. |

These 88 originals include both themes. The Web gallery covers Settings, timeline, favorites, search, tags and message-type filters. Native and browser renderers are labelled separately; an Android component render is not claimed as a physical-device or LAN acceptance test.

Matching comparisons use the same fixture, theme and viewport on both source versions. New controls and UTC/New York demonstrations are listed separately and never presented as an upstream Before image. PNG bytes are unretouched; manifests record source IDs, fixture and image hashes.

The server keeps UTC instants. The visual demonstrations change their presentation only, including midnight and daylight-saving transitions. See [the implementation contract](https://github.com/Xalalau/ferry/blob/feat/display-timezones/docs/time-display.md).

## Source and validation receipts

- [Web manifest](web/manifest.json)
- [Android sources](android/source-inputs.json) and [validation receipt](android/validation-receipt.json)
- [Android tests, lint and build](https://github.com/Xalalau/ferry/actions/runs/49039516821)

The PR remains a draft until the full validation and evidence set is complete.
