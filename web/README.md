# Web result actions: screenshot gallery

English | [简体中文](README.zh-Hans.md)

**80 real browser screenshots** cover Favorites, Search, tag filtering and message-type filtering in Light and Dark, on desktop and at a 320 px mobile width. Click an image to inspect its original resolution.

## Comparison baseline

| Version | Source | Contents |
| --- | --- | --- |
| Before | [max1874/ferry@b0d88ff](https://github.com/max1874/ferry/commit/b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd) | Upstream main baseline; 16 list screenshots. |
| After | [Xalalau/ferry@cc0e46a](https://github.com/Xalalau/ferry/commit/cc0e46a4b9b5a684e216f0a7d052884c49e54aec) | Feature branch; 16 lists, 16 context menus, 16 selections and 16 selected-action menus. |

List comparisons pair the same view, theme, viewport and fixture data. The new action states appear separately as After-only evidence.

## Capture method and checks

- Each source version is compiled and served by its own packaged Ferry binary. Isolated data is created through the actual API. Chromium captures the rendered pages directly; the images are not composed, redrawn or retouched.
- The fixture contains a two-file group and two text messages from different devices, all tagged Crossing and favorited. Another 55 newer messages place these four originals outside the loaded chat history page.
- Desktop context menus are opened with the secondary mouse button. Mobile Web uses Shift+F10 to invoke the context menu, followed by real touch interactions with selection controls and selected-action menus.
- The capture checks that the selection toolbar and popup fit the viewport, the page has no horizontal overflow, two originals are selected, and the composer draft remains intact after selection.
- Thirty-two grouped-file states include geometry checks for visible tags, device icon, time, checkbox and count: each field remains inside the header and does not overlap another field. The header wraps naturally at 320 px and remains on one line on desktop. Tag/type filters retain their individual result rows.
- All four capture fixtures were closed, with no recorded browser errors or external link-preview requests. Mobile images show the Web client in Chromium; native Android/iOS evidence is provided separately.

Reproducible script: [capture-result-actions.cjs](https://github.com/Xalalau/ferry/blob/cc0e46a4b9b5a684e216f0a7d052884c49e54aec/scripts/capture-result-actions.cjs). Full source identity, PNG hashes, capture-script hashes, fixture originals and geometry are recorded in [manifest.json](manifest.json).

| Web assets SHA-256 | Value |
| --- | --- |
| Before | `e01f264d78c6fbd3586acd74988db3e213c06b4456a48366c6fbb8559e52cbf3` |
| After | `a7699d8639cee0f94a56fdb6d8ab08ceee50a87baa347f8f25d01efc6ae773bb` |

The asset digest sorts files by path and hashes the concatenation of each path, NUL, file SHA-256 and newline. Time labels come from the real running environment and therefore differ between capture runs.

## Favorites

### Lists: Before / After

| Viewport and theme | Before — upstream | After — feature |
| --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Before — Favorites — Desktop 1280 × 900 · Light](before/desktop-light-favorites-list.png)](before/desktop-light-favorites-list.png) | [![After — Favorites — Desktop 1280 × 900 · Light](after/desktop-light-favorites-list.png)](after/desktop-light-favorites-list.png) |
| Desktop 1280 × 900 · Dark | [![Before — Favorites — Desktop 1280 × 900 · Dark](before/desktop-dark-favorites-list.png)](before/desktop-dark-favorites-list.png) | [![After — Favorites — Desktop 1280 × 900 · Dark](after/desktop-dark-favorites-list.png)](after/desktop-dark-favorites-list.png) |
| Mobile Web 320 × 780 · Light | [![Before — Favorites — Mobile Web 320 × 780 · Light](before/mobile-light-favorites-list.png)](before/mobile-light-favorites-list.png) | [![After — Favorites — Mobile Web 320 × 780 · Light](after/mobile-light-favorites-list.png)](after/mobile-light-favorites-list.png) |
| Mobile Web 320 × 780 · Dark | [![Before — Favorites — Mobile Web 320 × 780 · Dark](before/mobile-dark-favorites-list.png)](before/mobile-dark-favorites-list.png) | [![After — Favorites — Mobile Web 320 × 780 · Dark](after/mobile-dark-favorites-list.png)](after/mobile-dark-favorites-list.png) |

### New actions: After only

| Viewport and theme | Context menu | Selection | Selected actions |
| --- | --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Favorites — Context menu — Desktop 1280 × 900 · Light](after/desktop-light-favorites-context-menu.png)](after/desktop-light-favorites-context-menu.png) | [![Favorites — Selection — Desktop 1280 × 900 · Light](after/desktop-light-favorites-selection.png)](after/desktop-light-favorites-selection.png) | [![Favorites — Selected actions — Desktop 1280 × 900 · Light](after/desktop-light-favorites-selection-actions.png)](after/desktop-light-favorites-selection-actions.png) |
| Desktop 1280 × 900 · Dark | [![Favorites — Context menu — Desktop 1280 × 900 · Dark](after/desktop-dark-favorites-context-menu.png)](after/desktop-dark-favorites-context-menu.png) | [![Favorites — Selection — Desktop 1280 × 900 · Dark](after/desktop-dark-favorites-selection.png)](after/desktop-dark-favorites-selection.png) | [![Favorites — Selected actions — Desktop 1280 × 900 · Dark](after/desktop-dark-favorites-selection-actions.png)](after/desktop-dark-favorites-selection-actions.png) |
| Mobile Web 320 × 780 · Light | [![Favorites — Context menu — Mobile Web 320 × 780 · Light](after/mobile-light-favorites-context-menu.png)](after/mobile-light-favorites-context-menu.png) | [![Favorites — Selection — Mobile Web 320 × 780 · Light](after/mobile-light-favorites-selection.png)](after/mobile-light-favorites-selection.png) | [![Favorites — Selected actions — Mobile Web 320 × 780 · Light](after/mobile-light-favorites-selection-actions.png)](after/mobile-light-favorites-selection-actions.png) |
| Mobile Web 320 × 780 · Dark | [![Favorites — Context menu — Mobile Web 320 × 780 · Dark](after/mobile-dark-favorites-context-menu.png)](after/mobile-dark-favorites-context-menu.png) | [![Favorites — Selection — Mobile Web 320 × 780 · Dark](after/mobile-dark-favorites-selection.png)](after/mobile-dark-favorites-selection.png) | [![Favorites — Selected actions — Mobile Web 320 × 780 · Dark](after/mobile-dark-favorites-selection-actions.png)](after/mobile-dark-favorites-selection-actions.png) |

