# Paired iOS upstream comparison

> English | [简体中文](README.zh-Hans.md)

This fork-only external harness captures the real application on one existing iPhone 17 Pro Simulator (iOS 26.5, Xcode 26.6). It adds XCTest source files after hashing all original iOS files. It never changes a production source file, asset, palette or accessibility identifier.

## Frozen sources

| Role | Repository | Actual source |
| --- | --- | --- |
| Before | max1874/ferry | bb9542c4a40dd1cc179cfa3e979c01d271252a7e |
| After | Xalalau/ferry | b08003db61f3019f43df45032cdf825549a10b6e |

The independent visual PR source is 9a40db44071f7637cbba4bba128ca1de607f0b1c. Earlier refinement captures remain historical evidence; they are not the upstream Before.

Dispatch the workflow on ci/ferry-upstream-comparison-ios with comparison_role=before, then comparison_role=after. The shared concurrency group prevents overlapping iOS builds or Simulators. Use /root/novidades.sh for every Git/GitHub operation; the runner itself uses actions/checkout with persistent credentials disabled.

## Scenes

The harness requests the same 25 actual scenes in Light and Dark from each source, targeting 50 app PNGs for complete coverage. Actual counts and any missing scenes remain explicit in each run receipt:

- timeline; focused composer; queued file; sent file card
- main navigation top and lower section; native overflow menu; selected message; message context menu; type filter menu
- text editor; Add timeline dialog; Search; Favorites; Tags; Add tag dialog
- Devices; Change server; image viewer; Export chat
- Settings appearance, local profile, timeline content, timeline features, and writing/sending

Names contain the source role for transport, for example before-dark-timeline. Publication may remove only the role prefix to produce equal basenames across Before and After. Original attachment names and source/run/hash receipts must be preserved. Images are never resized, recolored or synthesized for the comparison.

Unavailable optional Settings/Favorites controls are recorded as unavailable. No substitute image is created, and missing requested PNGs make the transport coverage incomplete. UI action failures preserve existing attachments and remain failures.

## Native checks

Before builds unchanged upstream and runs one paired capture journey. It checks the upstream compact title and menu brand, preserves draft/queue behavior, samples the transparent editor appearance and records native Send pixels. It does not inject FerryTheme tests or impose the refined Send palette.

After runs six methods: the two production FerryThemeTests, the production TagPills rendering probe, the extended paired Light/Dark journey, System/override persistence, and Increase Contrast. The paired journey requires the compact timeline header to omit FerryDrop and the open main menu to contain FerryDrop, with both menu controls still hittable.

Both phases retain same-screenshot editor/Send frame receipts. After also enforces the established broad Send brightness ranges. These measurements test appearance, not contrast compliance. Final acceptance still requires manual review of the actual native PNGs, including focused keyboard and focus outline.

The two After tag atlases are ImageRenderer output from production TagPills inside native unit tests; they are separate from the 50 app screenshots.

## Evidence

The exporter keeps only a fixed PNG/JSON allowlist, original-source SHA-256 manifest, XCTest summaries/counts, action/appearance/branding receipts and coverage. It verifies PNG CRCs, payload hashes and the bounded ZIP before normal artifact upload and a chunked job-log recovery copy. No signing keys, tokens, raw logs or private configuration enter this artifact.

Transport bounds: 24 MiB ZIP, 80 MiB expanded, 2048-byte encoded parts. Local verification selects FERRY_COMPARISON_ROLE=before or after. The bundle's complete flag means its explicit native gates and requested attachments passed; it does not replace visual review or physical-device testing.

## Retained upstream attempt

Run 48815528503 built upstream bb9542c and preserved 46 real app PNGs, four branding receipts and four composer appearance receipts. Its paired journey failed only later in the system Files picker because the old fallback required Browse after a single two-second absence of the file cell. The picker state was not retained, so its exact initial route remains unknown. Its overall failure is preserved; the 46 earlier captures may be verified and reused individually. Queue and sent file-card comparisons have no Before image from that run.

The final After keeps the same twenty-second navigation limit, re-evaluates the actual file cell or visible Browse button, and records a picker PNG and accessibility-tree JSON before asserting that route. Those diagnostic attachments stay in the workflow artifact, outside the app comparison gallery, just like the two technical tag atlases. Selecting the real file, native queue/send behavior, six composer guards, four brand guards and all six acceptance methods remain required.
