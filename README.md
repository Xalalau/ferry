# Filtered message actions: review evidence

English | [简体中文](README.zh-Hans.md)

This branch contains real interface captures and public validation receipts for the result-action pull request. **Before is upstream `max1874/ferry@b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`**, the upstream main verified at the start and again before PR publication. It is not an earlier fork or design implementation.

## Available galleries

| Client | Before | After | Method | Gallery |
| --- | ---: | ---: | --- | --- |
| Web | 16 | 64 | Packaged Ferry servers in Chromium; desktop and 320 px mobile viewport | [English](web/README.md) · [简体中文](web/README.zh-Hans.md) |
| Android | 16 | 32 | Production FerryApp/Compose, Robolectric Native Graphics | [English](android/README.md) · [简体中文](android/README.zh-Hans.md) |

These **128 PNGs** cover Favorites, Search, tag filters and message-type filters in Light and Dark. Comparable browsing/menu states are paired. New selection states without an upstream equivalent are labelled After-only. iOS Simulator validation and its upstream comparison are still running; their verified captures will be added to this branch.

## Validation

- [Web and server CI](https://github.com/Xalalau/ferry/actions/runs/48929463074): 306 Web tests passed with no failures or skips; repository policy, Go race tests and vet passed.
- [Android CI](https://github.com/Xalalau/ferry/actions/runs/48933518601): 376 unit/UI tests passed with no failures, errors or skips; Debug build and lint passed with no Error/Fatal findings. The receipt records 40 warnings and 2 hints.
- [Web/server validation summary](validation/web-server/summary.json) preserves the source/workflow identities and evidence hashes.
- [Integration source comparison](validation/integration-source-equivalence.json) records the exact platform trees and unchanged fork-only Compose file. Source identity and pending validation outcomes are reported separately.

The native component renderer and mobile browser viewport do not establish physical-device or cross-device LAN acceptance. The gallery manifests identify actual captured commits; later source merges may reuse these captures only when the relevant production tree or asset hashes are identical.