## Search

### Lists: Before / After

| Viewport and theme | Before — upstream | After — feature |
| --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Before — Search — Desktop 1280 × 900 · Light](before/desktop-light-search-list.png)](before/desktop-light-search-list.png) | [![After — Search — Desktop 1280 × 900 · Light](after/desktop-light-search-list.png)](after/desktop-light-search-list.png) |
| Desktop 1280 × 900 · Dark | [![Before — Search — Desktop 1280 × 900 · Dark](before/desktop-dark-search-list.png)](before/desktop-dark-search-list.png) | [![After — Search — Desktop 1280 × 900 · Dark](after/desktop-dark-search-list.png)](after/desktop-dark-search-list.png) |
| Mobile Web 320 × 780 · Light | [![Before — Search — Mobile Web 320 × 780 · Light](before/mobile-light-search-list.png)](before/mobile-light-search-list.png) | [![After — Search — Mobile Web 320 × 780 · Light](after/mobile-light-search-list.png)](after/mobile-light-search-list.png) |
| Mobile Web 320 × 780 · Dark | [![Before — Search — Mobile Web 320 × 780 · Dark](before/mobile-dark-search-list.png)](before/mobile-dark-search-list.png) | [![After — Search — Mobile Web 320 × 780 · Dark](after/mobile-dark-search-list.png)](after/mobile-dark-search-list.png) |

### New actions: After only

