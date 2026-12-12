# iOS filtered message actions validation

> English | [简体中文](README.zh-Hans.md)

This fork-only workflow validates Favorites, Search, tag results and message-type results using the production iOS app. It does not alter app colors, insert a demo mode or modify upstream source files.

## Sources and execution

[pins.json](pins.json) freezes the unchanged upstream Before commit, the feature After commit and the expected unit-test method count. The checkout action's actual commit must match the chosen pin. The workflow hashes every original iOS file before injecting the external UI test into the test target and checks those files again after testing.

The macOS preparation step first type-checks the complete external helper against its actual iPhone Simulator SDK, XCTest framework and Swift 6 target, before booting the Simulator or building the fixture server. This is an early compiler gate; it does not replace the full app build or runtime assertions.

One existing iPhone 17 Pro / iOS 26.5 Simulator and Xcode 26.6 run serially. No clean, additional Simulator, physical device or Apple account is used. Each UI method starts a fresh disposable loopback server, seeds four synthetic originals, two favorites and the Work tag, and reinstalls only this fixture app. A source-pinned Go server supplies the actual protocol.

After runs the complete FerryTests suite, followed by three independent UI invocations:

- Light: four result lists, native context menus and explicit selection states.
- Dark: the same four contexts and controls.
- Scope mutations: removing a favorite and a tag retains the confirmed receipt while the row disappears; query changes retire selection; Edit cancellation remains in results; Reply explicitly returns to the original composer without changing its draft.

Each UI invocation runs in its own strict Bash process, with a fresh fixture/app and owned-server cleanup. A failed Light or Dark journey does not hide the remaining independent journeys: they still run serially, and the parent exits nonzero if any invocation fails. Every original per-method test-count gate remains required.

Before runs only the two list-capture journeys. It is not expected to support the new menu/selection actions.

## Evidence and boundaries

The diagnostic cleanup uses `@MainActor override func tearDown() async throws` so its UI calls and attachment helper share one actor under Swift 6, following the [XCTest lifecycle guidance](https://developer.apple.com/documentation/xctest/set-up-and-tear-down-state-in-your-tests).

Favorites and Search keep the timeline in the accessibility tree behind a native sheet. The capture helper retains the innermost owner containing the expected result NavigationBar, including its toolbar and ScrollView. Row, selection, count and toolbar queries stay within that owner even while an action popup covers it; they never fall back to a matching hidden chat row. Inline filters use the current timeline surface. Explicit result-row visibility and confirmation checks remain in place; popup coverage never changes ownership.

Delete cancellation stays inside the native confirmation: the helper uses its visible Cancel button when present, or the system `PopoverDismissRegion` when iOS presents a popover without Cancel. It requires the confirmation and destructive action to disappear while the same original remains selected and the selected count stays one. Other action confirmations and the Edit navigation-bar Cancel keep their existing selectors.

Ordinary controls and context-menu long presses require an existing, enabled target, record its frame and AX hittability, then use the native XCTest tap/press. These APIs retain their own reveal-and-input behavior: a universal pre-tap hittability assertion had incorrectly stopped Connect behind the device-name keyboard before XCTest could reveal it. Result ownership, explicit visibility checks, action postconditions and timeouts remain unchanged. The observed iOS 26.5 selection-actions menu exposed a visible enabled Copy row with an invalid accessibility activation point; the action was not delivered and the menu stayed open. An explicit allowlist covers its three exercised action IDs (`copy-selected`, `favorite-selected`, `tag-selected`) and the tag menu’s exact `Remove from all selected` label, which uses the same native SwiftUI Menu renderer. Only those actions use one physical tap at the identified item’s relative center. The helper requires exactly one native menu and owning cell, an enabled item, and finite item bounds contained in the cell, menu and app window. It records the target, frames, point and AX hittability in the teardown receipt. There is no earlier AX tap, action retry or fallback to the timeline. Copy must dismiss its menu item and expose the persistent Copied label; other actions retain their sheet and acknowledged-receipt checks. All existing timeouts and source/selection guards remain unchanged.

Expected principal evidence is eight Before list screenshots and twenty-four After list/menu/selection screenshots, plus four After mutation/Reply checkpoints. Each method also retains a teardown screenshot and accessibility tree for failure diagnosis; these diagnostics stay outside the public gallery. Composer keyboard focus may be restored after navigation; draft preservation is asserted without imposing keyboard dismissal. Each principal native PNG has a receipt with its original attachment name, appearance, measured window in points and actual pixel dimensions. Source, workflow, test counts and SHA-256 hashes remain distinct.

The existing SwiftUI contextMenu is exercised by long press. The app keeps native secondary-pointer behavior; this harness does not claim to test a physical mouse or trackpad. Simulator and unit results do not establish physical-device or cross-device LAN acceptance.

The compact artifact contains only allowlisted synthetic PNG/JSON evidence. Normal GitHub artifact upload is preferred. The bounded recovery stream is independently verified by archive CRC, byte count, source pin and per-file SHA-256. Do not print its base64 payload through MCP. A failed build, missing method or missing required capture leaves the receipt incomplete; transport success alone is never functional acceptance.

Use the workflow_dispatch role to run Before and After serially. The helper contains no Git/GitHub CLI invocation; repository operations outside Actions use the operator's novidades.sh wrapper. Product merges, PR readiness, screenshot publication and fork main promotion remain coordinated separately.
