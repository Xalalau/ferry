# iOS — actions within filtered results

[简体中文](README.zh-Hans.md)

This evidence covers Favorites, Search, tag filters and message-type filters. Result menus reuse the production SwiftUI context menu and actions. **Select messages** begins selection in the current result surface; it does not jump to the chat or import hidden group members. Reply is an explicit navigation action for an individual original. Whole-send Reply remains available only on the timeline because the server resolves it against the complete send.

## Sources and coverage

| Evidence | Exact execution source | GitHub Actions run | Accepted app PNGs |
|---|---|---|---:|
| Before | `b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd` — unchanged upstream | [48938984134](https://github.com/Xalalau/ferry/actions/runs/48938984134) | 8 |
| After | `c2d3d0cfbfe1958f7372db893cdead307a046547` — iOS feature branch | [48955313475](https://github.com/Xalalau/ferry/actions/runs/48955313475) | 28 |

The combined feature commit is `b6b87774fe459ebd3de1a2c1b5fd17e8030a0dd7`. Its complete `ios/` tree is byte-identical to the executed After tree, `f5d921d68b2674f4d2d99efcce72aa349829fdae`. The fork integration candidate is `de76d32af5e707daa8d3dc535145874fa39276d1`, with the same complete iOS tree. These are separate execution and integration identities.

There are **8 matched list pairs** and **20 After-only images**. Before records the upstream list state; it does not fabricate missing pre-feature menus or selections. Each PNG is copied byte-for-byte from its XCTest attachment. The manifest records its original attachment, source SHA, workflow SHA, run, test method, SHA-256, PNG dimensions and measured window size in points. Screen pixels and logical window points are deliberately separate.

## Validation

The After run passed all **214 unit methods** and three serial native UI journeys: Light results, Dark results, and mutations/draft preservation. The Before run passed two list-capture journeys. Both were built from their pinned production source; the original source manifest remained unchanged while the external test file was injected.

The native UI journeys verify opening a context menu without selecting or navigating, selecting only its original, disabling Go to message during selection, available text/file actions, text/file Copy eligibility, cancellable Delete confirmation, and returning to the unchanged composer draft. The mutation journey checks acknowledged unfavorite and tag removal when a row leaves the results, query changes retiring selection, cancelling a local Edit without navigation, and explicit Reply preserving the draft. Model tests additionally cover chronological Copy/Forward ordering, all four source contexts, stale callbacks and confirmations, hidden chat copies, in-flight ACKs, Stop/retry, Forward preflight, reconnects and partial groups.

Long press exercises the real SwiftUI context menu on an iPhone Simulator. Native secondary-click support comes from that same component; physical mouse/trackpad hardware and physical-device acceptance were not simulated. The interface retains the current upstream native theme choices.

### Observed limitation in the preserved Reply preview

The explicit Reply checkpoint shows the correct Harbor beta original, Harbor laptop author and preserved composer draft. Its quote preview also expands into a tall empty area. This is a documented, non-blocking layout observation, not an unrestricted visual approval of that preview. `ReplyQuote.swift` and the relevant timeline composer layout are unchanged from upstream. No corresponding Before Reply render was captured, so identical upstream rendering is not claimed. The original screenshot is retained without retouching, and this delivery does not change the preserved preview layout.

## Receipts and earlier attempts

- [Combined acceptance](validation.json), [Before acceptance](before-validation.json), [After acceptance](after-validation.json).
- [Before image manifest](before-manifest.json), [After image manifest](after-manifest.json).
- [Attempt history](attempt-history.json) distinguishes the CI-only keyboard-precondition failure, the diagnostic teardown isolation compilation failure, a hidden-row selector ambiguity, the native popover cancellation selector, an observed native-menu AX activation-point failure, a diagnostic geometry-string API compilation error, an overly strict global input precondition, and deliberate cancellations after a fixture fix or superseded product source. Earlier successful unit results are not relabeled as the final run.
- `receipts/before/` and `receipts/after/` contain original functional summaries, source/integrity receipts, coverage receipts and independent visual reviews.
- 5 teardown diagnostic screenshots and their accessibility dumps remain in the original Actions artifacts. They are excluded from this application screenshot gallery.

## Matched result lists

| Scene | Upstream Before | After |
|---|---|---|
| Favorites · Dark | ![Before Favorites · Dark](before/dark-favorites-list.png) | ![After Favorites · Dark](after/dark-favorites-list.png) |
| Search · Dark | ![Before Search · Dark](before/dark-search-list.png) | ![After Search · Dark](after/dark-search-list.png) |
| Tag filter · Dark | ![Before Tag filter · Dark](before/dark-tags-list.png) | ![After Tag filter · Dark](after/dark-tags-list.png) |
| Message-type filter · Dark | ![Before Message-type filter · Dark](before/dark-types-list.png) | ![After Message-type filter · Dark](after/dark-types-list.png) |
| Favorites · Light | ![Before Favorites · Light](before/light-favorites-list.png) | ![After Favorites · Light](after/light-favorites-list.png) |
| Search · Light | ![Before Search · Light](before/light-search-list.png) | ![After Search · Light](after/light-search-list.png) |
| Tag filter · Light | ![Before Tag filter · Light](before/light-tags-list.png) | ![After Tag filter · Light](after/light-tags-list.png) |
| Message-type filter · Light | ![Before Message-type filter · Light](before/light-types-list.png) | ![After Message-type filter · Light](after/light-types-list.png) |

## New menu and selection states

| Scene | Context menu | Selection mode |
|---|---|---|
| Favorites · Light | ![Favorites · Light menu](after/light-favorites-menu.png) | ![Favorites · Light selection](after/light-favorites-selection.png) |
| Search · Light | ![Search · Light menu](after/light-search-menu.png) | ![Search · Light selection](after/light-search-selection.png) |
| Tag filter · Light | ![Tag filter · Light menu](after/light-tags-menu.png) | ![Tag filter · Light selection](after/light-tags-selection.png) |
| Message-type filter · Light | ![Message-type filter · Light menu](after/light-types-menu.png) | ![Message-type filter · Light selection](after/light-types-selection.png) |
| Favorites · Dark | ![Favorites · Dark menu](after/dark-favorites-menu.png) | ![Favorites · Dark selection](after/dark-favorites-selection.png) |
| Search · Dark | ![Search · Dark menu](after/dark-search-menu.png) | ![Search · Dark selection](after/dark-search-selection.png) |
| Tag filter · Dark | ![Tag filter · Dark menu](after/dark-tags-menu.png) | ![Tag filter · Dark selection](after/dark-tags-selection.png) |
| Message-type filter · Dark | ![Message-type filter · Dark menu](after/dark-types-menu.png) | ![Message-type filter · Dark selection](after/dark-types-selection.png) |

## Mutation and draft checkpoints

### favorites-unfavorite-receipt

![favorites-unfavorite-receipt](after/light-favorites-unfavorite-receipt.png)

### search-explicit-reply

![search-explicit-reply](after/light-search-explicit-reply.png)

### search-query-retired

![search-query-retired](after/light-search-query-retired.png)

### tags-removal-receipt

![tags-removal-receipt](after/light-tags-removal-receipt.png)
