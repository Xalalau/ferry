import XCTest
import UIKit

/// Fork-only external harness. Every view and action belongs to the production app; no demo mode.
@MainActor
final class ThemeFinalScreenshots: XCTestCase {
    private let sent = "Notes for the crossing"
    private let draft = "Keep this draft while changing theme."
    private let fixtureName = "ios-theme-fixture.txt"
    private let variant = "__FERRY_THEME_VARIANT__"

    override func setUpWithError() throws { continueAfterFailure = false }

    /// The earlier attempt already preserves thirteen valid baseline Light screenshots.
    /// This run supplies only the missing baseline Dark comparison.
    func testBaselineDark() throws {
        let app = launch()
        try connect(app, onboarding: "system-dark-onboarding", captureInputError: false)
        try setTheme("Dark", in: app)
        try assertCanvas(dark: true, in: app)
        try captureSurfaces("dark", in: app)
        try queueFixture(app)
        capture("dark-queue", in: app)
        try assertDraft(in: app)
        try sendFixture(app)
        capture("dark-file-card", in: app)
        try assertDraft(in: app)
        app.terminate()
    }

    func testCandidateLightAndManualDark() throws {
        let app = launch()
        try connect(app, onboarding: "system-light-onboarding", captureInputError: true)
        for (choice, dark) in [("Light", false), ("Dark", true)] {
            try setTheme(choice, in: app)
            try assertCanvas(dark: dark, in: app)
            try assertDraft(in: app)
            try captureSurfaces(choice.lowercased(), in: app)
        }

        // Keep the comparison fixture unchanged until the principal surfaces have been captured.
        // The normal Files picker then queues one tiny synthetic TXT. Only Send publishes it.
        try queueFixture(app)
        capture("dark-queue", in: app)
        try assertDraft(in: app)
        try setTheme("Light", in: app)
        try require(queue(in: app))
        try assertDraft(in: app)
        capture("light-queue", in: app)
        try sendFixture(app)
        capture("light-file-card", in: app)
        try setTheme("Dark", in: app)
        try require(fileCard(in: app))
        capture("dark-file-card", in: app)
        try assertDraft(in: app)

        app.terminate()
        app.launch()
        try require(app.buttons["open-menu"], timeout: 20)
        try assertCanvas(dark: true, in: app)
        try assertDraft(in: app)
        capture("manual-dark-relaunch", in: app)
        try setTheme("System", in: app)
        try assertCanvas(dark: false, in: app)
        capture("system-light-restored", in: app)
        app.terminate()
    }

    /// The host switches the same existing simulator to Dark between these serial invocations.
    func testSystemDarkAndManualLight() throws {
        let app = launch()
        try require(app.buttons["open-menu"], timeout: 20)
        try assertCanvas(dark: true, in: app)
        try assertDraft(in: app)
        capture("system-dark-startup", in: app)
        try openSettings(app)
        let picker = themePicker(app)
        try reveal(picker, in: app)
        let description = picker.label + " " + (picker.value as? String ?? "")
        XCTAssertTrue(description.contains("System") || app.staticTexts["System"].exists)
        capture("system-dark-settings", in: app)
        try leaveSettings(app)
        try setTheme("Light", in: app)
        try assertCanvas(dark: false, in: app)
        capture("manual-light-on-dark-system", in: app)
        app.terminate()
        app.launch()
        try require(app.buttons["open-menu"], timeout: 20)
        try assertCanvas(dark: false, in: app)
        try assertDraft(in: app)
        capture("manual-light-relaunch", in: app)
        try setTheme("System", in: app)
        try assertCanvas(dark: true, in: app)
        app.terminate()
    }

    /// The host enables the documented simctl Increase Contrast option for this invocation only.
    func testIncreasedContrastDark() throws {
        let app = launch()
        try require(app.buttons["open-menu"], timeout: 20)
        try assertCanvas(dark: true, in: app)
        try assertDraft(in: app)
        capture("increased-contrast-dark-timeline", in: app)
        try openSettings(app)
        try reveal(themePicker(app), in: app)
        capture("increased-contrast-dark-settings", in: app)
        app.terminate()
    }

