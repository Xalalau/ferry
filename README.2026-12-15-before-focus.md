# Compact composer: better use of writing space

English | [简体中文](README.zh-Hans.md)

The compact composer leaves more room for the conversation while the narrow editor is at rest. Hiding Send in that resting row also gives its width back to the message field. Activating the editor restores the full writing row, and any attachment keeps Send available. The normal wide layout keeps its existing controls and contextual hint.

## Current revision: 2026-12-15

[Open the current comparison and validation overview](2026-12-15/README.md).

The feature head is [4f20a83](https://github.com/Xalalau/ferry/commit/4f20a83d24e1f2431dc0c18f1fadb602a4c037d6), integrated into main at [44a6d65](https://github.com/Xalalau/ferry/commit/44a6d65211e77ddb7fd670b84a3da77fa3a18732). Before evidence is attributed to genuine upstream [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855). The [integration receipt](2026-12-15/integration.json) reconciles the recorded source inputs with the feature and main commits.

| Composer state | Placeholder | Send |
| --- | --- | --- |
| Narrow, collapsed and resting, no attachment | `Message` | Hidden; its width goes to the field |
| Narrow, collapsed with any attachment | `Message` | Visible |
| Expanded for writing or the editing/action focus path | Existing contextual hint | Visible |
| Wide enough for the normal single row | Existing contextual hint | Visible |

Existing sending and disabled states still apply. Adding a file or recording does not send it automatically. The contextual hint continues to reflect ordinary messages, replies, Agent input or captions when the editor is expanded or wide.

## Space recovered

| Platform and measured configuration | Result |
| --- | --- |
| Web, 390 × 840 CSS pixels, empty resting editor, Light/Dark | Composer height falls from 106 px to 60 px: **46 vertical pixels returned to the conversation** |
| Web, same compact row with Send hidden versus visible | **46 px recovered within the row**: 42 px for Send plus its 4 px gap; usable field width is 131 px versus 85 px |
| Android, narrow native component, Light/Dark | **48 dp recovered horizontally** for the compact field when Send is hidden |

Expansion restores the full writing row. The Web wide comparison at 1280 × 840 remains 60 px high with 509 px of usable field width. Measurements describe the documented configurations; each platform gallery records its renderer and limits.

## Current evidence and validation

| Platform | Gallery and receipts | Status for this revision |
| --- | --- | --- |
| Web | [Before/After gallery](2026-12-15/web/README.md), [validation receipt](2026-12-15/web/receipts/web-review.md) | Eight distinct composer scenarios have passing results: the full run recorded 7 passes and 1 test synchronization failure, then the corrected affected journey passed individually. Eleven additional tests and the palette checker passed. |
| Android | [Native gallery and receipts](2026-12-15/android/README.md) | The complete suite on main `44a6d65` passed **405 tests, 0 failures, 0 errors, 0 skipped**. Release lint and assembly passed; lint reports 0 Error/Fatal findings, 42 warnings and 2 hints. |
| iOS | [Implementation and validation boundary](2026-12-15/ios/README.md), [static review](2026-12-15/ios/static-review.md) | **No new iOS build, native test run or screenshot was produced.** Static review and prepared coverage are recorded separately. |

The Web captures come from the packaged production UI in Chromium. Android captures use production Compose components and the native EditText under Robolectric Native Graphics. Neither establishes physical-device acceptance. Historical iOS simulator images retain their original source attribution and do not establish the revised Send/placeholder behavior.

## Historical evidence

The earlier overview and all of its platform galleries and receipts remain available under their recorded revisions:

- [2026-12-12 overview](README.2026-12-12.md)
- [Earlier Web gallery](web/README.md)
- [Earlier Android gallery](android/README.md)
- [Earlier iOS gallery](ios/README.md)
