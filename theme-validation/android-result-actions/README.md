# Android result actions review

[简体中文](README.zh-Hans.md)

This manual-only CI branch validates an exact published Android candidate against upstream `b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd`. It never deploys, publishes a Release APK, or changes product source during validation.

The candidate runs all Android unit and native Compose UI tests, lint and the Debug build. The baseline runs nine shared result-action fixture methods. The shared fixture is added only to the baseline test directory; its bytes must equal the fixture already committed in the candidate. Production and Gradle inputs are hashed before and after execution.

The fixture opens Favorites, Search, tag results and type results using the production FerryApp and synthetic data. Each context is reviewed in Light and Dark. Secondary mouse input and a touch hold open the actual message context modifier. Opening a menu must preserve the result list, original IDs, draft and selection state. Candidate assertions additionally check menu ordering, contextual preselection, header selection, checkboxes and selected actions.

Expected evidence is 16 upstream Before PNGs (list and message menu) and 32 candidate After PNGs (the same two scenes plus selection and selection actions): 16 matching pairs and 16 After-only frames. Existing tests may generate other screenshots; this task's collector includes only its explicitly named result-action scenes. Missing or failed scenes are not renamed, replaced or counted as passed.

The renderer is Robolectric 4.18.1, Android SDK 36 and Native Graphics, rendering real production Compose views at 360 × 1000 dp, mdpi. Popup and Search-dialog captures use their real window bounds. These are native component renders, not physical-device acceptance. Visual inspection remains a separate gate after CI.

`source-inputs.json`, `manifest.json`, `validation.json` and `SHA256SUMS` identify exact sources, workflow and run, file dimensions and hashes, executed tests, skips, lint findings and actual step outcomes. Original PNG bytes are copied unchanged. Evidence is uploaded even after failure; a failed run must not be described as passed. No Release signing credentials are used.