    /// Focused visual validation of the final modal tint binding.
    /// The original functional journeys passed on source 96e5 in run 48710579911 and remain unselected.
    func testRecoverPrincipalVisualEvidence() throws {
        let app = launch()
        try connect(app, onboarding: "recovery-onboarding", captureInputError: false)
        for (choice, dark) in [("Light", false), ("Dark", true)] {
            let mode = choice.lowercased()
            try setTheme(choice, in: app)
            try assertCanvas(dark: dark, in: app)
            try assertDraft(in: app)
            try captureAction(mode + "-timeline", appearance: mode, identifier: "send-message", in: app)

            let posted = message(sent, in: app)
            try reveal(posted, in: app)
            posted.press(forDuration: 1)
            try require(app.buttons["edit-message"])
            app.buttons["edit-message"].tap()
            let editor = app.textViews["edit-message-text"]
            try require(editor)
            replace(editor, with: sent + " (unsaved)")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.40)).tap()
            capture(mode + "-editor", in: app)
            app.navigationBars["Edit text"].buttons["Cancel"].tap()
            try requireGone(app.navigationBars["Edit text"])
            try requireGone(editor)
            try timelineReady(app)
            try requireHittable(app.textViews["message-input"])

            try chooseMenu("Change server", in: app)
            let address = app.textFields["change-server-address"]
            try require(address)
            try captureAction(mode + "-connection", appearance: mode, identifier: "connect-device", in: app)
            app.buttons["cancel-change-server"].tap()
            try requireGone(address)
            try timelineReady(app)
        }
        app.terminate()
    }

    /// The host enables Dark and Increase Contrast; the prior method retains manual Dark.
    /// This captures the representative Form only, without repeating the passed functional journey.
    func testRecoverIncreasedContrastVisualEvidence() throws {
        let app = launch()
        try require(app.buttons["open-menu"], timeout: 20)
        try assertCanvas(dark: true, in: app)
        try assertDraft(in: app)
        try openSettings(app)
        try reveal(themePicker(app), in: app)
        capture("increased-contrast-dark-settings", in: app)
        app.terminate()
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    private func connect(_ app: XCUIApplication, onboarding: String, captureInputError: Bool) throws {
        let address = app.textFields["server-address"]
        try require(address)
        capture(onboarding, in: app)
        if captureInputError {
            // A hostless address fails local validation and makes no external network request.
            replace(address, with: "http://")
            app.buttons["connect-device"].tap()
            try require(app.staticTexts["access-error"])
            capture("light-onboarding-error", in: app)
        }
        let server = try XCTUnwrap(Bundle(for: Self.self).object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        replace(address, with: server)
        replace(app.textFields["device-name"], with: "Theme iPhone")
        app.buttons["connect-device"].tap()
        try require(app.buttons["open-menu"], timeout: 20)
        let input = app.textViews["message-input"]
        try require(input)
        replace(input, with: sent)
        app.buttons["send-message"].tap()
        try require(message(sent, in: app), timeout: 15)
        replace(input, with: draft)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.40)).tap()
    }

    private func captureSurfaces(_ mode: String, in app: XCUIApplication) throws {
        try captureAction(mode + "-timeline", appearance: mode, identifier: "send-message", in: app)
        let input = app.textViews["message-input"]
        try requireHittable(input)
        input.tap()
        try require(app.keyboards.firstMatch)
        try assertDraft(in: app)
        capture(mode + "-composer-focused", in: app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.40)).tap()
        try requireGone(app.keyboards.firstMatch)
        app.buttons["more-options"].tap()
        try require(app.buttons["select-messages"])
        capture(mode + "-native-menu", in: app)
        app.buttons["select-messages"].tap()
        let selection = app.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND label CONTAINS %@", sent)).firstMatch
        try reveal(selection, in: app, towardEarlier: true)
        selection.tap()
        capture(mode + "-selection", in: app)
        app.buttons["cancel-selection"].tap()

        try openMenu(app)
        capture(mode + "-timeline-navigation", in: app)
        try reveal(app.buttons["open-settings"], in: app)
        capture(mode + "-navigation", in: app)
        app.buttons["close-menu"].tap()
        try requireGone(app.buttons["close-menu"])
        try timelineReady(app)

        let posted = message(sent, in: app)
        try reveal(posted, in: app)
        posted.press(forDuration: 1)
        try require(app.buttons["edit-message"])
        app.buttons["edit-message"].tap()
        let editor = app.textViews["edit-message-text"]
        try require(editor)
        replace(editor, with: sent + " (unsaved)")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.40)).tap()
        capture(mode + "-editor", in: app)
        app.navigationBars["Edit text"].buttons["Cancel"].tap()
        try requireGone(app.navigationBars["Edit text"])
        try requireGone(editor)
        try timelineReady(app)
        try requireHittable(app.textViews["message-input"])

        try chooseMenu("Export chat", in: app, checkpoint: mode + "-export-menu-checkpoint")
        try require(app.navigationBars["Export chat"])
        capture(mode + "-export", in: app)
        app.navigationBars["Export chat"].buttons["Close"].tap()
        try requireGone(app.navigationBars["Export chat"])
        try timelineReady(app)
        app.buttons["Search"].firstMatch.tap()
        try require(app.textFields["Message text, link or filename"])
        capture(mode + "-search", in: app)
        app.buttons["Back to timeline"].tap()
        try chooseMenu("Devices", in: app)
        try require(app.navigationBars["Devices"])
        try require(app.buttons["Refresh list"])
        capture(mode + "-devices", in: app)
        app.navigationBars["Devices"].buttons["Close"].tap()
        try requireGone(app.navigationBars["Devices"])
        try timelineReady(app)

        try openMenu(app)
        try reveal(app.buttons["manage-timelines"], in: app, towardEarlier: true)
        app.buttons["manage-timelines"].tap()
        try require(app.buttons["Add timeline"])
        app.buttons["Add timeline"].tap()
        try require(app.textFields["timeline-name"])
        capture(mode + "-timeline-dialog", in: app)
        app.navigationBars["Add timeline"].buttons["Cancel"].tap()
        try chooseMenu("Change server", in: app)
        try require(app.textFields["change-server-address"])
        try captureAction(mode + "-connection", appearance: mode, identifier: "connect-device", in: app)
        app.buttons["cancel-change-server"].tap()

        let image = app.descendants(matching: .any).matching(identifier: "message-image").firstMatch
        try reveal(image, in: app, towardEarlier: true)
        image.tap()
        try require(app.buttons["Close"])
        capture(mode + "-image-viewer", in: app)
        app.buttons["Close"].firstMatch.tap()
        try assertDraft(in: app)
    }

    private func queueFixture(_ app: XCUIApplication) throws {
        app.buttons["attach-file"].tap()
        try require(app.buttons["Files"])
        app.buttons["Files"].tap()
        let files = app.collectionViews["File View"].firstMatch
        let fixture = files.cells.matching(NSPredicate(format: "identifier BEGINSWITH %@ OR label BEGINSWITH %@", "ios-theme-fixture", "ios-theme-fixture")).firstMatch
        if !fixture.waitForExistence(timeout: 2) {
            // Run 48702262280 AX shows Browse opens the FerryDrop folder with the fixture Cell.
            // "On My iPhone" is that folder's BackButton, so no location/folder navigation is needed.
            let browse = app.tabBars["DOC.browsingModeTabBar"].buttons["Browse"]
            try requireHittable(browse, timeout: 20)
            browse.tap()
        }
        try require(files, timeout: 15)
        capture("files-picker-checkpoint", in: app)
        try requireHittable(fixture, timeout: 15)
        fixture.tap()
        let open = app.buttons["Open"].firstMatch
        if open.waitForExistence(timeout: 5) { open.tap() }
        try require(queue(in: app), timeout: 15)
    }

    private func queue(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: "send-queue").firstMatch
    }

    private func fileCard(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'message-file-name' AND label == %@", fixtureName)).firstMatch
    }

    private func sendFixture(_ app: XCUIApplication) throws {
        try require(queue(in: app))
        app.buttons["send-message"].tap()
        try require(fileCard(in: app), timeout: 20)
        XCTAssertFalse(queue(in: app).exists, "The server-confirmed send must finish before capture.")
    }

    private func setTheme(_ choice: String, in app: XCUIApplication) throws {
        try openSettings(app)
        let picker = themePicker(app)
        try reveal(picker, in: app)
        picker.tap()
        let option = app.buttons[choice].firstMatch
        if option.waitForExistence(timeout: 3) { option.tap() }
        else { let text = app.staticTexts[choice].firstMatch; try require(text); text.tap() }
        if app.navigationBars["Theme"].exists { app.navigationBars["Theme"].buttons.element(boundBy: 0).tap() }
        try reveal(themePicker(app), in: app, towardEarlier: true)
        capture(choice.lowercased() + "-settings", in: app)
        try leaveSettings(app)
    }

    private func themePicker(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Theme'")).firstMatch
    }
    private func openSettings(_ app: XCUIApplication) throws {
        try openMenu(app)
        let settings = app.buttons["open-settings"]
        try reveal(settings, in: app); settings.tap()
        try require(app.navigationBars["Settings"])
    }
    private func leaveSettings(_ app: XCUIApplication) throws {
        app.navigationBars["Settings"].buttons.element(boundBy: 0).tap()
        try requireGone(app.navigationBars["Settings"])
        try timelineReady(app)
    }
    private func openMenu(_ app: XCUIApplication) throws {
        try requireHittable(app.buttons["open-menu"])
        app.buttons["open-menu"].tap()
        try requireHittable(app.buttons["close-menu"])
        // TimelineView's menu action explicitly clears composerFocused. Cancel only dismisses
        // the editor, so do not reject a legitimate composer focus restoration before this action.
        try requireGone(app.keyboards.firstMatch)
    }
    private func chooseMenu(_ label: String, in app: XCUIApplication, checkpoint: String? = nil) throws {
        try openMenu(app)
        // A screenshot does not depend on the upcoming button query. Preserve the presented
        // menu even if XCTest blocks while resolving that query, as the baseline attempt did.
        if let checkpoint { capture(checkpoint, in: app) }
        let button = app.buttons[label].firstMatch
        try reveal(button, in: app); button.tap()
    }
    private func timelineReady(_ app: XCUIApplication) throws {
        try requireHittable(app.buttons["open-menu"])
        try assertDraft(in: app)
    }
    private func assertDraft(in app: XCUIApplication) throws {
        let input = app.textViews["message-input"]
        try require(input)
        XCTAssertEqual(input.value as? String, draft)
    }
    private func message(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", text)).firstMatch
    }
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, towardEarlier: Bool = false) throws {
        for _ in 0..<10 {
            if element.exists && element.isHittable { return }
            if towardEarlier { app.swipeDown() } else { app.swipeUp() }
        }
        try require(element)
        XCTAssertTrue(element.isHittable)
    }
    private func require(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        guard element.waitForExistence(timeout: timeout) else {
            XCTFail("Missing element: \(element)")
            throw NSError(domain: "FerryThemeValidation", code: 1)
        }
    }
    private func requireHittable(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        try require(element, timeout: timeout)
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in element.isHittable }, object: element)
        guard XCTWaiter.wait(for: [ready], timeout: timeout) == .completed else {
            XCTFail("Element did not become hittable: \(element)")
            throw NSError(domain: "FerryThemeValidation", code: 2)
        }
    }
    private func requireGone(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in !element.exists }, object: element)
        guard XCTWaiter.wait(for: [gone], timeout: timeout) == .completed else {
            XCTFail("Element remained after dismissal: \(element)")
            throw NSError(domain: "FerryThemeValidation", code: 3)
        }
    }
    private func replace(_ field: XCUIElement, with value: String) {
        field.tap()
        let count = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: count) + value)
    }
    private func capture(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = variant + "-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    /// Preserve button geometry with the same scene PNG, so native fill/glyph pixels can be
    /// measured after export. Liquid Glass may compose the asset; no exact-RGB assertion is made here.
    private func captureAction(_ name: String, appearance: String, identifier: String, in app: XCUIApplication) throws {
        let action = app.buttons[identifier]
        try requireHittable(action)
        let frame = action.frame
        let appFrame = app.frame
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = variant + "-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
        let image = try XCTUnwrap(UIImage(data: screenshot.pngRepresentation)?.cgImage)
        let record: [String: Any] = [
            "kind": "native-action-frame",
            "appearance": appearance,
            "action_identifier": identifier,
            "screenshot_name": variant + "-" + name,
            "action_frame_points": [Double(frame.minX), Double(frame.minY), Double(frame.width), Double(frame.height)],
            "app_frame_points": [Double(appFrame.minX), Double(appFrame.minY), Double(appFrame.width), Double(appFrame.height)],
            "screenshot_pixels": [image.width, image.height],
            "action_enabled": action.isEnabled,
            "boundary": "Observed production control geometry; exported PNG pixels are measured separately."
        ]
        let receipt = XCTAttachment(data: try JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys]),
                                    uniformTypeIdentifier: "public.json")
        receipt.name = variant + "-" + name + "-action-frame"
        receipt.lifetime = .keepAlways
        add(receipt)
    }

    private func assertCanvas(dark: Bool, in app: XCUIApplication) throws {
        var brightness = 0.0
        for _ in 0..<6 {
            let image = try XCTUnwrap(UIImage(data: app.screenshot().pngRepresentation)?.cgImage)
            let crop = try XCTUnwrap(image.cropping(to: CGRect(x: 4, y: CGFloat(image.height) / 2, width: 1, height: 1)))
            var pixel = [UInt8](repeating: 0, count: 4)
            brightness = try pixel.withUnsafeMutableBytes { bytes -> Double in
                let context = try XCTUnwrap(CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                    bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
                context.draw(crop, in: CGRect(x: 0, y: 0, width: 1, height: 1))
                let channels = bytes.bindMemory(to: UInt8.self)
                return (Double(channels[0]) + Double(channels[1]) + Double(channels[2])) / (3 * 255)
            }
            if dark ? brightness < 0.35 : brightness > 0.7 { return }
        }
        XCTFail("Canvas did not resolve to \(dark ? "dark" : "light"); sampled brightness \(brightness).")
    }
}