| Viewport and theme | Context menu | Selection | Selected actions |
| --- | --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Search — Context menu — Desktop 1280 × 900 · Light](after/desktop-light-search-context-menu.png)](after/desktop-light-search-context-menu.png) | [![Search — Selection — Desktop 1280 × 900 · Light](after/desktop-light-search-selection.png)](after/desktop-light-search-selection.png) | [![Search — Selected actions — Desktop 1280 × 900 · Light](after/desktop-light-search-selection-actions.png)](after/desktop-light-search-selection-actions.png) |
| Desktop 1280 × 900 · Dark | [![Search — Context menu — Desktop 1280 × 900 · Dark](after/desktop-dark-search-context-menu.png)](after/desktop-dark-search-context-menu.png) | [![Search — Selection — Desktop 1280 × 900 · Dark](after/desktop-dark-search-selection.png)](after/desktop-dark-search-selection.png) | [![Search — Selected actions — Desktop 1280 × 900 · Dark](after/desktop-dark-search-selection-actions.png)](after/desktop-dark-search-selection-actions.png) |
| Mobile Web 320 × 780 · Light | [![Search — Context menu — Mobile Web 320 × 780 · Light](after/mobile-light-search-context-menu.png)](after/mobile-light-search-context-menu.png) | [![Search — Selection — Mobile Web 320 × 780 · Light](after/mobile-light-search-selection.png)](after/mobile-light-search-selection.png) | [![Search — Selected actions — Mobile Web 320 × 780 · Light](after/mobile-light-search-selection-actions.png)](after/mobile-light-search-selection-actions.png) |
| Mobile Web 320 × 780 · Dark | [![Search — Context menu — Mobile Web 320 × 780 · Dark](after/mobile-dark-search-context-menu.png)](after/mobile-dark-search-context-menu.png) | [![Search — Selection — Mobile Web 320 × 780 · Dark](after/mobile-dark-search-selection.png)](after/mobile-dark-search-selection.png) | [![Search — Selected actions — Mobile Web 320 × 780 · Dark](after/mobile-dark-search-selection-actions.png)](after/mobile-dark-search-selection-actions.png) |

## Tag filter

### Lists: Before / After

| Viewport and theme | Before — upstream | After — feature |
| --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Before — Tag filter — Desktop 1280 × 900 · Light](before/desktop-light-tags-list.png)](before/desktop-light-tags-list.png) | [![After — Tag filter — Desktop 1280 × 900 · Light](after/desktop-light-tags-list.png)](after/desktop-light-tags-list.png) |
| Desktop 1280 × 900 · Dark | [![Before — Tag filter — Desktop 1280 × 900 · Dark](before/desktop-dark-tags-list.png)](before/desktop-dark-tags-list.png) | [![After — Tag filter — Desktop 1280 × 900 · Dark](after/desktop-dark-tags-list.png)](after/desktop-dark-tags-list.png) |
| Mobile Web 320 × 780 · Light | [![Before — Tag filter — Mobile Web 320 × 780 · Light](before/mobile-light-tags-list.png)](before/mobile-light-tags-list.png) | [![After — Tag filter — Mobile Web 320 × 780 · Light](after/mobile-light-tags-list.png)](after/mobile-light-tags-list.png) |
| Mobile Web 320 × 780 · Dark | [![Before — Tag filter — Mobile Web 320 × 780 · Dark](before/mobile-dark-tags-list.png)](before/mobile-dark-tags-list.png) | [![After — Tag filter — Mobile Web 320 × 780 · Dark](after/mobile-dark-tags-list.png)](after/mobile-dark-tags-list.png) |

### New actions: After only

| Viewport and theme | Context menu | Selection | Selected actions |
| --- | --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Tag filter — Context menu — Desktop 1280 × 900 · Light](after/desktop-light-tags-context-menu.png)](after/desktop-light-tags-context-menu.png) | [![Tag filter — Selection — Desktop 1280 × 900 · Light](after/desktop-light-tags-selection.png)](after/desktop-light-tags-selection.png) | [![Tag filter — Selected actions — Desktop 1280 × 900 · Light](after/desktop-light-tags-selection-actions.png)](after/desktop-light-tags-selection-actions.png) |
| Desktop 1280 × 900 · Dark | [![Tag filter — Context menu — Desktop 1280 × 900 · Dark](after/desktop-dark-tags-context-menu.png)](after/desktop-dark-tags-context-menu.png) | [![Tag filter — Selection — Desktop 1280 × 900 · Dark](after/desktop-dark-tags-selection.png)](after/desktop-dark-tags-selection.png) | [![Tag filter — Selected actions — Desktop 1280 × 900 · Dark](after/desktop-dark-tags-selection-actions.png)](after/desktop-dark-tags-selection-actions.png) |
| Mobile Web 320 × 780 · Light | [![Tag filter — Context menu — Mobile Web 320 × 780 · Light](after/mobile-light-tags-context-menu.png)](after/mobile-light-tags-context-menu.png) | [![Tag filter — Selection — Mobile Web 320 × 780 · Light](after/mobile-light-tags-selection.png)](after/mobile-light-tags-selection.png) | [![Tag filter — Selected actions — Mobile Web 320 × 780 · Light](after/mobile-light-tags-selection-actions.png)](after/mobile-light-tags-selection-actions.png) |
| Mobile Web 320 × 780 · Dark | [![Tag filter — Context menu — Mobile Web 320 × 780 · Dark](after/mobile-dark-tags-context-menu.png)](after/mobile-dark-tags-context-menu.png) | [![Tag filter — Selection — Mobile Web 320 × 780 · Dark](after/mobile-dark-tags-selection.png)](after/mobile-dark-tags-selection.png) | [![Tag filter — Selected actions — Mobile Web 320 × 780 · Dark](after/mobile-dark-tags-selection-actions.png)](after/mobile-dark-tags-selection-actions.png) |

