import XCTest
import UIKit

/// Fork-only external harness. Every view and action belongs to the production app; no demo mode.
@MainActor
final class ThemeComparisonScreenshots: XCTestCase {
    private let sent = "Notes for the crossing"
    private let draft = "Keep this draft while changing theme."
    private let fixtureName = "ios-theme-fixture.txt"
    private let variant = "__FERRY_THEME_VARIANT__"
    private var capturedSettings = Set<String>()
    private var includesExpandedSettings = false
    private var coverage: [String: String] = [:]

    override func setUpWithError() throws { continueAfterFailure = false }

    func testPairedLightAndDark() throws {
        includesExpandedSettings = true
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
        try captureAction("dark-queue", appearance: "dark", identifier: "send-message", checkComposer: true, in: app)
        try assertDraft(in: app)
        try setTheme("Light", in: app)
        try require(queue(in: app))
        try assertDraft(in: app)
        try captureAction("light-queue", appearance: "light", identifier: "send-message", checkComposer: true, in: app)
        try sendFixture(app)
        capture("light-file-card", in: app)
        try setTheme("Dark", in: app)
        try require(fileCard(in: app))
        capture("dark-file-card", in: app)
        try assertDraft(in: app)

        try captureCoverage()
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
        try assertCompactBrand(in: app, menuOpen: false, appearance: mode)
        try captureAction(mode + "-timeline", appearance: mode, identifier: "send-message", checkComposer: true, in: app)
        let input = app.textViews["message-input"]
        try requireHittable(input)
        input.tap()
        try require(app.keyboards.firstMatch)
        try assertDraft(in: app)
        try captureAction(mode + "-composer-focused", appearance: mode, identifier: "send-message", checkComposer: true, in: app)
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
        try assertCompactBrand(in: app, menuOpen: true, appearance: mode)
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
        capture(mode + "-message-actions", in: app)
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
        try timelineReady(app)
        let favorites = app.buttons["Favorites"].firstMatch
        if favorites.exists && favorites.isHittable {
            favorites.tap()
            try require(app.navigationBars["Favorites"])
            capture(mode + "-favorites", in: app)
            app.buttons["Back to timeline"].tap()
            try timelineReady(app)
        } else {
            coverage[mode + "-favorites"] = "unavailable: Favorites control not present in this fixture"
        }
        try chooseMenu("Tags", in: app)
        let addTag = app.buttons["Add tag"].firstMatch
        try requireHittable(addTag)
        let tagCatalogReady = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in addTag.isEnabled }, object: addTag)
        guard XCTWaiter.wait(for: [tagCatalogReady], timeout: 8) == .completed else {
            XCTFail("The tag catalog did not load for the local fixture.")
            throw NSError(domain: "FerryThemeValidation", code: 7)
        }
        capture(mode + "-tags", in: app)
        addTag.tap()
        try require(app.textFields["tag-name"])
        capture(mode + "-tag-dialog", in: app)
        app.navigationBars["Add tag"].buttons["Cancel"].tap()
        try requireGone(app.textFields["tag-name"])
        try requireHittable(app.buttons["Close"].firstMatch)
        app.buttons["Close"].firstMatch.tap()
        try timelineReady(app)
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
        try timelineReady(app)
        let filter = app.buttons["timeline-filter"]
        try requireHittable(filter)
        filter.tap()
        let media = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Media'")).firstMatch
        try require(media)
        capture(mode + "-type-filter", in: app)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.40)).tap()
        try requireGone(media)
        try timelineReady(app)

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
        // A direct folder can finish loading after the initial document-picker presentation.
        // Keep re-evaluating the real file cell and visible navigation control within the same
        // 20-second limit; do not commit to Browse after a single early absence of the file.
        let browse = app.buttons["Browse"].firstMatch
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            fixture.exists || (browse.exists && browse.isHittable)
        }, object: app)
        let readiness = XCTWaiter.wait(for: [ready], timeout: 20)
        try capturePickerDiagnostics(in: app, fixture: fixture, browse: browse,
                                     waitCompleted: readiness == .completed)
        guard fixture.exists || (browse.exists && browse.isHittable) else {
            XCTFail("Neither the fixture cell nor a visible Browse control appeared in Files.")
            throw NSError(domain: "FerryThemeValidation", code: 8)
        }
        if !fixture.exists {
            try requireHittable(browse)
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

    /// Diagnostic evidence is retained in the workflow artifact, outside the public app gallery.
    /// It records the observed picker tree instead of assuming which initial Files route is open.
    private func capturePickerDiagnostics(in app: XCUIApplication, fixture: XCUIElement,
                                          browse: XCUIElement, waitCompleted: Bool) throws {
        let screenshot = app.screenshot()
        let picture = XCTAttachment(screenshot: screenshot)
        picture.name = variant + "-files-picker-readiness"
        picture.lifetime = .keepAlways
        add(picture)
        let record: [String: Any] = [
            "kind": "native-files-picker-readiness", "role": variant,
            "wait_limit_seconds": 20, "wait_completed": waitCompleted,
            "fixture_exists": fixture.exists, "fixture_hittable": fixture.exists && fixture.isHittable,
            "browse_exists": browse.exists, "browse_hittable": browse.exists && browse.isHittable,
            "legacy_browse_tab_bar_exists": app.tabBars["DOC.browsingModeTabBar"].exists,
            "accessibility_tree": app.debugDescription,
            "boundary": "Actual native picker state on the synthetic Simulator. The earlier failed Browse route did not preserve its picker tree; this receipt does not infer that missing state."
        ]
        let receipt = XCTAttachment(data: try JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys]),
                                    uniformTypeIdentifier: "public.json")
        receipt.name = variant + "-files-picker-readiness-state"
        receipt.lifetime = .keepAlways
        add(receipt)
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
        let mode = choice.lowercased()
        capture(mode + "-settings", in: app)
        if includesExpandedSettings && (mode == "light" || mode == "dark") && !capturedSettings.contains(mode) {
            capturedSettings.insert(mode)
            try captureSettingsSections(mode, in: app)
        }
        try leaveSettings(app)
    }

    private func captureSettingsSections(_ mode: String, in app: XCUIApplication) throws {
        let profile = app.textFields["Display name"]
        try reveal(profile, in: app, towardEarlier: true)
        capture(mode + "-settings-profile", in: app)
        for (label, scene) in [
            ("Group files sent together", "settings-content"),
            ("Inline audio and video", "settings-features"),
            ("Offer .txt for long pasted text", "settings-sending")
        ] {
            let toggle = app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
            var visible = false
            for _ in 0..<7 {
                if toggle.exists && toggle.isHittable { visible = true; break }
                app.swipeUp()
            }
            if visible { capture(mode + "-" + scene, in: app) }
            else { coverage[mode + "-" + scene] = "unavailable: expected settings control " + label }
        }
    }

    /// Assert the real compact navigation bars, without changing labels or production accessibility.
    private func assertCompactBrand(in app: XCUIApplication, menuOpen: Bool, appearance: String) throws {
        let identifier = menuOpen ? "close-menu" : "open-menu"
        try requireHittable(app.buttons[identifier])
        let bar = app.navigationBars.containing(.button, identifier: identifier).firstMatch
        try require(bar)
        let observed = bar.staticTexts["FerryDrop"].exists
        let expected = menuOpen || variant == "before"
        let record: [String: Any] = [
            "kind": "compact-brand-placement", "role": variant, "appearance": appearance,
            "surface": menuOpen ? "main-menu" : "timeline-header",
            "expected_brand_visible": expected, "observed_brand_visible": observed,
            "navigation_control_identifier": identifier, "navigation_control_hittable": app.buttons[identifier].isHittable,
            "passed": observed == expected,
            "boundary": "Observed iPhone compact navigation bar; onboarding and contextual titles are not changed."
        ]
        let receipt = XCTAttachment(data: try JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys]),
                                    uniformTypeIdentifier: "public.json")
        receipt.name = variant + "-" + appearance + (menuOpen ? "-menu-brand" : "-header-brand")
        receipt.lifetime = .keepAlways
        add(receipt)
        XCTAssertEqual(observed, expected, "Compact FerryDrop brand placement does not match this source.")
    }

    private func captureCoverage() throws {
        let record: [String: Any] = [
            "kind": "paired-scene-coverage", "role": variant, "scenes": coverage,
            "boundary": "Coverage of the 25 paired scenes in each theme only. Later System/relaunch diagnostics are outside this receipt; unavailable controls never receive a placeholder screenshot."
        ]
        let receipt = XCTAttachment(data: try JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys]),
                                    uniformTypeIdentifier: "public.json")
        receipt.name = variant + "-scene-coverage"
        receipt.lifetime = .keepAlways
        add(receipt)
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
        coverage[name] = "captured"
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = variant + "-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    /// Preserve button geometry with the same scene PNG, so native fill/glyph pixels can be
    /// measured after export. Liquid Glass may compose the asset; no exact-RGB assertion is made here.
    private func captureAction(_ name: String, appearance: String, identifier: String, checkComposer: Bool = false,
                               in app: XCUIApplication) throws {
        let action = app.buttons[identifier]
        try requireHittable(action)
        let editor = app.textViews["message-input"]
        if checkComposer { try require(editor) }
        let editorFrame = checkComposer ? editor.frame : nil
        let editorEnabled = checkComposer && editor.isEnabled
        let keyboardPresent = checkComposer && app.keyboards.firstMatch.exists
        let frame = action.frame
        let appFrame = app.frame
        let screenshot = app.screenshot()
        coverage[name] = "captured"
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
        // Preserve this exact PNG and its geometry before any pixel assertion can stop the journey.
        if let editorFrame {
            try assertComposerAppearance(name, appearance: appearance, image: image, appFrame: appFrame,
                                         editorFrame: editorFrame, sendFrame: frame,
                                         editorEnabled: editorEnabled, keyboardPresent: keyboardPresent)
        }
    }

    /// A transparent editor and native glass may resolve a different local appearance from the canvas.
    /// Sample blank editor inset and the central Send fill; medians exclude the caret/glyphs and broad
    /// ranges allow translucent material variation. These are appearance guards, not contrast ratios.
    private func assertComposerAppearance(_ name: String, appearance: String, image: CGImage, appFrame: CGRect,
                                          editorFrame: CGRect, sendFrame: CGRect,
                                          editorEnabled: Bool, keyboardPresent: Bool) throws {
        guard appFrame.width > 0, appFrame.height > 0, editorFrame.width >= 24, editorFrame.height >= 16,
              sendFrame.width >= 24, sendFrame.height >= 24 else {
            XCTFail("Composer geometry is missing or too small to sample.")
            throw NSError(domain: "FerryThemeValidation", code: 4)
        }
        // MessageInput retains a 10 pt vertical text inset; this patch is inside its empty bottom inset.
        let editorPatch = CGRect(x: editorFrame.maxX - 12, y: editorFrame.maxY - 7, width: 6, height: 3)
        let sendPatch = sendFrame.insetBy(dx: sendFrame.width * 0.2, dy: sendFrame.height * 0.2)
        let editorSample = try medianBrightness(image, in: editorPatch, appFrame: appFrame)
        let sendSample = try medianBrightness(image, in: sendPatch, appFrame: appFrame)
        let dark = appearance == "dark"
        let expectedKeyboard = name.contains("-composer-focused")
        let editorMatches = dark ? editorSample.brightness < 0.5 : editorSample.brightness > 0.6
        // Upstream has its own native accent. Record it without imposing the refined After palette.
        let checkRefinedSend = variant == "after"
        let sendMatches = !checkRefinedSend || (dark ? sendSample.brightness > 0.55 : sendSample.brightness < 0.5)
        let passed = editorMatches && sendMatches && keyboardPresent == expectedKeyboard
        func rect(_ value: CGRect) -> [Double] {
            [Double(value.minX), Double(value.minY), Double(value.width), Double(value.height)]
        }
        let record: [String: Any] = [
            "kind": "native-composer-appearance", "screenshot_name": variant + "-" + name,
            "appearance": appearance, "passed": passed,
            "metric": "Median per-pixel arithmetic RGB mean in Device RGB; appearance only, not a contrast ratio.",
            "editor_frame_points": rect(editorFrame), "send_frame_points": rect(sendFrame),
            "app_frame_points": rect(appFrame), "screenshot_pixels": [image.width, image.height],
            "editor_sample_pixels": rect(editorSample.pixels), "send_sample_pixels": rect(sendSample.pixels),
            "editor_background_median_brightness": editorSample.brightness,
            "send_fill_median_brightness": sendSample.brightness,
            "editor_enabled": editorEnabled, "keyboard_present": keyboardPresent,
            "expected_keyboard": expectedKeyboard, "refined_send_guard_applied": checkRefinedSend,
            "palette_profile": checkRefinedSend ? "refined semantic accent" : "unchanged upstream native accent; Send measured only",
            "thresholds": ["dark_editor_upper_exclusive": 0.5, "light_editor_lower_exclusive": 0.6,
                           "dark_send_lower_exclusive": 0.55, "light_send_upper_exclusive": 0.5],
            "boundary": "Editor, Send frames and sampled pixels belong to the same preserved production screenshot. No exact glass RGB is required."
        ]
        let receipt = XCTAttachment(data: try JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys]),
                                    uniformTypeIdentifier: "public.json")
        receipt.name = variant + "-" + name + "-composer-appearance"
        receipt.lifetime = .keepAlways
        add(receipt)
        guard passed else {
            XCTFail("Composer did not resolve to \(appearance): editor median \(editorSample.brightness), Send median \(sendSample.brightness), keyboard \(keyboardPresent).")
            throw NSError(domain: "FerryThemeValidation", code: 5)
        }
    }

    private func medianBrightness(_ image: CGImage, in points: CGRect, appFrame: CGRect) throws
        -> (brightness: Double, pixels: CGRect) {
        let scaleX = CGFloat(image.width) / appFrame.width
        let scaleY = CGFloat(image.height) / appFrame.height
        let pixels = CGRect(x: (points.minX - appFrame.minX) * scaleX,
                            y: (points.minY - appFrame.minY) * scaleY,
                            width: points.width * scaleX, height: points.height * scaleY).integral
        let imageBounds = CGRect(x: 0, y: 0, width: CGFloat(image.width), height: CGFloat(image.height))
        guard imageBounds.contains(pixels), pixels.width > 0, pixels.height > 0 else {
            XCTFail("Composer sample lies outside the preserved screenshot.")
            throw NSError(domain: "FerryThemeValidation", code: 6)
        }
        let crop = try XCTUnwrap(image.cropping(to: pixels))
        let width = Int(pixels.width), height = Int(pixels.height)
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        try rgba.withUnsafeMutableBytes { bytes in
            let context = try XCTUnwrap(CGContext(data: bytes.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(crop, in: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
        }
        var values: [Double] = []
        values.reserveCapacity(width * height)
        for index in stride(from: 0, to: rgba.count, by: 4) {
            let red = Double(rgba[index])
            let green = Double(rgba[index + 1])
            let blue = Double(rgba[index + 2])
            values.append((red + green + blue) / 765.0)
        }
        values.sort()
        return (values[values.count / 2], pixels)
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
