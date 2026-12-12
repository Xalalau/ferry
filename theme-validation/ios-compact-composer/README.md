# iOS compact composer evidence helper

[简体中文](README.zh-Hans.md)

This fork-only helper builds the pinned production app and adds an external XCTest journey to its synchronized UI-test target. It never edits production sources. Keep it outside the product PR.

## Frozen sources and environment

- Before: unchanged `max1874/ferry` commit `ce377d0795f7665b83c8f5d5a668a06484d04855`.
- After: `Xalalau/ferry` commit `1304fa436644e20849ca13c8530a6db5f860456f`.
- Runner: `macos-26-intel`, Xcode 26.6, one existing iPhone 17 Pro Simulator on iOS 26.5, Dynamic Type Large, standard contrast, English locale.
- Each hosted machine runs one native build/test invocation and one Simulator at a time. The workflow concurrency group is `ferry-ios-theme-validation-${{ inputs.comparison_role }}`, with cancellation disabled. Before and After can run on separate GitHub-hosted machines; tests, appearances and native commands remain serial within each machine. No clean build command or DerivedData directory ending in `.noindex` is used.

`pins.json` and the workflow pin the same exact commits. `run.sh` records every original iOS source hash before adding `CompactComposerScreenshots.swift`, then checks the hashes after execution. The app talks to its own Go server on loopback using disposable synthetic messages. The helper native-typechecks before it boots the Simulator or builds the server.

## Journey and evidence

Run Light and Dark separately and serially. Each journey captures seven authentic `XCUIScreen.main.screenshot()` PNGs and matching measured-frame receipts:

1. Narrow, empty, idle.
2. Narrow, empty, focused.
3. Narrow, three-line draft, focused.
4. Narrow, the same draft, idle.
5. Narrow, the same draft, focused again.
6. Wide landscape, the same draft, focused.
7. Wide landscape, the same draft, idle.

Before remains stacked at narrow widths. After becomes one control row while idle, then restores the existing stacked writing area on focus. Both sources stay inline at wide widths. Assertions check the actual native editor/control rectangles, keyboard state, 44-point button targets, absence of editor/control overlap, and exact draft continuity across blur, refocus and rotation. The ordinary native XCTest tap may reveal an offscreen control before activation; an arbitrary coordinate tap is never substituted.

The complete 216-method After unit suite, including compact layout boundary regressions, already passed on the identical product commit `1304fa436644e20849ca13c8530a6db5f860456f` in run [48986049794](https://github.com/Xalalau/ferry/actions/runs/48986049794). This capture-only retry reuses that separately recorded unit validation; it does not rerun or relabel those tests. Both current roles build the production source and execute the capture journey; no claim is made that the After unit suite ran on Before. Every selected UI method must pass without skipped tests. The appearance selector can rerun only a missing theme while retaining an independently verified passing theme from an earlier execution; the failed overall execution is never relabeled as fully passing. The two teardown images are diagnostics, excluded from the 14 comparison PNGs per source.

## Running and recovering

Dispatch `.github/workflows/ci.yml` on this helper branch with `comparison_role=before` or `after` and `appearance=both`, `light` or `dark`, using the configured `novidades.sh raposa workflow run` wrapper. Dispatches serialize within each comparison role. Distinct roles may use independent hosted machines; they never add a second Simulator or concurrent xcodebuild to one machine. The workflow exports an allowlisted PNG/JSON artifact and a bounded verified recovery stream in its own job log. Do not print or return the recovery payload through MCP.

`visual_evidence_transport.py` checks the source pins, original-source integrity, test summaries/counts, PNG dimensions/CRC, per-file hashes, measured frame receipts and the whole recovery ZIP. Each exported attachment retains its exact XCTest origin and bytes. Never present an incomplete bundle as passing evidence. Keep the run URL, workflow commit, source commit and `file-manifest.json` with published evidence.

These captures validate the production app on a Simulator. They do not certify physical devices, external keyboards, pointer behavior or every accessibility configuration. Narrow fallback and wide-layout equivalence have focused unit coverage; the screenshot journey uses the stated default text size.

## Infrastructure retry record

Run `48979504514` passed native helper typechecking and Simulator startup, then failed downloading Go modules from `proxy.golang.org` with TCP timeouts before any product build or UI test. Run `48979510881` was canceled during Go setup, before native preparation or any product build. The helper now builds the local fixture before Simulator startup and uses `GOPROXY=https://proxy.golang.org|direct` so a proxy transport failure can fall back to the module source; module checksums remain enforced. Production source pins are unchanged. These attempts are not passing product evidence.

Run `48981057924` passed the native build and all 216 unit methods and captured 12/14 scenes. Its final landscape blur searched for a lazy message row that was outside the small keyboard-reduced viewport. The helper now returns to portrait for the ordinary timeline dismissal, then rotates back for the final wide-idle screenshot; selectors and assertions remain strict. The partial captures also exposed text from the next line inside the compact editor's vertical padding. Product commit `1304fa436644e20849ca13c8530a6db5f860456f` clips only that idle narrow paint viewport without changing the native text layout or draft. The partial attempt is diagnostic evidence, not final acceptance.

Run `48986049794` passed all 216 unit methods, both native UI journeys and source integrity. Its portrait captures verify the compact paint correction, but `XCUIApplication.screenshot()` cropped the landscape buffer before respecting its orientation, producing partially black, truncated images. This helper now captures the full native screen with `XCUIScreen.main.screenshot()` and asserts that its displayed aspect ratio matches the actual app window. The production source stays unchanged. Repeat both capture roles with this same method; preserve the previous unit receipt separately and exclude the defective landscape images from the comparison gallery.

Run `48989772024` built unchanged upstream and passed all seven Light scenes, including complete, correctly oriented landscape captures. Dark stopped at the native connection screen with the exact error “The request timed out.” before any composer assertion. Its passing Light gate and original PNGs are retained with per-theme provenance, while the overall run stays recorded as failed. Rerun only the missing Before Dark theme, then capture both After themes.

The helper now waits for the actual native connection result and permits at most one additional ordinary Connect tap only for that exact timeout message. It records `connection_timeout_retries` in scene coverage and teardown diagnostics; any other connection error fails, and no composer assertion or capture is retried. Both source pins, native selectors, geometry checks and the full-screen screenshot method stay the same. The machine-readable capture receipt records selected appearances and references the separately reused 216-method unit run rather than claiming those methods executed again.

Run `48996129684` was canceled while still pending, before any native job started. Its replacement uses an independent hosted After machine alongside Before Dark. This changes only workflow scheduling; the capture code, source pins and machine-wide serial limits are unchanged.
