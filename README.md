# Compact composer — upstream comparison

English | [简体中文](README.zh-Hans.md)

Before is the actual upstream main at [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855). After is the new compact-composer implementation. Images are unedited captures of the production UI.

## Web evidence

[All 32 Web screenshots](web/README.md) cover light and dark themes at 390 and 1280 CSS pixels: empty and multiline draft, focused and resting.

The Web After binary is built from [f63aa27](https://github.com/Xalalau/ferry/commit/f63aa276ce872b7deee84d60d201de327ccd61da), assets tree <code>f801f2e8236446425477d0c41afc59831296a64a</code>. Both roles were built from clean worktrees. Binary and image SHA-256 values, source commits, frames and measured styles are included in the manifests and receipts.

The comparison checks existing colors, borders, corners, typography, padding and control styles. The wide composer and every focused writing state have identical measured editor, control and composer rectangles before and after. Only the resting narrow row folds.

| Web scenario, both themes | Upstream height | After height |
| --- | ---: | ---: |
| Narrow, empty, resting | 106 px | 60 px |
| Narrow, empty, focused | 106 px | 106 px |
| Narrow, three-line draft, resting | 149 px | 60 px |
| Narrow, three-line draft, focused | 149 px | 149 px |
| Wide, empty | 60 px | 60 px |
| Wide, three-line draft | 104 px | 104 px |

The renderer is the packaged Ferry Web UI in Chromium on Linux, with a mobile-sized viewport for narrow captures. These are browser screenshots, not Android or iOS screenshots. The Android gallery below uses native production components. iOS captures will be added after its remaining UI gate and visual review.

## Android evidence

[All 28 Android captures](android/README.md) compare the production Compose Composer and native EditText against the same upstream baseline: seven states in each theme, at 360dp and 800dp.

The accepted Android source is [208f638](https://github.com/Xalalau/ferry/commit/208f638ec3bf8e2de6471e7a146ac0ee4d856345). [CI 48982512378](https://github.com/Xalalau/ferry/actions/runs/48982512378) passed 379 tests across 53 suites, Debug assembly and lint without errors. All ten focused, wide and reopened-draft image pairs are byte-for-byte identical to upstream.

The native renderer is Robolectric 4.18.1 / Android SDK 36 / Native Graphics. These are real production component renders with the real EditText, not whole-app or physical-device screenshots. See the preserved [raw receipts](android/validation.json), [completed visual review](android/visual-review.json) and [image manifest](android/manifest.json).

The source-tree [integration proof](receipts/integration-equivalence.json) checks that the independent feature and fork integration contain the exact Web, Android and iOS source trees under validation. Main promotion remains gated on the remaining CI results.

## Reproduction and attribution

- [Web source/build receipts](receipts/web)
- [Image, frame and style comparison](web/comparison.json)
- [Capture and verification scripts used in Sandboxd](tools)
- [Full Web/server CI](https://github.com/Xalalau/ferry/actions/runs/48983172688) — passed 307 Web tests, Go race tests, go vet and repository checks

The scripts retain the sandbox paths used for the captures. No production source was patched at runtime and no image was synthesized or retouched. Fixture messages are test-only messages in an isolated local server.

## Review observations

Eight focused Web regressions passed, covering composer activation, resize, draft/selection/IME continuity, message following from the end zone and preserved older reading position when reopening during a delayed send receipt. The complete Web/server CI also passed after these reading-position corrections. Pointer activation in the center and keyboard Tab are also covered. A separate Chromium touch probe found native touch adjustment can choose the neighboring expiry picker when tapping only 2 px inside the narrow field's upper-left corner. The same result occurs without the preview mask; center and edge-center taps activate the editor. The editor's DOM hit rectangle is unchanged.
