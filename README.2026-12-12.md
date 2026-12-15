# Compact composer — upstream comparison

> Historical evidence from the initial compact-composer revision. The source commits and test results below predate the Send visibility and placeholder changes of 2026-12-15. See the [current review](README.md).

English | [简体中文](README.2026-12-12.zh-Hans.md)

Before is the actual upstream main at [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855). After is the new compact-composer implementation. Images are unedited captures of the production UI. The galleries contain **88 comparison images / 44 before-and-after pairs**: 32 Web, 28 Android and 28 iOS. Raw duplicate exports and teardown diagnostics are retained for provenance and are excluded from this count.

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

The renderer is the packaged Ferry Web UI in Chromium on Linux, with a mobile-sized viewport for narrow captures. The Android gallery uses native production components, and the iOS gallery uses the production app in an iPhone Simulator. Renderer details are stated separately for each platform.

## Android evidence

[All 28 Android captures](android/README.md) compare the production Compose Composer and native EditText against the same upstream baseline: seven states in each theme, at 360dp and 800dp.

The accepted Android source is [208f638](https://github.com/Xalalau/ferry/commit/208f638ec3bf8e2de6471e7a146ac0ee4d856345). [CI 48982512378](https://github.com/Xalalau/ferry/actions/runs/48982512378) passed 379 tests across 53 suites, Debug assembly and lint without errors. All ten focused, wide and reopened-draft image pairs are byte-for-byte identical to upstream.

The native renderer is Robolectric 4.18.1 / Android SDK 36 / Native Graphics. These are real production component renders with the real EditText, not whole-app or physical-device screenshots. See the preserved [raw receipts](android/validation.json), [completed visual review](android/visual-review.json) and [image manifest](android/manifest.json).

## iOS evidence

[All 28 iOS screenshots](ios/README.md) cover seven states in each theme, including narrow activation, blur/refocus with the same three-line draft, and focused/resting wide landscape. All 14 paired states passed geometry comparison: control dimensions match within one point throughout, and focused/wide editor dimensions also match. All 28 original images were reviewed; the compact preview paints one line without fragments of the next line.

The production source is [1304fa4](https://github.com/Xalalau/ferry/commit/1304fa436644e20849ca13c8530a6db5f860456f). [After Light and Dark](https://github.com/Xalalau/ferry/actions/runs/48996542284) and [Before Dark](https://github.com/Xalalau/ferry/actions/runs/48996067388) completed successfully. Before Light reuses its seven passing scenes from [48989772024](https://github.com/Xalalau/ferry/actions/runs/48989772024); that run later failed at Dark login, so only the independently verified Light result is accepted. The [per-theme provenance](ios/before/provenance.json) preserves that distinction. Neither final Before Dark nor After needed the helper's recorded connection-timeout retry.

The [216 passing unit tests](https://github.com/Xalalau/ferry/actions/runs/48986049794) use the identical final iOS source and are retained separately from the capture-only reruns. The renderer is an iPhone 17 Pro Simulator, iOS 26.5, Xcode 26.6, Dynamic Type Large, standard contrast and English locale. Full-screen PNG bytes and orientation metadata remain unchanged. These results cover this Simulator configuration; they do not establish physical-device or LAN acceptance.

## Final integration and Android Release

The source-tree [integration proof](receipts/integration-equivalence.json) was recorded before main promotion. It verifies that independent feature [d492c65](https://github.com/Xalalau/ferry/commit/d492c6523ee2e99b7775d55b2ed1b7b2cce789a4) and integration [77297c6](https://github.com/Xalalau/ferry/commit/77297c6aa00098bdc8c61e886aa0b5b128406790) contain the exact validated Web, Android and iOS trees and preserve their branch histories.

After validation, fork main was fast-forwarded to that exact integration commit. The separate [final-main verification](receipts/android-release/final-main-verification.json) confirms that remote main equals the APK's full source commit. The earlier candidate provenance and its pending status are preserved as historical build records. The fork-only `compose.xala.yaml` is unchanged and remains outside the independent upstream PR.

The [signed Release build](https://github.com/Xalalau/ferry/actions/runs/48988238615) passed all 376 repository tests, Release lint and assembly. Signature, alignment, non-debuggable status and all 188 Android source inputs were checked. Lint recorded 41 warnings and two hints, with no Error/Fatal findings. [Original Release receipts](receipts/android-release/artifact/) and [artifact download checksums](receipts/android-release/artifact-download.json) record the test signing certificate and APK provenance. The APK is distributed separately, rather than committed to this screenshots branch.

## Reproduction and attribution

- [Web source/build receipts](receipts/web)
- [Image, frame and style comparison](web/comparison.json)
- [Capture and verification scripts used in Sandboxd](tools)
- [Full Web/server CI](https://github.com/Xalalau/ferry/actions/runs/48983172688) — passed 307 Web tests, Go race tests, go vet and repository checks

The scripts retain the sandbox paths used for the captures. No production source was patched at runtime and no image was synthesized or retouched. Fixture messages are test-only messages in an isolated local server.

## Review observations

Eight focused Web regressions passed, covering composer activation, resize, draft/selection/IME continuity, message following from the end zone and preserved older reading position when reopening during a delayed send receipt. The complete Web/server CI also passed after these reading-position corrections. Pointer activation in the center and keyboard Tab are also covered. A separate Chromium touch probe found native touch adjustment can choose the neighboring expiry picker when tapping only 2 px inside the narrow field's upper-left corner. The same result occurs without the preview mask; center and edge-center taps activate the editor. The editor's DOM hit rectangle is unchanged.
