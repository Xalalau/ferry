import XCTest
import UIKit

/// Fork-only helper. All captured views belong to the pinned production application.
@MainActor final class CompactComposerScreenshots: XCTestCase {
    private let role = "__FERRY_ROLE__"
    private let draft = "Draft first line\nDraft second line\nDraft third line."
    private var scenes: [String: String] = [:]
    private var lastInteraction: [String: Any] = [:]
    private var connectionTimeoutRetries = 0
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor override func tearDown() async throws {
        let app = XCUIApplication()
        guard app.state == .runningForeground else { return }
        let theme = name.contains("Dark") ? "dark" : "light"
        let diagnostic = role + "-" + theme + "-diagnostic"
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = diagnostic; shot.lifetime = .keepAlways; add(shot)
        try attach(["kind": "compact-composer-diagnostic", "role": role, "test_method": name,
                    "failures_before_teardown": testRun?.failureCount ?? -1,
                    "keyboard_present": app.keyboards.firstMatch.exists,
                    "last_interaction": lastInteraction, "connection_timeout_retries": connectionTimeoutRetries,
                    "accessibility_tree": app.debugDescription], name: diagnostic + "-state")
        app.terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    func testLightComposer() throws { try journey(theme: "light") }
    func testDarkComposer() throws { try journey(theme: "dark") }

    private func journey(theme: String) throws {
        XCUIDevice.shared.orientation = .portrait
        let app = try connect()
        let field = app.textViews["message-input"]
        try blur(in: app)
        try checkGeometry(in: app, wide: false, focused: false)
        try capture(theme + "-narrow-empty-idle", in: app, wide: false, focused: false)

        try tap(field)
        try checkGeometry(in: app, wide: false, focused: true)
        try capture(theme + "-narrow-empty-focused", in: app, wide: false, focused: true)

        field.typeText(draft)
        try assertDraft(in: app)
        try checkGeometry(in: app, wide: false, focused: true)
        try capture(theme + "-narrow-draft-focused", in: app, wide: false, focused: true)

        try blur(in: app)
        try assertDraft(in: app)
        try checkGeometry(in: app, wide: false, focused: false)
        try capture(theme + "-narrow-draft-idle", in: app, wide: false, focused: false)

        try tap(field)
        try assertDraft(in: app)
        try checkGeometry(in: app, wide: false, focused: true)
        try capture(theme + "-narrow-draft-refocused", in: app, wide: false, focused: true)

        XCUIDevice.shared.orientation = .landscapeLeft
        try wait("Landscape window") { app.frame.width > app.frame.height }
        try assertDraft(in: app)
        try checkGeometry(in: app, wide: true, focused: true)
        try capture(theme + "-wide-draft-focused", in: app, wide: true, focused: true)

        // A multiline editor and keyboard leave no visible message row in short landscape.
        // Dismiss through the same real timeline gesture in portrait, then capture wide idle.
        XCUIDevice.shared.orientation = .portrait
        try wait("Portrait window for dismissal") { app.frame.height > app.frame.width }
        try blur(in: app)
        try assertDraft(in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        try wait("Landscape idle window") { app.frame.width > app.frame.height }
        try assertDraft(in: app)
        try checkGeometry(in: app, wide: true, focused: false)
        try capture(theme + "-wide-draft-idle", in: app, wide: true, focused: false)

        try attach(["kind": "compact-composer-scene-coverage", "role": role, "theme": theme,
                    "scenes": scenes, "passed": true, "connection_timeout_retries": connectionTimeoutRetries,
                    "checks": ["narrow-idle-placement", "focus-restores-writing-width", "draft-survives-blur",
                               "draft-survives-refocus", "rotation-preserves-draft", "wide-layout-remains-inline"],
                    "boundary": "Native iPhone Simulator; no physical-device or hardware-pointer claim."],
                   name: role + "-" + theme + "-scene-coverage")
    }

    private func connect() throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let server = try XCTUnwrap(Bundle(for: Self.self).object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        try replace(app.textFields["server-address"], with: server)
        try replace(app.textFields["device-name"], with: "Composer review iPhone")
        XCTAssertEqual(app.textFields["server-address"].value as? String, server)
        let menu = app.buttons["open-menu"], error = app.staticTexts["access-error"]
        for attempt in 0..<2 {
            try tap(app.buttons["connect-device"])
            if attempt > 0 {
                try wait("Previous connection error clears", timeout: 10) { !error.exists || menu.exists }
            }
            try wait("Native connection result", timeout: 90) { menu.exists || error.exists }
            if menu.exists { break }
            guard attempt == 0 && error.label == "The request timed out." else {
                XCTFail("Connection failed: \(error.label)"); throw Failure.postcondition
            }
            // A single native retry is allowed only for the observed fixture transport timeout.
            // Composer assertions and captures are never retried or relaxed.
            connectionTimeoutRetries += 1
        }
        try require(menu)
        try require(app.textViews["message-input"])
        try require(app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", "Harbor beta")).firstMatch)
        return app
    }

    private func blur(in app: XCUIApplication) throws {
        let row = app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", "Harbor beta")).firstMatch
        try tap(row)
        try wait("Keyboard dismissed") { !app.keyboards.firstMatch.exists }
    }

    private func checkGeometry(in app: XCUIApplication, wide: Bool, focused: Bool) throws {
        let field = app.textViews["message-input"]
        let attach = app.buttons["attach-file"], send = app.buttons["send-message"]
        try require(field); try require(attach); try require(send)
        let inline = wide || (role == "after" && !focused)
        try wait("Composer reaches expected row arrangement") {
            let editor = field.frame, leading = attach.frame, trailing = send.frame
            if inline {
                return editor.width > 0 && editor.minX >= leading.maxX
                    && editor.maxX <= trailing.minX
                    && abs(editor.maxY - trailing.maxY) <= 2
            }
            return editor.width > 0 && editor.maxY + 8 <= min(leading.minY, trailing.minY)
        }
        let editor = field.frame, leading = attach.frame, trailing = send.frame
        XCTAssertGreaterThanOrEqual(leading.width, 44)
        XCTAssertGreaterThanOrEqual(leading.height, 44)
        XCTAssertGreaterThanOrEqual(trailing.width, 44)
        XCTAssertGreaterThanOrEqual(trailing.height, 44)
        XCTAssertFalse(editor.intersects(leading))
        XCTAssertFalse(editor.intersects(trailing))
        XCTAssertTrue(app.frame.contains(editor))
        if focused {
            try wait("Keyboard visible") { app.keyboards.firstMatch.exists }
        } else {
            XCTAssertFalse(app.keyboards.firstMatch.exists)
        }
    }

    private func assertDraft(in app: XCUIApplication) throws {
        let field = app.textViews["message-input"]
        try require(field)
        XCTAssertEqual(field.value as? String, draft)
        XCTAssertTrue(app.buttons["send-message"].isEnabled)
    }

    private func capture(_ name: String, in app: XCUIApplication, wide: Bool, focused: Bool) throws {
        let fullName = role + "-" + name, screenshot = XCUIScreen.main.screenshot()
        let shot = XCTAttachment(screenshot: screenshot)
        shot.name = fullName; shot.lifetime = .keepAlways; add(shot)
        let nativeImage = try XCTUnwrap(UIImage(data: screenshot.pngRepresentation))
        let image = try XCTUnwrap(nativeImage.cgImage)
        let rotated = [UIImage.Orientation.left, .right, .leftMirrored, .rightMirrored].contains(nativeImage.imageOrientation)
        let displayedPixels = rotated ? [image.height, image.width] : [image.width, image.height]
        let window = app.frame
        func rect(_ value: CGRect) -> [String: CGFloat] {
            ["x": value.minX, "y": value.minY, "width": value.width, "height": value.height]
        }
        try attach(["kind": "compact-composer-frame", "role": role, "screenshot_name": fullName,
                    "appearance": name.hasPrefix("dark-") ? "dark" : "light",
                    "viewport": ["kind": "window_points", "width": window.width, "height": window.height],
                    "screenshot_pixels": [image.width, image.height],
                    "displayed_screenshot_pixels": displayedPixels,
                    "image_orientation": nativeImage.imageOrientation.rawValue,
                    "editor": rect(app.textViews["message-input"].frame),
                    "attach": rect(app.buttons["attach-file"].frame),
                    "send": rect(app.buttons["send-message"].frame),
                    "expected_inline": wide || (role == "after" && !focused),
                    "keyboard_present": app.keyboards.firstMatch.exists,
                    "expected_keyboard": focused,
                    "draft_preserved": name.contains("draft") ? (app.textViews["message-input"].value as? String == draft) : true,
                    "renderer": "XCUIScreen.main.screenshot on production iPhone Simulator"],
                   name: fullName + "-frame")
        // The full native screen must match the current window orientation. Cropping the
        // application element can truncate a landscape screen before applying its EXIF rotation.
        XCTAssertEqual(Double(displayedPixels[0]) / Double(displayedPixels[1]),
                       Double(window.width / window.height), accuracy: 0.01)
        scenes[name] = "captured"
    }

    private enum Failure: Error { case missing, disabled, postcondition }

    private func require(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        guard element.waitForExistence(timeout: timeout) else {
            XCTFail("Missing element: \(element)"); throw Failure.missing
        }
    }

    private func wait(_ description: String, timeout: TimeInterval = 10, until condition: @escaping () -> Bool) throws {
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in condition() }, object: nil)
        guard XCTWaiter.wait(for: [expected], timeout: timeout) == .completed else {
            XCTFail(description); throw Failure.postcondition
        }
    }

    private func tap(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        try require(element, timeout: timeout)
        guard element.isEnabled else {
            XCTFail("Disabled input target: \(element)"); throw Failure.disabled
        }
        lastInteraction = ["kind": "native-element-tap", "identifier": element.identifier,
                           "label": element.label, "frame": NSCoder.string(for: element.frame),
                           "hittable_before_tap": element.isHittable]
        // XCTest may reveal the real native control before activating it.
        element.tap()
    }

    private func replace(_ field: XCUIElement, with value: String) throws {
        try tap(field)
        let existing = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing) + value)
    }

    private func attach(_ value: [String: Any], name: String) throws {
        let item = XCTAttachment(data: try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]), uniformTypeIdentifier: "public.json")
        item.name = name; item.lifetime = .keepAlways; add(item)
    }
}
