# Balanced themes review images

> English | [简体中文](README.zh-Hans.md)

This is the retained first-implementation record. See the [11 December refinement](refinement-2026-12-11/README.md) for the final neutral surfaces, selected states, quieter borders and composer updates. The historical sources and outcomes below remain unchanged.

These are actual application captures from synthetic review fixtures. This asset branch is separate from the implementation branch. It contains no private reference images, credentials or real user content.

## Provenance

| Set | Before | After | Renderer |
| --- | --- | --- | --- |
| Web | Upstream `3f270fbc5bf554e11168b834762f21c0c4811419` | Independent theme branch `c8f52f90ed83ded8eb555d27de25ca4aefe44e75` | Chromium with Patchright, production embedded assets |
| Android | Upstream `3f270fbc5bf554e11168b834762f21c0c4811419` | Theme commit `6e28784cceed925f278ae09784c0ac6824c1c22b` | Robolectric 4.18.1, SDK 36 Native Graphics, production Compose |
| iOS | Upstream `3f270fbc5bf554e11168b834762f21c0c4811419` | Combined candidate `ca063fef6d2a6c9b5be8bf93788763a8c13a6a58` | iOS 26.5 Simulator, iPhone 17 Pro, Xcode 26.6; production SwiftUI |

The Web and Android source trees are identical between their recorded capture sources and independent theme head `c4a193fa12b537eca39c31f0ed99df0f9fc33cf5`. Executions keep the original source identities shown above. Web desktop captures are 1440 × 1000 and mobile captures are 390 × 844. They use the same synthetic fixture and stable Settings anchors; dates and version labels may differ between executions.

The separate `integration/` directory captures automatic individual-export thumbnails in the combined fork candidate `a7401a66b7e8192b843a83a40c2868801b95e0fb`. Those images include the cache/export work from PRs #102 and #106; they do not describe behavior introduced by the independent theme PR. The Web tree is unchanged through final combined commit `9513213cc0b590347158577c565c759022db76ab`.

That final commit normally merges upstream `6857eaedd5882ba6b7ebdd48e163848283bfe61a`, which accepted PR #104. Compared with capture candidate `ca063fef6d2a6c9b5be8bf93788763a8c13a6a58`, only two paired product-decision documentation lines changed. The complete Web, Android and iOS trees are identical; captures keep their actual execution source identities.

## Native iOS capture provenance

The six native before/after pairs cover timeline, Settings and the text editor in Light and Dark. The after images come from the combined candidate, so they also contain the separately reviewed cache, viewer, timeline, editor and export work; they are not attributed to an independent-theme-only build.

The original Light baseline images were retained from [run 48673147117](https://github.com/Xalalau/ferry/actions/runs/48673147117). The Dark baseline images originate in [run 48686787579](https://github.com/Xalalau/ferry/actions/runs/48686787579) and were recovered without another build or Simulator execution in [run 48694839959](https://github.com/Xalalau/ferry/actions/runs/48694839959). Both baseline UI journeys failed later. Reusing valid original images does not turn those journeys into passing tests.

The after images were collected by [run 48724453125](https://github.com/Xalalau/ferry/actions/runs/48724453125), workflow `e008c56e67ffeb3a6df4603306c23482f6e184c3`. [native-validation.json](native-validation.json) records the final pixel measurements, the actual transport outcome and the separation from earlier functional execution. The four Connect/Send measurements use the original PNGs and matching XCTest frame attachments. Small nearest-neighbor inspection copies are excluded from this publication; the files here are the original captures.

[manifest.json](manifest.json) records the source, renderer, byte count and SHA-256 of every image. Android native graphics captures are not emulator or physical-device screenshots, and no screenshot set establishes cross-device LAN acceptance.

Android capture/build/test evidence: https://github.com/Xalalau/ferry/actions/runs/48676189427
