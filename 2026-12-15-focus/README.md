# Compact composer: dismiss focus before reclaiming space

> English | [简体中文](README.zh-Hans.md)

The narrow composer reclaims its unused writing row only when it has no editing/control focus and the draft is empty after trimming whitespace and line breaks. A nonblank draft stays expanded after focus leaves. The check never rewrites the stored text.

The correction is [PR source 708a2936](https://github.com/Xalalau/ferry/commit/708a29369074420c6306f2f20499c7be6b70e739), integrated into [main cab76663](https://github.com/Xalalau/ferry/commit/cab766637b51f8f609267e81faa8e34fe1cd886d). Main contains upstream `bf7fff72874e7aac8078a123231931056b095bbc` and the complete open PR. [Source and ancestry receipt](integration.json).

## Behavior

| State at a narrow width | Writing row | Send |
| --- | --- | --- |
| Unfocused, empty or whitespace-only, no attachment | Collapsed; placeholder is exactly `Message` | Hidden; its width returns to the editor |
| Focused, including an empty draft | Expanded | Visible |
| Unfocused, nonblank draft | Expanded; draft and selection retained | Visible |
| Unfocused, blank draft with a pending attachment | May remain compact | Visible |
| Enough width for the normal inline layout | Existing inline layout | Visible as before |

Background taps dismiss actual focus. Android Back and a visible-to-hidden software-keyboard transition do so too. Web Escape leaves editing when a menu, dialog or IME does not own that key. Native navigation retires editor and control focus. Keyboard traversal and an in-progress Send remain operable.

Android also needed to prevent its default focus search from immediately selecting the native editor again after Back in keyboard mode. The dismissal briefly prefers the existing window root, then restores the normal descendant order. The [native keyboard trace](android/android-composer-empty-keyboard.json) records no focused editor/control, focus on the window root, and a one-line compact editor after Back.

## Current Light/Dark captures

These pairs show two states of the same corrected revision and viewport. They are not a before/after comparison of different text contents.

| Platform / theme | Empty and unfocused: compact space savings | Nonblank and unfocused: full writing row retained |
| --- | --- | --- |
| Web / Light / 390 × 840 | ![Empty Web Light composer collapses and returns Send width](web/composer-light-compact.png) | ![Unfocused Web Light draft remains expanded](web/composer-light-unfocused-draft.png) |
| Web / Dark / 390 × 840 | ![Empty Web Dark composer collapses and returns Send width](web/composer-dark-compact.png) | ![Unfocused Web Dark draft remains expanded](web/composer-dark-unfocused-draft.png) |
| Android / Light / 360 dp | ![Empty Android Light composer is compact](android/android-composer-compact-light.png) | ![Unfocused Android Light draft remains expanded](android/android-composer-unfocused-draft-light.png) |
| Android / Dark / 360 dp | ![Empty Android Dark composer is compact](android/android-composer-compact-dark.png) | ![Unfocused Android Dark draft remains expanded](android/android-composer-unfocused-draft-dark.png) |

The current Web measurements retain **46 px of vertical space** when the empty writing row folds and **46 px of horizontal editor width** when compact Send is hidden. Android retains **48 dp of horizontal editor width**. See [Web geometry](web/composer-space-metrics.json) and [Android measurements](android/android-composer-measurements.json). The earlier [matched upstream comparisons](../2026-12-15/README.md) retain their original source attribution; their old collapsed-nonblank behavior is superseded by this correction.

Web captures use the packaged production UI in Chromium 158.0.8127.107 with Patchright 1.64.3. Android captures use the production Compose composer and real EditText under Robolectric 4.18.1, Android SDK 36 Native Graphics, normal font scale and mdpi. Android images are component captures including the existing footer, not full device screens. The native attachment hint can still clip at narrow widths; its literal placeholder remains `Message`. All PNGs are unedited. [Image hashes and dimensions](images.json).

## Validation and limits

- **Web:** nine composer journeys passed in the rebuilt final binary; three browser draft journeys passed; ten draft unit tests and the palette unit test passed. The updated Light/Dark capture journey passed again after replacing direct blur with real background taps. Final logs: [composer](receipts/web-composer-final.log), [drafts](receipts/web-drafts-final.log), [gallery](receipts/web-gallery-final.log).
- **Android PR source:** all **19 composer tests passed, zero failures, errors or skips**, including actual native focus checks after background taps in empty/populated timelines, Back, IME visibility changes, drawer return, whitespace/nonblank drafts and keyboard control traversal. [XML](receipts/android-feature-tests.xml), [build log](receipts/android-feature-final.log).
- **Integrated main:** **411 tests passed, zero failures, errors or skips**. Release lint, APK assembly and artifact verification are recorded in the [main receipt](main/receipt.json).
- **iOS:** implementation and native regression fixtures were updated and independently reviewed. **No native iOS compilation, tests or new Simulator captures ran in Linux.**
- No physical-device installation, physical keyboard/gesture acceptance or Safari acceptance is claimed. PR and main have different full Android trees because main also contains accepted time-display changes; their exact identities are in the integration receipt.

The [first Web run](receipts/web-first-run.log) is retained as a failed intermediate run. Its IME assertion used a binary built before the final IME guard; the final binary was rebuilt. The quota fixture originally patched an isolated browser realm, so its hook was moved into the application's realm before the successful draft rerun. These failures are not counted as passes.
