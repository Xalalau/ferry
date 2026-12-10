import XCTest
import UIKit

/// External validation harness: compiled into FerryUITests in disposable CI checkouts of both sources.
/// It drives the production UI and keeps screenshots in xcresult; the application has no demo/test mode.
@MainActor
final class ThemeScreenshots: XCTestCase {
    private let sent = "Notes for the crossing"
    private let draft = "Keep this draft while changing theme."
    private let variant = "__FERRY_THEME_VARIANT__"

    override func setUpWithError() throws { continueAfterFailure = false }

    func testLightAndManualDark() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        try require(app.textFields["server-address"])
        capture("system-light-onboarding", in: app)
        let server = try XCTUnwrap(Bundle(for: Self.self).object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        replace(app.textFields["server-address"], with: server)
        replace(app.textFields["device-name"], with: "Theme iPhone")
        app.buttons["connect-device"].tap()
        try require(app.buttons["open-menu"], timeout: 20)
        let input = app.textViews["message-input"]
        try require(input)
        replace(input, with: sent)
        app.buttons["send-message"].tap()
        try require(message(sent, in: app), timeout: 15)
        replace(input, with: draft)
        dismissKeyboard(app)

        for (choice, dark) in [("Light", false), ("Dark", true)] {
            try setTheme(choice, in: app)
            try assertCanvas(dark: dark, in: app)
            try assertDraft(in: app)
            try captureSurfaces(choice.lowercased(), in: app)
            try assertDraft(in: app)
        }

        // A manual Dark selection must survive a launch while the simulator itself is Light.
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

    /// The host switches that same existing simulator to Dark between these two serial invocations.
    func testSystemDarkAndManualLight() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        try require(app.buttons["open-menu"], timeout: 20)
        try assertCanvas(dark: true, in: app)
        try assertDraft(in: app)
        capture("system-dark-startup", in: app)
        try openSettings(app)
        let picker = themePicker(app)
        try reveal(picker, in: app)
        let description = picker.label + " " + (picker.value as? String ?? "")
        XCTAssertTrue(description.contains("System") || app.staticTexts["System"].exists, "The saved selection must remain System.")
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

    private func captureSurfaces(_ mode: String, in app: XCUIApplication) throws {
        capture(mode + "-timeline", in: app)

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
        try reveal(app.buttons["open-settings"], in: app)
        capture(mode + "-navigation", in: app)
        app.buttons["close-menu"].tap()

        let posted = message(sent, in: app)
        try reveal(posted, in: app, towardEarlier: false)
        posted.press(forDuration: 1)
        try require(app.buttons["edit-message"])
        app.buttons["edit-message"].tap()
        let editor = app.textViews["edit-message-text"]
        try require(editor)
        replace(editor, with: sent + " (unsaved)")
        dismissKeyboard(app)
        capture(mode + "-editor", in: app)
        app.navigationBars["Edit text"].buttons["Cancel"].tap()

        try chooseMenu("Export chat", in: app)
        try require(app.navigationBars["Export chat"])
        capture(mode + "-export", in: app)
        app.navigationBars["Export chat"].buttons["Close"].tap()

        app.buttons["Search"].firstMatch.tap()
        try require(app.textFields["Message text, link or filename"])
        capture(mode + "-search", in: app)
        app.buttons["Back to timeline"].tap()

        try chooseMenu("Devices", in: app)
        try require(app.navigationBars["Devices"])
        try require(app.buttons["Refresh list"])
        capture(mode + "-devices", in: app)
        app.navigationBars["Devices"].buttons["Close"].tap()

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
        capture(mode + "-connection", in: app)
        app.buttons["cancel-change-server"].tap()

        let image = app.descendants(matching: .any).matching(identifier: "message-image").firstMatch
        try reveal(image, in: app, towardEarlier: true)
        image.tap()
        try require(app.buttons["Close"])
        capture(mode + "-image-viewer", in: app)
        app.buttons["Close"].firstMatch.tap()

        // Files is the production picker, seeded with one small file inside this CI app's Documents.
        app.buttons["attach-file"].tap()
        try require(app.buttons["Files"])
        app.buttons["Files"].tap()
        try selectFixture(in: app)
        try require(app.descendants(matching: .any).matching(identifier: "send-queue").firstMatch, timeout: 15)
        capture(mode + "-queue", in: app)
        try assertDraft(in: app)
        app.buttons["Clear queue"].tap()
    }

    private func setTheme(_ choice: String, in app: XCUIApplication) throws {
        try openSettings(app)
        let picker = themePicker(app)
        try reveal(picker, in: app)
        picker.tap()
        let option = app.buttons[choice].firstMatch
        if option.waitForExistence(timeout: 3) { option.tap() }
        else {
            let text = app.staticTexts[choice].firstMatch
            try require(text); text.tap()
        }
        // Preserve native automatic Picker style, whether the OS uses a menu or a pushed list.
        if app.navigationBars["Theme"].exists {
            app.navigationBars["Theme"].buttons.element(boundBy: 0).tap()
        }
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
        try require(app.buttons["open-menu"])
    }

    private func openMenu(_ app: XCUIApplication) throws {
        try require(app.buttons["open-menu"])
        app.buttons["open-menu"].tap()
        try require(app.buttons["close-menu"])
    }

    private func chooseMenu(_ label: String, in app: XCUIApplication) throws {
        try openMenu(app)
        let button = app.buttons[label].firstMatch
        try reveal(button, in: app); button.tap()
    }

    private func assertDraft(in app: XCUIApplication) throws {
        let input = app.textViews["message-input"]
        try require(input)
        XCTAssertEqual(input.value as? String, draft)
    }

    private func message(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", text)).firstMatch
    }

    private func selectFixture(in app: XCUIApplication) throws {
        let fixture = app.cells.matching(NSPredicate(format: "identifier BEGINSWITH 'ios-theme-fixture'")).firstMatch
        if !fixture.waitForExistence(timeout: 3) {
            let browse = app.buttons["Browse"].firstMatch
            if browse.exists { browse.tap() }
            let local = app.staticTexts["On My iPhone"].firstMatch
            if local.waitForExistence(timeout: 3) { local.tap() }
            let ferry = app.staticTexts["FerryDrop"].firstMatch
            if ferry.waitForExistence(timeout: 3) { ferry.tap() }
        }
        try require(fixture, timeout: 20)
        fixture.tap()
        let open = app.buttons["Open"].firstMatch
        if open.waitForExistence(timeout: 2) { open.tap() }
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication, towardEarlier: Bool = false) throws {
        for _ in 0..<10 {
            if element.exists && element.isHittable { return }
            if towardEarlier { app.swipeDown() } else { app.swipeUp() }
        }
        try require(element)
        XCTAssertTrue(element.isHittable, "The control must be on screen before capture or interaction.")
    }

    private func require(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        guard element.waitForExistence(timeout: timeout) else {
            XCTFail("Missing element: \(element)")
            throw NSError(domain: "FerryThemeValidation", code: 1)
        }
    }

    private func replace(_ field: XCUIElement, with value: String) {
        field.tap()
        let count = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: count) + value)
    }

    private func dismissKeyboard(_ app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.40)).tap()
    }

    private func capture(_ name: String, in app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = variant + "-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Checks only the empty timeline gutter's resolved appearance. Full hierarchy and glass need
    /// review of the attached screenshots; this is not a whole-screen contrast measurement.
    private func assertCanvas(dark: Bool, in app: XCUIApplication) throws {
        var brightness = 0.0
        for _ in 0..<6 {
            let image = try XCTUnwrap(UIImage(data: app.screenshot().pngRepresentation)?.cgImage)
            let crop = try XCTUnwrap(image.cropping(to: CGRect(x: 4, y: CGFloat(image.height) / 2, width: 1, height: 1)))
            var pixel = [UInt8](repeating: 0, count: 4)
            brightness = try pixel.withUnsafeMutableBytes { bytes -> Double in
                let context = try XCTUnwrap(CGContext(data: bytes.baseAddress, width: 1, height: 1, bitsPerComponent: 8,
                    bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
                context.draw(crop, in: CGRect(x: 0, y: 0, width: 1, height: 1))
                let channels = bytes.bindMemory(to: UInt8.self)
                return (Double(channels[0]) + Double(channels[1]) + Double(channels[2])) / (3 * 255)
            }
            if dark ? brightness < 0.35 : brightness > 0.7 { return }
        }
        XCTFail("Canvas did not resolve to \(dark ? "dark" : "light"); sampled brightness \(brightness).")
    }
}