## Message-type filter

### Lists: Before / After

| Viewport and theme | Before — upstream | After — feature |
| --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Before — Message-type filter — Desktop 1280 × 900 · Light](before/desktop-light-types-list.png)](before/desktop-light-types-list.png) | [![After — Message-type filter — Desktop 1280 × 900 · Light](after/desktop-light-types-list.png)](after/desktop-light-types-list.png) |
| Desktop 1280 × 900 · Dark | [![Before — Message-type filter — Desktop 1280 × 900 · Dark](before/desktop-dark-types-list.png)](before/desktop-dark-types-list.png) | [![After — Message-type filter — Desktop 1280 × 900 · Dark](after/desktop-dark-types-list.png)](after/desktop-dark-types-list.png) |
| Mobile Web 320 × 780 · Light | [![Before — Message-type filter — Mobile Web 320 × 780 · Light](before/mobile-light-types-list.png)](before/mobile-light-types-list.png) | [![After — Message-type filter — Mobile Web 320 × 780 · Light](after/mobile-light-types-list.png)](after/mobile-light-types-list.png) |
| Mobile Web 320 × 780 · Dark | [![Before — Message-type filter — Mobile Web 320 × 780 · Dark](before/mobile-dark-types-list.png)](before/mobile-dark-types-list.png) | [![After — Message-type filter — Mobile Web 320 × 780 · Dark](after/mobile-dark-types-list.png)](after/mobile-dark-types-list.png) |

### New actions: After only

| Viewport and theme | Context menu | Selection | Selected actions |
| --- | --- | --- | --- |
| Desktop 1280 × 900 · Light | [![Message-type filter — Context menu — Desktop 1280 × 900 · Light](after/desktop-light-types-context-menu.png)](after/desktop-light-types-context-menu.png) | [![Message-type filter — Selection — Desktop 1280 × 900 · Light](after/desktop-light-types-selection.png)](after/desktop-light-types-selection.png) | [![Message-type filter — Selected actions — Desktop 1280 × 900 · Light](after/desktop-light-types-selection-actions.png)](after/desktop-light-types-selection-actions.png) |
| Desktop 1280 × 900 · Dark | [![Message-type filter — Context menu — Desktop 1280 × 900 · Dark](after/desktop-dark-types-context-menu.png)](after/desktop-dark-types-context-menu.png) | [![Message-type filter — Selection — Desktop 1280 × 900 · Dark](after/desktop-dark-types-selection.png)](after/desktop-dark-types-selection.png) | [![Message-type filter — Selected actions — Desktop 1280 × 900 · Dark](after/desktop-dark-types-selection-actions.png)](after/desktop-dark-types-selection-actions.png) |
| Mobile Web 320 × 780 · Light | [![Message-type filter — Context menu — Mobile Web 320 × 780 · Light](after/mobile-light-types-context-menu.png)](after/mobile-light-types-context-menu.png) | [![Message-type filter — Selection — Mobile Web 320 × 780 · Light](after/mobile-light-types-selection.png)](after/mobile-light-types-selection.png) | [![Message-type filter — Selected actions — Mobile Web 320 × 780 · Light](after/mobile-light-types-selection-actions.png)](after/mobile-light-types-selection-actions.png) |
| Mobile Web 320 × 780 · Dark | [![Message-type filter — Context menu — Mobile Web 320 × 780 · Dark](after/mobile-dark-types-context-menu.png)](after/mobile-dark-types-context-menu.png) | [![Message-type filter — Selection — Mobile Web 320 × 780 · Dark](after/mobile-dark-types-selection.png)](after/mobile-dark-types-selection.png) | [![Message-type filter — Selected actions — Mobile Web 320 × 780 · Dark](after/mobile-dark-types-selection-actions.png)](after/mobile-dark-types-selection-actions.png) |
