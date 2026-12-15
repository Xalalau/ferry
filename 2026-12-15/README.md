# Better use of composer space — 2026-12-15

English | [简体中文](README.zh-Hans.md) | [Evidence index](../README.md)

The narrow composer should take less space while it is resting and give that space back when writing needs it. This revision folds the resting writing row and hides Send until the user expands the editor or an attachment is present. Removing Send from that compact row gives its width to the field, with no empty reserved slot. The same editor, native controls and contextual writing hints remain in use.

## State contract

| State | Placeholder | Send | Space and behavior |
| --- | --- | --- | --- |
| Collapsed, resting, no attachment | Exactly `Message` | Hidden | The field receives Send's width and adjacent gap. |
| Collapsed with any attachment | Exactly `Message` | Visible | The existing queue and sending rules apply. |
| Expanded for writing or the editing/action focus path | Existing contextual hint | Visible | The full writing row is available. |
| Normal wide single row | Existing contextual hint | Visible | The existing inline layout remains available. |

Contextual hints include ordinary messaging, replies, Agent input and captions. Existing enabled/disabled and sending states continue to govern the visible button. Picking, dropping or pasting supported files, converting long text into a file, and camera or voice capture feed the same attachment rule; Send still requires an explicit action.

The full set of controls determines whether the ordinary wide layout fits. Hiding Send changes the compact field's available width without changing that admission budget. The editor stays mounted across presentation changes so draft, selection and input-method state can remain with it. Executed coverage and remaining native validation limits are stated separately below.

## Measured space savings

### Web: less height at rest, more width within the compact row

At 390 × 840 CSS pixels, the upstream empty resting composer is 106 px high and the compact revision is 60 px high. This returns **46 vertical pixels to the conversation** in both Light and Dark.

At the same narrow geometry, the compact field has 131 px of usable width with Send hidden and 85 px with Send visible. The **46 px recovered within the row** consists of the 42 px button and its 4 px gap. Expanding the editor restores a larger 269 px usable writing width. A compact attachment state measures 117 px high including its queue; that queue height is not part of the empty-row comparison.

At 1280 × 840, the upstream and revised wide rows both measure 60 px high with 509 px of usable field width. The [Web gallery](web/README.md) shows the matched Before/After resting and wide comparisons, followed by compact, expanded and attachment states at the same narrow width.

### Android: recover Send's width in the native composer

The narrow native component returns **48 dp horizontally** to the compact field when Send is hidden. The [Android gallery and receipts](android/README.md) show compact, expanded, attachment and wide states in Light and Dark, with the production Compose composer and native EditText.

The Android Before material is attributed to upstream `ce377d0`; the [baseline-equivalence record](android/baseline-equivalence.json) describes the reused fixture inputs and original image checksums. Its provenance is separate from the current revision's suite and renders.

### iOS: implementation prepared; native execution outstanding

The revised iOS source follows the same state contract and retains one UITextView. **No new iOS build, native test run or screenshot was produced for this revision.** The work environment did not provide Xcode. Two independent static reviews and prepared geometry, hosted-editor and hardware-keyboard coverage are recorded in the [iOS review](ios/README.md).

Earlier simulator screenshots and unit results remain associated with their original source revision. They are not counted as execution evidence for the new hidden Send and literal `Message` behavior.

## Source and capture provenance

| Role | Revision or record |
| --- | --- |
| Genuine upstream baseline | [ce377d0795f7665b83c8f5d5a668a06484d04855](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855) |
| Current feature head | [4f20a83d24e1f2431dc0c18f1fadb602a4c037d6](https://github.com/Xalalau/ferry/commit/4f20a83d24e1f2431dc0c18f1fadb602a4c037d6) |
| Integrated main | [44a6d65211e77ddb7fd670b84a3da77fa3a18732](https://github.com/Xalalau/ferry/commit/44a6d65211e77ddb7fd670b84a3da77fa3a18732) |
| Source reconciliation | [Integration receipt](integration.json) |
| Web source, image and test provenance | [Validation receipt](web/receipts/web-review.md), [source/log checksums](web/receipts/web-checksum-manifest.json), [displayed image checksums](web/images.json) |
| Android source, renders and runtime validation | [Platform gallery and receipts](android/README.md) |
| iOS static source and unexecuted coverage | [Static review](ios/static-review.md), [source file hashes](ios/static-files.json) |

The Web After binary was built before the final assets were committed; the receipt records its exact asset and binary hashes. Integration reconciles those inputs with the committed sources. Web Before and After use the same message body, viewport, theme and empty resting state, with message timestamps generated by separate fixture runs. The comparison does not claim complete pixel identity between those executions.

Web evidence uses Chromium 158.0.8127.107 on Alpine Linux with Playwright 1.65.2. Android evidence uses Robolectric 4.18.1, Android SDK 36 and Native Graphics. These are recorded browser and native-component configurations; they do not establish physical-device acceptance.

## Validation status

| Gate | Recorded result |
| --- | --- |
| Web composer, full invocation | **7 passed, 1 failed** because a new assertion ran before the scheduled layout update. |
| Web affected journey after test synchronization correction | **1 passed, 0 failed**, using the same final production assets. Together, the two records verify all eight distinct composer scenarios; they are not a single clean 8/8 invocation. |
| Web draft and command regression | **5 passed** |
| Web queue/drop/long-paste regression | **3 passed** |
| Web own-send reading position, desktop and narrow touch | **2 passed** |
| Shared theme regression and palette checker | **1 test passed**; palette checker passed. |
| Android complete suite on main `44a6d65` | **405 tests, 0 failures, 0 errors, 0 skipped** |
| Android Release lint and assembly | **Passed.** Release lint reports 0 Error/Fatal findings, 42 warnings and 2 hints. |
| Revised iOS implementation | **Static review only; native build, tests and capture unexecuted.** |

The Web receipt preserves the original failed run and the successful focused rerun. It also documents a separate production fix: under reduced motion, a visibility transition delayed Send becoming focusable after image paste. Send visibility now settles immediately, and the synchronous editor-to-Send focus assertion passes.

## Browse the evidence

- [Web comparison, state sequence, measurements and receipts](web/README.md)
- [Android native state gallery and receipts](android/README.md)
- [iOS implementation review and validation boundary](ios/README.md)
- [Historical 2026-12-12 overview](../README.2026-12-12.md)

The historical index is preserved unchanged. Its earlier images and validation results keep their own revision attribution.
