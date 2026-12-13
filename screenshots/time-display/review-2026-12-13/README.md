# Local time display review — 2026-12-13

English | [简体中文](README.zh-Hans.md)

Current evidence for [PR #111](https://github.com/max1874/ferry/pull/111) after [Max's scope review](https://github.com/max1874/ferry/pull/111#issuecomment-7665543650): timestamps remain in UTC, the server display default is removed, and each browser or native installation can optionally override its own OS display zone. The local override starts off.

## Source and evidence boundary

- PR source and clean Web capture binary: [60777d419b9fffd035dcbcda6d503051b9c8f6e6](https://github.com/Xalalau/ferry/commit/60777d419b9fffd035dcbcda6d503051b9c8f6e6).
- Fork main integration: [d1212afa340fb9363f3edbf457d33d6cfcdaafe0](https://github.com/Xalalau/ferry/commit/d1212afa340fb9363f3edbf457d33d6cfcdaafe0). Android tests, lint, APK and captures use this integration's `android` tree, `11abf7196b5833bc9d662f71b20ed29f6ab04ff7`. It retains the fork's existing composer improvements; the PR's time-zone implementation and focused tests are unchanged.
- Web renderer: **Playwright 1.65.2 with Chromium 158.0.8127.107** (`/usr/bin/chromium`, Alpine Linux), connected to a real locally built Ferry server. The synthetic browser fixture uses `en-GB` and OS zone `America/Sao_Paulo`. Both final server binaries report `vcs.modified=false`; their full source IDs and hashes are in [binary provenance](validation/binary-provenance.json).
- Android renderer: **Robolectric 4.18.1 Native Graphics, Android SDK 36**, rendering production Compose UI with synthetic content and transport. These are screen/component captures in Linux, not a physical-device or LAN acceptance run.
- The **22 original PNGs** below comprise **12 Web** and **10 Android** captures. They are current demonstrations, not upstream Before/After pairs. PNG bytes are unchanged. [Manifest](manifest.json) · [SHA-256 checksums](SHA256SUMS) · [Validation receipt](validation-receipt.json).

The server-default picker and time-zone Save/conflict controls are absent. Existing local Settings controls reveal **Device time zone** only when the custom choice is enabled. Turning it off resumes the OS zone while retaining the saved choice.

## Web Settings

The screenshots use Light and Dark at **1280 × 900**, **390 × 844** and **320 × 760**. Both displayed states use `America/Sao_Paulo`: one follows the OS, while the other explicitly saves that local choice. These pictures demonstrate control scope and responsive layout. Cross-zone conversion, OS changes, persistence and unchanged UTC transport are covered by the browser tests recorded below.

### Light

| Viewport | Follow the OS zone | Local override enabled |
| --- | --- | --- |
| 1280 × 900 | ![Light 1280 × 900 system default](web/light-desktop-system-default.png) | ![Light 1280 × 900 local override](web/light-desktop-device-override.png) |
| 390 × 844 | ![Light 390 × 844 system default](web/light-mobile-system-default.png) | ![Light 390 × 844 local override](web/light-mobile-device-override.png) |
| 320 × 760 | ![Light 320 × 760 system default](web/light-small-system-default.png) | ![Light 320 × 760 local override](web/light-small-device-override.png) |

### Dark

| Viewport | Follow the OS zone | Local override enabled |
| --- | --- | --- |
| 1280 × 900 | ![Dark 1280 × 900 system default](web/dark-desktop-system-default.png) | ![Dark 1280 × 900 local override](web/dark-desktop-device-override.png) |
| 390 × 844 | ![Dark 390 × 844 system default](web/dark-mobile-system-default.png) | ![Dark 390 × 844 local override](web/dark-mobile-device-override.png) |
| 320 × 760 | ![Dark 320 × 760 system default](web/dark-small-system-default.png) | ![Dark 320 × 760 local override](web/dark-small-device-override.png) |

## Android

Settings uses a **360 × 900 dp, mdpi** fixture with OS zone `America/Sao_Paulo`. The local override demonstration selects `Asia/Kathmandu`. The search dialog retains the selected São Paulo row while searching for Kathmandu; it is captured directly as a **338 × 312 px** node.

The message-row surface uses **360 × 640 dp, mdpi** and two fixed UTC instants: `2026-01-01T00:30:00Z` and `2026-03-08T07:00:00Z`. Following the fixture's UTC system displays **00:30 / 07:00**; enabling the saved `America/New_York` choice displays **19:30 / 03:00**. Assertions preserve the original UTC strings and restore the UTC display when the override is disabled.

| Current demonstration | Light | Dark |
| --- | --- | --- |
| Follow Android's OS zone | ![Android follows OS zone in Light](android/android-timezone-system-light.png) | ![Android follows OS zone in Dark](android/android-timezone-system-dark.png) |
| Local Kathmandu override | ![Android local override in Light](android/android-timezone-device-light.png) | ![Android local override in Dark](android/android-timezone-device-dark.png) |
| Searchable native chooser | ![Android chooser in Light](android/android-timezone-picker-light.png) | ![Android chooser in Dark](android/android-timezone-picker-dark.png) |
| Message rows following UTC | ![Android UTC rows in Light](android/android-timezone-timeline-utc-light.png) | ![Android UTC rows in Dark](android/android-timezone-timeline-utc-dark.png) |
| Same instants in New York | ![Android New York rows in Light](android/android-timezone-timeline-new-york-light.png) | ![Android New York rows in Dark](android/android-timezone-timeline-new-york-dark.png) |

## Validation receipts

| Check | Recorded result | Source and receipt |
| --- | --- | --- |
| Web time-display unit tests | **5 / 5 passed**, no skips | Final PR; [log](validation/web-time-display-unit.log) |
| Web mocked regression journeys | **52 / 52 passed**, no skips | PR production assets and the four exercised fixtures are identical to final PR; [log](validation/web-mocked-regressions.log) |
| Final Web capture run | **1 / 1 passed**, no skips | Clean final PR binary; [log](validation/web-final-captures.log) |
| Web time display and expiry integration | **11 / 11 passed in one final run**, no skips: 8 time-zone and 3 expiry journeys | Clean final main binary; [log](validation/main-web-time-display-and-expiry.log) |
| Android unit and Compose tests | **397 / 397 passed**, 0 failures/errors/skips; includes **21** focused time-zone tests | Main Android tree above; [receipt](validation/ferry-android-validation.json) and [build log](validation/ferry-android-final-glibc.log) |
| Android release lint and assembly | Both passed; lint has **0 errors and 43 warnings**, with no findings in `TimeDisplay.kt` or `TimeZoneSettings.kt` | Same [Android receipt](validation/ferry-android-validation.json) records warning categories and verified APK |
| Go suite | `go test -p 2 -count=1 ./...` passed with `TZ=Pacific/Kiritimati` and `GOMAXPROCS=2` | Production commit `fed13c38917d11b29fbe968b3bd40044d2a10f23`; all Go files, `go.mod` and `go.sum` are unchanged in final PR/main; [log](validation/go-tests.log) |
| Go vet | Passed, exit 0 and empty output | Final PR; [receipt](validation-receipt.json) |
| Shared theme palette | Checker passed and **1 / 1 test passed**, no skips | Final main; [log](validation/theme-palette.log) |
| Repository policy and source whitespace | Both passed, exit 0 | Final main; [policy log](validation/repository-policy.log) and [receipt](validation-receipt.json) |

The final Web integration run follows the correction of an earlier browser-test emulation ownership conflict. Its **11 / 11** count is a single clean rerun; it is not assembled from partial runs. The policy log retains an `xargs` option warning while recording successful completion.

The separately supplied Android review APK is **FerryDrop 1.0.3 (version code 5)**, **10,528,379 bytes**, SHA-256 `0db6d97de87ea1db33bfca12fd6c38633421f6f5897d87d71c8a95313aa88e7f`. It uses a temporary local review signing identity. Signature verification and 16 KiB native-library page alignment passed; certificate details and Android requirements are in the Android receipt. The APK is not stored on this evidence branch.

## iOS

The current local-only source received static review. This task runs entirely in Linux sandboxd, so a current native build, simulator test run and updated iOS screenshots have **not** been produced. Native validation remains unavailable in this environment. Earlier iOS captures and their old test totals belong to the superseded implementation and do not validate this source.

## Historical evidence

The earlier [Web](../web/README.md), [Android](../android/README.md) and [iOS](../ios/README.md) galleries preserve the superseded server-default proposal and their original source receipts. Use the current section above for this review scope. [Evidence overview](../README.md).
