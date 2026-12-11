# Balanced themes review images

> English | [简体中文](README.zh-Hans.md)

These are actual application captures from synthetic review fixtures. This asset branch is separate from the implementation branch. It contains no private reference images, credentials or real user content.

## Provenance

| Set | Before | After | Renderer |
| --- | --- | --- | --- |
| Web | Upstream `3f270fbc5bf554e11168b834762f21c0c4811419` | Independent theme branch `c8f52f90ed83ded8eb555d27de25ca4aefe44e75` | Chromium with Patchright, production embedded assets |
| Android | Upstream `3f270fbc5bf554e11168b834762f21c0c4811419` | Theme commit `6e28784cceed925f278ae09784c0ac6824c1c22b` | Robolectric 4.18.1, SDK 36 Native Graphics, production Compose |

The Android source tree is identical between its captured theme commit and the independent theme branch head. Web desktop captures are 1440 × 1000 and mobile captures are 390 × 844. They use the same synthetic fixture and stable Settings anchors; dates and version labels may differ between executions.

The separate `integration/` directory captures automatic individual-export thumbnails in the combined fork candidate `a7401a66b7e8192b843a83a40c2868801b95e0fb`. Those images include the cache/export work from PRs #102 and #106; they do not describe behavior introduced by the independent theme PR.

[manifest.json](manifest.json) records the source, renderer, byte count and SHA-256 of every image. Android native graphics captures are not emulator or physical-device screenshots, and no screenshot set establishes cross-device LAN acceptance.

Android capture/build/test evidence: https://github.com/Xalalau/ferry/actions/runs/48676189427
