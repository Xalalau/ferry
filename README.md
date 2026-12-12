# Compact composer — upstream comparison

Before is the actual upstream main at [ce377d0](https://github.com/max1874/ferry/commit/ce377d0795f7665b83c8f5d5a668a06484d04855). After is the new compact-composer implementation. Images are unedited captures of the production UI.

## Web evidence

[All 32 Web screenshots](web/README.md) cover light and dark themes at 390 and 1280 CSS pixels: empty and multiline draft, focused and resting.

The Web After binary is built from [96a9851](https://github.com/Xalalau/ferry/commit/96a9851f4b159e5ca2e718c214f866875dbd1f61), assets tree <code>609c1bff514072bcd85f4b860456f34a0f7dba8d</code>. Both roles were built from clean worktrees. Binary and image SHA-256 values, source commits, frames and measured styles are included in the manifests and receipts.

The comparison checks existing colors, borders, corners, typography, padding and control styles. The wide composer and every focused writing state have identical measured editor, control and composer rectangles before and after. Only the resting narrow row folds.

| Web scenario, both themes | Upstream height | After height |
| --- | ---: | ---: |
| Narrow, empty, resting | 106 px | 60 px |
| Narrow, empty, focused | 106 px | 106 px |
| Narrow, three-line draft, resting | 149 px | 60 px |
| Narrow, three-line draft, focused | 149 px | 149 px |
| Wide, empty | 60 px | 60 px |
| Wide, three-line draft | 104 px | 104 px |

The renderer is the packaged Ferry Web UI in Chromium on Linux, with a mobile-sized viewport for narrow captures. These are browser screenshots, not Android or iOS screenshots. Native evidence will be added after its platform gates and visual review.

## Reproduction and attribution

- [Web source/build receipts](receipts/web)
- [Image, frame and style comparison](web/comparison.json)
- [Capture and verification scripts used in Sandboxd](tools)
- [Full Web/server CI](https://github.com/Xalalau/ferry/actions/runs/48980776210) — in progress at this evidence checkpoint

The scripts retain the sandbox paths used for the captures. No production source was patched at runtime and no image was synthesized or retouched. Fixture messages are test-only messages in an isolated local server.

## Review observations

Pointer activation in the center, keyboard Tab, resize, draft selection and IME continuity are covered. A separate Chromium touch probe found native touch adjustment can choose the neighboring expiry picker when tapping only 2 px inside the narrow field's upper-left corner. The same result occurs without the preview mask; center and edge-center taps activate the editor. The editor's DOM hit rectangle is unchanged.
