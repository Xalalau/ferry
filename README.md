# Filtered message actions: review evidence

English | [简体中文](README.zh-Hans.md)

This branch contains original application captures and public validation receipts for actions and selection in Favorites, Search, tag filters and message-type filters. **Before is the exact upstream main baseline `max1874/ferry@b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`.**

## Galleries

The accepted gallery contains **164 original PNGs: Web 80, Android 48 and iOS 36**. It includes **40 Before/After pairs and 84 After-only images**, covering all four result contexts in Light and Dark.

| Client | Before | After | Captured After source | Renderer and gallery |
| --- | ---: | ---: | --- | --- |
| Web | 16 | 64 | `cc0e46a` | Packaged Ferry servers in Chromium; desktop and 320 px mobile viewport. [English](web/README.md) · [简体中文](web/README.zh-Hans.md) |
| Android | 16 | 32 | `108cf6ce` | Production FerryApp/Compose with Robolectric Native Graphics. [English](android/README.md) · [简体中文](android/README.zh-Hans.md) |
| iOS | 8 | 28 | `c2d3d0c` | Production app in iPhone Simulator; native context menus and controls. [English](ios/README.md) · [简体中文](ios/README.zh-Hans.md) |

The source manifests retain complete commit identities, original dimensions, renderer details, fixture/source hashes and PNG hashes. Light and Dark cover all four result contexts. Comparable list/menu states are paired; states introduced by this change are labelled **After only**. The iOS scope journey also records acknowledgement, query retirement, tag removal and explicit Reply. Diagnostic images and failed attempts do not contribute to the accepted PNG count.

The Web mobile viewport, Android component renderer and iOS Simulator have different execution environments. These records do not claim physical-device, physical mouse/trackpad or cross-device LAN acceptance.

## Validation

| Gate | Accepted evidence |
| --- | --- |
| Web/server — [48929463074](https://github.com/Xalalau/ferry/actions/runs/48929463074) | **306 unit and browser tests passed under `node --test`**, with 0 failures, cancellations, skips or TODO. Repository policy, Go race tests and vet passed. [Source/workflow identities and logs](validation/web-server/summary.json). |
| Android — [48933518601](https://github.com/Xalalau/ferry/actions/runs/48933518601) | **376 unit/UI tests across 52 suites passed**, with 0 failures, errors or skips. Debug build and lint passed; lint has 40 warnings and 2 hints, with no Error/Fatal findings. All **48** original PNGs were reviewed. [Validation and visual review](android/validation.json). |
| iOS After — [accepted run](https://github.com/Xalalau/ferry/actions/runs/48955313475) | Production build, **214 unit methods and 3 native UI journeys passed**, with no failures or skips. All **28 original After PNGs** were visually reviewed on the exact production iOS tree; acceptance retains the Reply-preview layout limitation described below. [Receipt](ios/after-validation.json). |
| iOS Before — [48938984134](https://github.com/Xalalau/ferry/actions/runs/48938984134) | **2 UI journeys and 8 original screenshots passed** the functional, byte-integrity and visual checks. [Receipt](ios/before-validation.json). |

The CI TAP includes a passing **320 × 640** keyboard/touch selection regression. Separately, the [Web capture manifest](web/manifest.json) records **80 original Chromium screenshots**, desktop **1280 × 900** and mobile **320 × 780**, with toolbar/popup bounds checks and **32 grouped-header geometry checks**. Capture provenance and PNG hashes belong to that separate screenshot run.

The Android Before comparison runs nine fixture methods; the iOS Before comparison runs two list-capture journeys. These baseline gates do not claim a full upstream test-suite run. Earlier Android attempts are recorded in its validation history; iOS attempts remain in [its history](ios/attempt-history.json).

**Recorded iOS visual limitation:** The [explicit Reply capture](ios/after/light-search-explicit-reply.png) shows the correct `Harbor beta` original, `Harbor laptop` author and preserved composer draft, but the quote preview expands into an excessively tall empty area. `ReplyQuote.swift` is byte-identical between upstream `b0d88ff` and captured source `c2d3d0c`. No corresponding Before Reply image was captured, so identical upstream rendering is not established. Visual acceptance retains this limitation; this change does not fix the preview layout or claim unrestricted visual approval of it.

## Source identity

The independent feature branch is [`b6b87774fe459ebd3de1a2c1b5fd17e8030a0dd7`](https://github.com/Xalalau/ferry/commit/b6b87774fe459ebd3de1a2c1b5fd17e8030a0dd7). The fork integration candidate is [`de76d32af5e707daa8d3dc535145874fa39276d1`](https://github.com/Xalalau/ferry/commit/de76d32af5e707daa8d3dc535145874fa39276d1).

[Source equivalence](validation/integration-source-equivalence.json) records the Web/server paths, complete Android/iOS trees and unchanged fork-only `compose.xala.yaml`. Web CI ran at `61a6b31`; Web captures ran at `cc0e46a` and retain the same production asset hash. Android evidence comes from the final guarded source `108cf6ce`; the earlier `ea9dc175` / 373-test source is superseded. Each platform's gate and visual receipt establish acceptance separately from source equivalence.

## Signed Android Release APK

[Release CI 48942418902](https://github.com/Xalalau/ferry/actions/runs/48942418902) built the pinned **integration candidate `de76d32af5e707daa8d3dc535145874fa39276d1`**. It passed 376 tests, Release lint and Release assembly. Verification covers APK Signature Scheme v2, the persistent review certificate, ZIP alignment, a non-debuggable Release manifest, the APK SHA-256 and all 188 Android source-input hashes. Release lint records 40 warnings and 2 hints, with no Error/Fatal findings.

The original build receipt preserves the integration checkout and pending delivery condition recorded at build time.

The separate [final-main verification](validation/android-release/final-main-verification.json) confirms that remote `Xalalau/ferry:main` and the APK use the exact full commit **`de76d32af5e707daa8d3dc535145874fa39276d1`**. [Public Release receipts](validation/android-release/README.md) retain the original integration-build provenance, the iOS acceptance before promotion, and the final source proof after promotion.
