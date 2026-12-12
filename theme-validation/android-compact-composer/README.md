# Android compact composer review

English | [简体中文](README.zh-Hans.md)

This external harness renders the production Compose composer and its native EditText in Robolectric Native Graphics. It uses matching synthetic drafts, widths and themes for exact upstream ce377d0795f7665b83c8f5d5a668a06484d04855 and the published candidate input. The identical capture test is installed only under src/test in both checkouts; production files remain unchanged and are hashed before and after execution.

The candidate first runs the production composer tests and external fixture, then uploads original preview frames for inspection while the complete gate runs. This preliminary artifact is not a validation result. The final candidate gate runs the full existing unit/UI suite, lint and Debug assembly. The baseline runs only the three external capture/continuity methods, not a full upstream suite. Fourteen original images per source cover narrow idle, focused, drafted, blurred, refocused and wide control states in both themes. The inactive multiline draft also has a pixel assertion that rejects adjacent-line ink below its native preview row. Each frame records actual native-editor and button geometry, focus, viewport height, native font metrics, selection, scroll position and a PNG digest. Images are unedited captures of the real composer subtree, not physical-device screenshots.

The workflow collects factual test XML, step outcomes, lint counts, source manifests and checksums even after a failure. A green run is followed by independent inspection of the original PNGs. CI helpers and images remain separate from the product PR.
