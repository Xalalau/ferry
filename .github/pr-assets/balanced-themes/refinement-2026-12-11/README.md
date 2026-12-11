# Refined themes — 11 December 2026

> Historical intermediate-theme comparison. For the corrected upstream baseline and current review, use the [upstream-to-final gallery](../upstream-comparison-2026-12-11/README.md).

> English | [简体中文](README.zh-Hans.md)

This set compares the first balanced-theme implementation with its final refinement in [PR #108](https://github.com/max1874/ferry/pull/108). All images are original application or production-component captures using synthetic data. The [earlier comparison](../README.md) remains available with its original sources and outcomes.

## Sources and scope

| Platform | Before | After | Renderer |
| --- | --- | --- | --- |
| Web | 502ec200e681c87eea91f70b2c20f9cc28188fd1 | 4a0c2a12a9810a263dcb8234e38cb9d513792b2d | Chromium 158.0.8127.107 on Alpine Linux; Playwright 1.65.2; real Go server and embedded production assets |
| Android | c4a193fa12b537eca39c31f0ed99df0f9fc33cf5 | e889eac684d1fddd90e862de58e62ef64e4ef226 | Robolectric 4.18.1, SDK 36 Native Graphics; production Compose components |
| iOS | ca063fef6d2a6c9b5be8bf93788763a8c13a6a58 | b08d98968705ebae18c9348efaa1caf7b98b046a | Xcode 26.6; iOS 26.5 Simulator; iPhone 17 Pro; production SwiftUI |

The final independent visual head is **767da715e116985e869858b138349c293c4ca4c1**. The fork integration is **b08d98968705ebae18c9348efaa1caf7b98b046a**. Their complete application trees are identical; only the fork's Compose configuration and pinned Web CI runner differ. The complete Web tree matches capture source 4a0c2a1, the Android tree matches execution source e889eac, and the iOS tree matches execution source b08d989. Later follow-ups preserve those platform-specific identities; they are not relabeled as new executions. [source-provenance.json](source-provenance.json) records the exact tree identities, preserved ancestry and fork-only paths.

During validation, upstream accepted [#107](https://github.com/max1874/ferry/pull/107) at bb9542c4a40dd1cc179cfa3e979c01d271252a7e. Its only change is the Web CI runner pin, and the integration already contains the identical workflow. Application sources and the recorded execution identities remain unchanged. The provenance receipt distinguishes the previously merged upstream commit from this later observation.

Web before source 502ec20 is the prior visual implementation merged normally with the then-current upstream. Its captures and the final captures use the same fixture and viewports. Android runs the same capture fixture against both production sources without changing baseline production files. Synthetic content and scene states are matched; clock, message-time and version labels can differ between executions.

The iOS before images are reused, byte for byte, from successful [run 48724453125](https://github.com/Xalalau/ferry/actions/runs/48724453125). Their theme, TimelineView and composer definitions match the pre-refinement state; the complete older iOS tree differs because upstream later accepted image-cache fixes. They remain attributed to ca063fef and are not presented as a new execution. The [before-source comparison](ios/before-source-equivalence.json) records 11 identical visual-definition files and all six changed cache/client/model/test paths; it does not assert equivalent behavior for the complete older app.

## Verification

- **Web:** 15 interface cases, 25 gallery/export cases and 13 image-cache/settings cases passed without failures or skips. The Go suite and go vet passed. The paired capture journey produced **26 before/after pairs**, with no page errors or horizontal overflow, including 1280 × 840, 390 × 844 and 320 × 760 viewports. Draft/editor identity, visible keyboard focus and the unframed inner composer were checked.
- **Android:** [run 48786332744](https://github.com/Xalalau/ferry/actions/runs/48786332744) passed baseline **7/7** capture tests, candidate **349/349** tests in 50 suites, lint and assembleDebug. There were no failures, errors or skips. Lint reports 40 warnings and 2 hints, with no Error/Fatal findings. All 107 entries in the artifact’s SHA256SUMS were independently verified. The Android subset publishes **20 before and 31 after PNGs: 20 pairs plus 11 candidate-only captures**.
- **iOS:** [run 48799334776](https://github.com/Xalalau/ferry/actions/runs/48799334776) passed the candidate build, two adaptive-color/boundary tests, one production TagPills rendering probe and all three serial UI journeys, with no failures or skips. Manual Light/Dark, System overrides, relaunch persistence, draft/queue retention and Increase Contrast were exercised. Six appearance guards cover resting, focused and queued composers in both themes; independent PNG resampling reproduced every native median. The final set contains 16 app screenshots, 2 native tag atlases and 11 measurement JSONs. All 43 payloads plus the archive manifest were verified.
- **Design reference:** the palette checker and its regression test passed, covering 16 common roles, 12 Web roles, 48 Material3 mappings and both documentation languages. Repository policy, diff whitespace checks and 164 relative documentation links passed.

The first Android attempt, [48784961007](https://github.com/Xalalau/ferry/actions/runs/48784961007), correctly failed the new button-focus fixture while it was still in touch input mode. The follow-up enters keyboard mode, synchronizes Compose, and asserts initial focus before changing themes. All assertions remain; no production code changed. The successful final execution is separate from that failed attempt.

The initial iOS refinement [48785261834](https://github.com/Xalalau/ferry/actions/runs/48785261834) passed its six functional/rendering methods, but visual review rejected its light composer inside Dark. The follow-up places the existing focus styling before Liquid Glass; the final native images confirm the correct whole-composer appearance, visible outer focus and transparent unframed inner editor. An intermediate [harness build attempt](https://github.com/Xalalau/ferry/actions/runs/48797184273) stopped at a Swift type-checker limit in the new pixel sampler. Explicit Double intermediates resolved that compilation issue without changing production source, sampled regions or thresholds. Each attempt retains its own outcome in the receipts.

### Measured Web composites

Ratios below are minima in the sampled groups, not a certification of every possible UI state. Gates compare unrounded values.

| Sample group | Light | Dark |
| --- | ---: | ---: |
| Message text/link | 6.032592570859418 | 6.9486526508281266 |
| Attachment secondary text | 5.394533092210202 | 6.407286150323468 |
| Tag labels | 4.77073290383409 | 5.842371141626128 |
| Authored focus indicator | 7.078562499496731 | 7.942114158780668 |

The platform manifests identify every image's source, dimensions, byte count and SHA-256. [manifest.json](manifest.json) covers the complete published set. Detailed receipts: [Web](web/manifest.json), [Android](android/validation.json), [iOS](ios/validation.json).

## Review gallery

| Scene | Before | After |
| --- | --- | --- |
| Web · Light menu selection | <img src="web/before/light-03-expiry-selection.png" width="340" alt="Web · Light menu selection — before"> | <img src="web/after/light-03-expiry-selection.png" width="340" alt="Web · Light menu selection — after"> |
| Web · Dark settings | <img src="web/before/dark-07-settings.png" width="340" alt="Web · Dark settings — before"> | <img src="web/after/dark-07-settings.png" width="340" alt="Web · Dark settings — after"> |
| Web · Dark narrow layout | <img src="web/before/dark-13-narrow-timeline.png" width="340" alt="Web · Dark narrow layout — before"> | <img src="web/after/dark-13-narrow-timeline.png" width="340" alt="Web · Dark narrow layout — after"> |
| Android · Light selection | <img src="android/before/android-theme-settings-choice-menu-light.png" width="340" alt="Android · Light selection — before"> | <img src="android/after/android-theme-settings-choice-menu-light.png" width="340" alt="Android · Light selection — after"> |
| Android · Dark settings | <img src="android/before/android-theme-settings-preview-dark.png" width="340" alt="Android · Dark settings — before"> | <img src="android/after/android-theme-settings-preview-dark.png" width="340" alt="Android · Dark settings — after"> |
| Android · Dark messages and queue | <img src="android/before/android-theme-messages-queue-dark.png" width="340" alt="Android · Dark messages and queue — before"> | <img src="android/after/android-theme-messages-queue-dark.png" width="340" alt="Android · Dark messages and queue — after"> |
| iOS · Light timeline and composer | <img src="ios/before/light-timeline.png" width="340" alt="iOS · Light timeline and composer — before"> | <img src="ios/after/light-timeline.png" width="340" alt="iOS · Light timeline and composer — after"> |
| iOS · Dark timeline and composer | <img src="ios/before/dark-timeline.png" width="340" alt="iOS · Dark timeline and composer — before"> | <img src="ios/after/dark-timeline.png" width="340" alt="iOS · Dark timeline and composer — after"> |

### Complete capture index

#### Web

| File | Before | After |
| --- | --- | --- |
| dark-01-timeline.png | [before](web/before/dark-01-timeline.png) | [after](web/after/dark-01-timeline.png) |
| dark-02-composer-focus.png | [before](web/before/dark-02-composer-focus.png) | [after](web/after/dark-02-composer-focus.png) |
| dark-03-expiry-selection.png | [before](web/before/dark-03-expiry-selection.png) | [after](web/after/dark-03-expiry-selection.png) |
| dark-04-action-menu.png | [before](web/before/dark-04-action-menu.png) | [after](web/after/dark-04-action-menu.png) |
| dark-05-message-menu.png | [before](web/before/dark-05-message-menu.png) | [after](web/after/dark-05-message-menu.png) |
| dark-06-queue.png | [before](web/before/dark-06-queue.png) | [after](web/after/dark-06-queue.png) |
| dark-07-settings.png | [before](web/before/dark-07-settings.png) | [after](web/after/dark-07-settings.png) |
| dark-08-settings-sending.png | [before](web/before/dark-08-settings-sending.png) | [after](web/after/dark-08-settings-sending.png) |
| dark-09-field-focus.png | [before](web/before/dark-09-field-focus.png) | [after](web/after/dark-09-field-focus.png) |
| dark-10-dialog.png | [before](web/before/dark-10-dialog.png) | [after](web/after/dark-10-dialog.png) |
| dark-11-mobile-timeline.png | [before](web/before/dark-11-mobile-timeline.png) | [after](web/after/dark-11-mobile-timeline.png) |
| dark-12-mobile-composer-focus.png | [before](web/before/dark-12-mobile-composer-focus.png) | [after](web/after/dark-12-mobile-composer-focus.png) |
| dark-13-narrow-timeline.png | [before](web/before/dark-13-narrow-timeline.png) | [after](web/after/dark-13-narrow-timeline.png) |
| light-01-timeline.png | [before](web/before/light-01-timeline.png) | [after](web/after/light-01-timeline.png) |
| light-02-composer-focus.png | [before](web/before/light-02-composer-focus.png) | [after](web/after/light-02-composer-focus.png) |
| light-03-expiry-selection.png | [before](web/before/light-03-expiry-selection.png) | [after](web/after/light-03-expiry-selection.png) |
| light-04-action-menu.png | [before](web/before/light-04-action-menu.png) | [after](web/after/light-04-action-menu.png) |
| light-05-message-menu.png | [before](web/before/light-05-message-menu.png) | [after](web/after/light-05-message-menu.png) |
| light-06-queue.png | [before](web/before/light-06-queue.png) | [after](web/after/light-06-queue.png) |
| light-07-settings.png | [before](web/before/light-07-settings.png) | [after](web/after/light-07-settings.png) |
| light-08-settings-sending.png | [before](web/before/light-08-settings-sending.png) | [after](web/after/light-08-settings-sending.png) |
| light-09-field-focus.png | [before](web/before/light-09-field-focus.png) | [after](web/after/light-09-field-focus.png) |
| light-10-dialog.png | [before](web/before/light-10-dialog.png) | [after](web/after/light-10-dialog.png) |
| light-11-mobile-timeline.png | [before](web/before/light-11-mobile-timeline.png) | [after](web/after/light-11-mobile-timeline.png) |
| light-12-mobile-composer-focus.png | [before](web/before/light-12-mobile-composer-focus.png) | [after](web/after/light-12-mobile-composer-focus.png) |
| light-13-narrow-timeline.png | [before](web/before/light-13-narrow-timeline.png) | [after](web/after/light-13-narrow-timeline.png) |

#### Android

| File | Before | After |
| --- | --- | --- |
| android-attachment-actions.png | — | [after](android/after/android-attachment-actions.png) |
| android-composer-360.png | — | [after](android/after/android-composer-360.png) |
| android-composer-800.png | — | [after](android/after/android-composer-800.png) |
| android-image-size-settings.png | — | [after](android/after/android-image-size-settings.png) |
| android-message-actions.png | — | [after](android/after/android-message-actions.png) |
| android-selection-actions-320.png | — | [after](android/after/android-selection-actions-320.png) |
| android-theme-delete-dialog-dark.png | [before](android/before/android-theme-delete-dialog-dark.png) | [after](android/after/android-theme-delete-dialog-dark.png) |
| android-theme-delete-dialog-light.png | [before](android/before/android-theme-delete-dialog-light.png) | [after](android/after/android-theme-delete-dialog-light.png) |
| android-theme-export-options-dark.png | [before](android/before/android-theme-export-options-dark.png) | [after](android/after/android-theme-export-options-dark.png) |
| android-theme-export-options-light.png | [before](android/before/android-theme-export-options-light.png) | [after](android/after/android-theme-export-options-light.png) |
| android-theme-focused-composer-dark.png | — | [after](android/after/android-theme-focused-composer-dark.png) |
| android-theme-focused-composer-light.png | — | [after](android/after/android-theme-focused-composer-light.png) |
| android-theme-message-menu-dark.png | [before](android/before/android-theme-message-menu-dark.png) | [after](android/after/android-theme-message-menu-dark.png) |
| android-theme-message-menu-light.png | [before](android/before/android-theme-message-menu-light.png) | [after](android/after/android-theme-message-menu-light.png) |
| android-theme-messages-queue-dark.png | [before](android/before/android-theme-messages-queue-dark.png) | [after](android/after/android-theme-messages-queue-dark.png) |
| android-theme-messages-queue-light.png | [before](android/before/android-theme-messages-queue-light.png) | [after](android/after/android-theme-messages-queue-light.png) |
| android-theme-navigation-dark.png | [before](android/before/android-theme-navigation-dark.png) | [after](android/after/android-theme-navigation-dark.png) |
| android-theme-navigation-light.png | [before](android/before/android-theme-navigation-light.png) | [after](android/after/android-theme-navigation-light.png) |
| android-theme-navigation-menu-dark.png | [before](android/before/android-theme-navigation-menu-dark.png) | [after](android/after/android-theme-navigation-menu-dark.png) |
| android-theme-navigation-menu-light.png | [before](android/before/android-theme-navigation-menu-light.png) | [after](android/after/android-theme-navigation-menu-light.png) |
| android-theme-secondary-focus-dark.png | — | [after](android/after/android-theme-secondary-focus-dark.png) |
| android-theme-secondary-focus-light.png | — | [after](android/after/android-theme-secondary-focus-light.png) |
| android-theme-settings-choice-menu-dark.png | [before](android/before/android-theme-settings-choice-menu-dark.png) | [after](android/after/android-theme-settings-choice-menu-dark.png) |
| android-theme-settings-choice-menu-light.png | [before](android/before/android-theme-settings-choice-menu-light.png) | [after](android/after/android-theme-settings-choice-menu-light.png) |
| android-theme-settings-preview-dark.png | [before](android/before/android-theme-settings-preview-dark.png) | [after](android/after/android-theme-settings-preview-dark.png) |
| android-theme-settings-preview-light.png | [before](android/before/android-theme-settings-preview-light.png) | [after](android/after/android-theme-settings-preview-light.png) |
| android-theme-token-dialog-dark.png | [before](android/before/android-theme-token-dialog-dark.png) | [after](android/after/android-theme-token-dialog-dark.png) |
| android-theme-token-dialog-light.png | [before](android/before/android-theme-token-dialog-light.png) | [after](android/after/android-theme-token-dialog-light.png) |
| android-theme-token-scope-menu-dark.png | [before](android/before/android-theme-token-scope-menu-dark.png) | [after](android/after/android-theme-token-scope-menu-dark.png) |
| android-theme-token-scope-menu-light.png | [before](android/before/android-theme-token-scope-menu-light.png) | [after](android/after/android-theme-token-scope-menu-light.png) |
| android-timeline-image-preview.png | — | [after](android/after/android-timeline-image-preview.png) |

#### iOS

| File | Before | After |
| --- | --- | --- |
| dark-composer-focused.png | — | [after](ios/after/dark-composer-focused.png) |
| dark-connection.png | [before](ios/before/dark-connection.png) | [after](ios/after/dark-connection.png) |
| dark-editor.png | [before](ios/before/dark-editor.png) | [after](ios/after/dark-editor.png) |
| dark-queue.png | — | [after](ios/after/dark-queue.png) |
| dark-settings.png | [before](ios/before/dark-settings.png) | [after](ios/after/dark-settings.png) |
| dark-timeline-navigation.png | — | [after](ios/after/dark-timeline-navigation.png) |
| dark-timeline.png | [before](ios/before/dark-timeline.png) | [after](ios/after/dark-timeline.png) |
| increased-contrast-dark-settings.png | [before](ios/before/increased-contrast-dark-settings.png) | [after](ios/after/increased-contrast-dark-settings.png) |
| light-composer-focused.png | — | [after](ios/after/light-composer-focused.png) |
| light-connection.png | [before](ios/before/light-connection.png) | [after](ios/after/light-connection.png) |
| light-editor.png | [before](ios/before/light-editor.png) | [after](ios/after/light-editor.png) |
| light-queue.png | — | [after](ios/after/light-queue.png) |
| light-settings.png | [before](ios/before/light-settings.png) | [after](ios/after/light-settings.png) |
| light-timeline-navigation.png | — | [after](ios/after/light-timeline-navigation.png) |
| light-timeline.png | [before](ios/before/light-timeline.png) | [after](ios/after/light-timeline.png) |
| recovery-onboarding.png | [before](ios/before/recovery-onboarding.png) | — |
| system-light-onboarding.png | — | [after](ios/after/system-light-onboarding.png) |
| tag-pill-native-dark.png | [before](ios/before/tag-pill-native-dark.png) | [after](ios/after/tag-pill-native-dark.png) |
| tag-pill-native-light.png | [before](ios/before/tag-pill-native-light.png) | [after](ios/after/tag-pill-native-light.png) |

## Fork review APK

A signed Android Release was built from the exact final integration commit, with 349 unit tests in 50 suites, Release lint, signature v2 and ZIP alignment checks. It uses the existing review certificate, is not debuggable and records 184 unchanged Android inputs. The public [build provenance](android/release-provenance.json) and [independent verification](android/release-verification.json) preserve its source, run, APK hash and certificate fingerprint. This is a review build; no production deployment is part of the visual change.

## Reproducing the Web captures

Use a clean checkout of the recorded source, build cmd/ferry, install the same Playwright version and point FERRY_CHROMIUM to the chosen Chromium executable. Run [tools/web-capture.cjs](tools/web-capture.cjs) with FERRY_REPO, FERRY_BIN, FERRY_SCREENSHOTS and FERRY_SOURCE_SHA set. Both appearances run against the production server using the repository's synthetic fixture. Native workflow commits and pinned source inputs are recorded in their validation receipts.

## Interpretation

The final design uses darker neutral surfaces, full selected backgrounds without a leading color rail, quiet decorative boundaries and readable input/focus boundaries. The iOS inner composer outline is removed while the existing outer material and an authored focus ring remain. Construction rules and semantic roles belong to the [canonical design system](https://github.com/Xalalau/ferry/blob/767da715e116985e869858b138349c293c4ca4c1/docs/design-system.md), not to this evidence directory.

Robolectric screenshots are production-component renders, not emulator or physical-device screenshots. The iOS before set contains 10 app screenshots and 2 production TagPills atlases; the after set contains 16 app screenshots and 2 atlases. The app images are Simulator screenshots, while the atlases use SwiftUI ImageRenderer inside tests running on that Simulator. These checks do not establish physical-device LAN acceptance or full accessibility certification. No private reference images, credentials, production signing material or real user content are included.
