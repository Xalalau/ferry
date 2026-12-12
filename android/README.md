# Android result actions: upstream and candidate

[简体中文](README.zh-Hans.md)

The gallery contains **48 original PNGs: 16 Before + 32 After, forming 16 pairs and 16 After-only selection captures**. Before is exact upstream `b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`; After is Android candidate `108cf6ceccef83641aff1ea21788c2fab6716da0`. No old design branch or prior fork version is used as Before.

## Validation and provenance

[Run 48933518601](https://github.com/Xalalau/ferry/actions/runs/48933518601) completed successfully with workflow `a746c56a97510c49ac8921beb23c2fb415bd7b7a`. Candidate validation executed **376 Android unit/UI tests, zero failures, errors or skips**, plus `lintDebug` and `assembleDebug`. Lint reported **40 warnings, 2 hints, and zero errors/fatal findings**; exact issue summaries are preserved in the receipt. The upstream comparison executes **nine fixture methods**, all passing with zero skips; it is not a claim that the entire upstream test suite ran.

These images render the production **FerryApp and Compose components using Robolectric 4.18.1, SDK 36, Native Graphics**, at a configured **360 × 1000 dp, mdpi**. Message/selection menus are captured at their actual popup bounds; Search is captured in its real dialog window. Every PNG's dimensions are recorded separately. Synthetic content is used. This is native component rendering, not emulator or physical-device acceptance. No mockup, image recoloring, post-processing, Release APK or signing credential is included.

The same test fixture is committed in After and added only to Before's `src/test`. It injects a real secondary mouse click through the production context modifier, checks touch hold, and verifies that opening a menu preserves the list and draft without starting selection. After additionally checks menu order, context preselection, the header entry, selection checkboxes, eligible actions and chronological Copy. Production/Gradle hashes match before and after test execution. The candidate also tests a partial two-of-three file group: result group menus omit whole-send Reply, each member retains individual Reply with its draft, stale group callbacks are rejected, and Timeline group Reply is preserved.

All 48 frames were visually reviewed for the correct context, labels, selected rows, clipping and light/dark appearance. Byte-identical frames may reuse direct visual inspection from the previous attempt; the per-file review receipt records this explicitly. All published PNGs come from the successful run. The first attempt [48928450290](https://github.com/Xalalau/ferry/actions/runs/48928450290) remains recorded as failure (371 candidate tests, eight UI fixture/selector assertions failed); it is not used as a successful validation gate. The intermediate run [48929410938](https://github.com/Xalalau/ferry/actions/runs/48929410938) passed 373 tests; a later review identified the partial-group Reply gap, so its product revision is superseded by this final guard and the three added regressions.

### Receipts

- [Manifest: original files, sources, renderer, dimensions and SHA-256](manifest.json)
- [Validation summary and previous-attempt record](validation.json)
- [Unmodified CI validation receipt](ci-validation.json)
- [Immutable production and fixture source inputs](source-inputs.json)
- [Per-file visual review](visual-review.json)
- [GitHub artifact metadata](artifact.json)
- [Checksums of this public evidence subset](SHA256SUMS)

## Paired upstream comparison

| Context / scene / theme | Before · upstream | After · candidate |
|---|---|---|
| Favorites · Result list · Light | ![Before Favorites · Result list · Light](before/android-results-favorites-list-light.png) | ![After Favorites · Result list · Light](after/android-results-favorites-list-light.png) |
| Favorites · Result list · Dark | ![Before Favorites · Result list · Dark](before/android-results-favorites-list-dark.png) | ![After Favorites · Result list · Dark](after/android-results-favorites-list-dark.png) |
| Favorites · Message menu · Light | ![Before Favorites · Message menu · Light](before/android-results-favorites-message-menu-light.png) | ![After Favorites · Message menu · Light](after/android-results-favorites-message-menu-light.png) |
| Favorites · Message menu · Dark | ![Before Favorites · Message menu · Dark](before/android-results-favorites-message-menu-dark.png) | ![After Favorites · Message menu · Dark](after/android-results-favorites-message-menu-dark.png) |
| Search · Result list · Light | ![Before Search · Result list · Light](before/android-results-search-list-light.png) | ![After Search · Result list · Light](after/android-results-search-list-light.png) |
| Search · Result list · Dark | ![Before Search · Result list · Dark](before/android-results-search-list-dark.png) | ![After Search · Result list · Dark](after/android-results-search-list-dark.png) |
| Search · Message menu · Light | ![Before Search · Message menu · Light](before/android-results-search-message-menu-light.png) | ![After Search · Message menu · Light](after/android-results-search-message-menu-light.png) |
| Search · Message menu · Dark | ![Before Search · Message menu · Dark](before/android-results-search-message-menu-dark.png) | ![After Search · Message menu · Dark](after/android-results-search-message-menu-dark.png) |
| Tag filter · Result list · Light | ![Before Tag filter · Result list · Light](before/android-results-tags-list-light.png) | ![After Tag filter · Result list · Light](after/android-results-tags-list-light.png) |
| Tag filter · Result list · Dark | ![Before Tag filter · Result list · Dark](before/android-results-tags-list-dark.png) | ![After Tag filter · Result list · Dark](after/android-results-tags-list-dark.png) |
| Tag filter · Message menu · Light | ![Before Tag filter · Message menu · Light](before/android-results-tags-message-menu-light.png) | ![After Tag filter · Message menu · Light](after/android-results-tags-message-menu-light.png) |
| Tag filter · Message menu · Dark | ![Before Tag filter · Message menu · Dark](before/android-results-tags-message-menu-dark.png) | ![After Tag filter · Message menu · Dark](after/android-results-tags-message-menu-dark.png) |
| Type filter · Result list · Light | ![Before Type filter · Result list · Light](before/android-results-types-list-light.png) | ![After Type filter · Result list · Light](after/android-results-types-list-light.png) |
| Type filter · Result list · Dark | ![Before Type filter · Result list · Dark](before/android-results-types-list-dark.png) | ![After Type filter · Result list · Dark](after/android-results-types-list-dark.png) |
| Type filter · Message menu · Light | ![Before Type filter · Message menu · Light](before/android-results-types-message-menu-light.png) | ![After Type filter · Message menu · Light](after/android-results-types-message-menu-light.png) |
| Type filter · Message menu · Dark | ![Before Type filter · Message menu · Dark](before/android-results-types-message-menu-dark.png) | ![After Type filter · Message menu · Dark](after/android-results-types-message-menu-dark.png) |

## After-only selection evidence

Upstream has no equivalent selection state inside these result lists. These 16 frames are additional evidence, not extra comparison pairs.

| Context / scene | Light | Dark |
|---|---|---|
| Favorites · Selected rows | ![Favorites · Selected rows Light](after/android-results-favorites-selection-light.png) | ![Favorites · Selected rows Dark](after/android-results-favorites-selection-dark.png) |
| Favorites · Selection actions | ![Favorites · Selection actions Light](after/android-results-favorites-selection-actions-light.png) | ![Favorites · Selection actions Dark](after/android-results-favorites-selection-actions-dark.png) |
| Search · Selected rows | ![Search · Selected rows Light](after/android-results-search-selection-light.png) | ![Search · Selected rows Dark](after/android-results-search-selection-dark.png) |
| Search · Selection actions | ![Search · Selection actions Light](after/android-results-search-selection-actions-light.png) | ![Search · Selection actions Dark](after/android-results-search-selection-actions-dark.png) |
| Tag filter · Selected rows | ![Tag filter · Selected rows Light](after/android-results-tags-selection-light.png) | ![Tag filter · Selected rows Dark](after/android-results-tags-selection-dark.png) |
| Tag filter · Selection actions | ![Tag filter · Selection actions Light](after/android-results-tags-selection-actions-light.png) | ![Tag filter · Selection actions Dark](after/android-results-tags-selection-actions-dark.png) |
| Type filter · Selected rows | ![Type filter · Selected rows Light](after/android-results-types-selection-light.png) | ![Type filter · Selected rows Dark](after/android-results-types-selection-dark.png) |
| Type filter · Selection actions | ![Type filter · Selection actions Light](after/android-results-types-selection-actions-light.png) | ![Type filter · Selection actions Dark](after/android-results-types-selection-actions-dark.png) |
