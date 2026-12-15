# Android compact composer evidence

> **Historical evidence — 2026-12-12.** This gallery predates the Send visibility and Message placeholder refinement. Its tests and screenshots belong to the source revisions below. See the [2026-12-15 review](../2026-12-15/README.md) for the current change.

English | [简体中文](README.zh-Hans.md)

**Accepted source:** [208f638ec3bf8e2de6471e7a146ac0ee4d856345](https://github.com/Xalalau/ferry/commit/208f638ec3bf8e2de6471e7a146ac0ee4d856345). Android tree: 6f32e832a7c2c4efa6fbce43542779a02243ca0e.

**Before:** exact upstream [ce377d0795f7665b83c8f5d5a668a06484d04855](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855). This is upstream Before, not an earlier review implementation.

**CI:** [48982512378](https://github.com/Xalalau/ferry/actions/runs/48982512378), helper b16537f36a67e8426266439710b4779dbd95939c. The complete candidate run passed 379 tests in 53 suites (376 repository tests plus 3 external fixture methods), with zero failures, errors or skips; Debug lint and assembly passed. Lint reports 41 warnings and 2 hints, with zero errors/fatal findings. The one added warning recommends the KTX Canvas.withClip convenience function for the standard save/clip/restore sequence. Before ran only the 3 external fixture methods, not the entire upstream suite.

## Scope and result

The 28 original PNGs form 14 matching Before/After pairs across Light and Dark. Seven states cover narrow idle, empty focus, focused draft, blurred draft, refocused draft, wide idle and wide focus. The actual composer is 360dp or 800dp wide at normal font scale. Existing tests and the fixture also verify scaled text, extreme-width fallback, editor identity, draft, selection and IME continuity.

The inactive narrow composer is now a single row. Focusing restores the original writing area. Its native draft preview is clipped to the current native text line without changing the text, selection, input type, scroll state or touch target. All ten pairs for focused, wide and refocused states are byte-for-byte identical to upstream. The four changed pairs are the inactive narrow hint and draft in both themes.

These are unedited captures of the production Compose Composer subtree, rendered with Robolectric 4.18.1, Android SDK 36 and Native Graphics, including the real EditText. They are not physical-device or whole-app screenshots. The fixture uses synthetic text and native focus/text/selection APIs. The APK receives separate Release build and final-main provenance validation.

## Receipts

- [CI validation](validation.json), [source inputs](source-inputs.json), [image manifest](manifest.json) and [original checksums](SHA256SUMS) are preserved exactly from the complete CI artifact.
- [Visual review](visual-review.json) records the completed inspection separately from the raw CI file's pending-review field.
- [Review checksums](REVIEW_SHA256SUMS) cover this complete published evidence folder.
- GitHub artifact 16620431970 ZIP SHA-256: e0dea405fc4954478f502b668e4af78f2195df3ad4181c9c50e000802f147f16.

## Before and After

### Narrow idle — 360dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-narrow-idle-light.png) | ![Light After](after/android-compact-composer-narrow-idle-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-narrow-idle-dark.png) | ![Dark After](after/android-compact-composer-narrow-idle-dark.png) |

### Narrow focused — 360dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-narrow-focused-light.png) | ![Light After](after/android-compact-composer-narrow-focused-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-narrow-focused-dark.png) | ![Dark After](after/android-compact-composer-narrow-focused-dark.png) |

### Narrow draft focused — 360dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-narrow-draft-focused-light.png) | ![Light After](after/android-compact-composer-narrow-draft-focused-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-narrow-draft-focused-dark.png) | ![Dark After](after/android-compact-composer-narrow-draft-focused-dark.png) |

### Narrow draft blurred — 360dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-narrow-draft-blurred-light.png) | ![Light After](after/android-compact-composer-narrow-draft-blurred-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-narrow-draft-blurred-dark.png) | ![Dark After](after/android-compact-composer-narrow-draft-blurred-dark.png) |

### Narrow draft refocused — 360dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-narrow-draft-refocused-light.png) | ![Light After](after/android-compact-composer-narrow-draft-refocused-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-narrow-draft-refocused-dark.png) | ![Dark After](after/android-compact-composer-narrow-draft-refocused-dark.png) |

### Wide idle — 800dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-wide-idle-light.png) | ![Light After](after/android-compact-composer-wide-idle-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-wide-idle-dark.png) | ![Dark After](after/android-compact-composer-wide-idle-dark.png) |

### Wide focused — 800dp

| Theme | Before upstream | After |
|---|---|---|
| Light | ![Light Before](before/android-compact-composer-wide-focused-light.png) | ![Light After](after/android-compact-composer-wide-focused-light.png) |
| Dark | ![Dark Before](before/android-compact-composer-wide-focused-dark.png) | ![Dark After](after/android-compact-composer-wide-focused-dark.png) |
