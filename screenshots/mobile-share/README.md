# Share to FerryDrop on Android

[简体中文](README.zh-Hans.md)

The system share menu opens an independent review. The sender supplied a synthetic receipt and photo. The user must select a destination before Send becomes available.

| Choose a timeline | Review in Light | Review in Dark |
| --- | --- | --- |
| ![No selected destination](compose/share-choose-light.png) | ![Receipts selected, Send enabled](compose/share-review-light.png) | ![The same selection in Dark](compose/share-review-dark.png) |

These 360 × 720 mdpi images show the production Compose screen in Robolectric Native Graphics on API 36. This is a new entry point, so the columns show states of the same change. The renderer does not exercise another app or a physical device.

Android source is [955a2258](https://github.com/Xalalau/ferry/commit/955a2258a64f2e4b94f5fb23e4b2c23fc583d3a7), tree `34c75654800440e2d6269ce639050da71af81c50`. [Focused JUnit results](tests/) come from the full suite in sandboxd. All 432 tests in 59 suites passed without skips. Debug lint reported 44 warnings, 2 hints and no errors. Capture is opt-in and ran separately on the same Android sources.

```sh
cd android
./gradlew :app:testDebugUnitTest :app:lintDebug :app:assembleDebug
FERRY_SCREENSHOTS=/tmp/share-final ./gradlew :app:testDebugUnitTest --tests '*ShareScreenTest' --tests '*IncomingShareTest' --tests '*ShareViewModelTest'
```
