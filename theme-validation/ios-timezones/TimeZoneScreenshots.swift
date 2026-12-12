import XCTest
import UIKit

/// Fork-only helper. Every screenshot comes from the pinned production app on the same native fixture.
@MainActor final class TimeZoneScreenshots: XCTestCase {
    private let role = "__FERRY_ROLE__"
    private var scenes: [String: String] = [:]
    private var lastInteraction = ""
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor override func tearDown() async throws {
        let app = XCUIApplication()
        guard app.state == .runningForeground else { return }
        let theme = name.contains("Dark") ? "dark" : "light"
        let name = role + "-" + theme + "-diagnostic"
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        item.name = name; item.lifetime = .keepAlways; add(item)
        try attach(["kind": "time-zone-diagnostic", "role": role, "last_interaction": lastInteraction,
                    "failures_before_teardown": testRun?.failureCount ?? -1,
                    "accessibility_tree": app.debugDescription], name: name + "-state")
        app.terminate()
    }

    func testLightTimeZones() throws { try journey(theme: "light") }
    func testDarkTimeZones() throws { try journey(theme: "dark") }

    private func journey(theme: String) throws {
        XCUIDevice.shared.orientation = .portrait
        let app = try connect()
        // UTC timeline and device-date pairs retain their original native run provenance.
        // This follow-up only repeats navigation that depends on opening Settings.
        try assertTimes(["12:15", "6:59", "7:00"], in: app)
        try openSettings(in: app)
        try align(app.staticTexts["Interface language: English"], in: app)
        try capture(theme + "-paired-settings-insertion", in: app, display: "UTC", paired: true)

        if role == "after" {
            try settingsBlock(in: app)
            try wait("Default timezone finishes reading") { app.buttons["time-zone-save"].exists && !app.progressIndicators.firstMatch.exists }
            XCTAssertEqual(app.switches["time-zone-custom"].value as? String, "0")
            try capture(theme + "-settings-default", in: app, display: "UTC")
            try choose("America/New_York", search: "New York", row: "time-zone-default",
                       capture: theme + "-picker-default", in: app)
            try tap(app.buttons["time-zone-save"])
            try wait("Server acknowledges the explicit timezone change") {
                app.staticTexts["time-zone-feedback"].exists &&
                    app.staticTexts["time-zone-feedback"].label.contains("Default timezone saved.")
            }
            try settingsBlock(in: app)
            try capture(theme + "-settings-server-new-york", in: app, display: "America/New_York")
            try backToTimeline(in: app)
            try assertTimes(["7:15", "1:59", "3:00"], in: app)
            try capture(theme + "-timeline-server-new-york", in: app, display: "America/New_York")
            try tap(app.buttons["Favorites"])
            try require(app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label CONTAINS %@", "Harbor midnight")).firstMatch)
            try assertTimes(["7:15", "1:59", "3:00"], in: app)
            try capture(theme + "-favorites-server-new-york", in: app, display: "America/New_York")
            try tap(app.buttons["Back to timeline"])
            try openDevices(in: app)
            try require(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Connected Dec 11")).firstMatch)
            try capture(theme + "-devices-server-new-york", in: app, display: "America/New_York")
            try tap(app.buttons["Close"].firstMatch)

            try openSettings(in: app)
            try settingsBlock(in: app)
            try tap(app.switches["time-zone-custom"])
            try wait("Device override enabled") { app.switches["time-zone-custom"].value as? String == "1" }
            try choose("Asia/Tokyo", search: "Tokyo", row: "time-zone-device",
                       capture: theme + "-picker-device", in: app)
            try settingsBlock(in: app)
            try capture(theme + "-settings-device-tokyo", in: app, display: "Asia/Tokyo")
            try backToTimeline(in: app)
            try assertTimes(["9:15", "3:59", "4:00"], in: app)
            app.terminate(); app.launch()
            try require(app.buttons["open-menu"], timeout: 90)
            try assertTimes(["9:15", "3:59", "4:00"], in: app)
            try capture(theme + "-timeline-device-tokyo", in: app, display: "Asia/Tokyo")
            try openSettings(in: app)
            try settingsBlock(in: app)
            XCTAssertEqual(app.switches["time-zone-custom"].value as? String, "1")
            try tap(app.switches["time-zone-custom"])
            try wait("Follows the server again") { app.switches["time-zone-custom"].value as? String == "0" }
            try capture(theme + "-settings-follow-server", in: app, display: "America/New_York")
            XCTAssertFalse(app.buttons["time-zone-device"].exists)
            try backToTimeline(in: app)
            try assertTimes(["7:15", "1:59", "3:00"], in: app)
        }
        try attach(["kind": "time-zone-scene-coverage", "role": role, "theme": theme, "scenes": scenes, "passed": true, "capture_scope": "settings-follow-up",
                    "checks": role == "after" ? ["shared-default-save", "DST-gap", "midnight-device-date",
                        "favorites-display", "searchable-IANA-picker", "local-override", "override-persists-relaunch",
                        "override-off-follows-server"] : ["settings-insertion-point"],
                    "boundary": "Native Simulator evidence, not physical-device acceptance."],
                   name: role + "-" + theme + "-scene-coverage")
    }

    private func connect() throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["TZ"] = "UTC"
        app.launch()
        let server = try XCTUnwrap(Bundle(for: Self.self).object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        try replace(app.textFields["server-address"], with: server)
        try replace(app.textFields["device-name"], with: "Time display review iPhone")
        try tap(app.buttons["connect-device"])
        try wait("Real fixture connection", timeout: 90) { app.buttons["open-menu"].exists || app.staticTexts["access-error"].exists }
        try require(app.buttons["open-menu"])
        try require(app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label CONTAINS %@", "Harbor midnight")).firstMatch)
        return app
    }

    private func openSettings(in app: XCUIApplication) throws {
        try tap(app.buttons["open-menu"])
        // The menu begins at its medium detent. SwiftUI virtualizes rows below the visible list.
        try reveal(app.buttons["open-settings"], in: app)
        try tap(app.buttons["open-settings"])
        try require(app.navigationBars["Settings"])
    }

    private func openDevices(in app: XCUIApplication) throws {
        try tap(app.buttons["open-menu"])
        try reveal(app.buttons["Devices"], in: app)
        try tap(app.buttons["Devices"])
        try require(app.navigationBars["Devices"])
    }

    private func backToTimeline(in app: XCUIApplication) throws {
        let navigation = app.navigationBars["Settings"]
        try tap(navigation.buttons.element(boundBy: 0))
        try require(app.buttons["open-menu"])
    }

    private func settingsBlock(in app: XCUIApplication) throws {
        try align(app.descendants(matching: .any)["time-zone-default"].firstMatch, in: app, y: 180)
        try require(app.switches["time-zone-custom"])
    }

    private func choose(_ identifier: String, search: String, row: String, capture name: String,
                        in app: XCUIApplication) throws {
        let field = app.descendants(matching: .any)[row].firstMatch
        try reveal(field, in: app); try tap(field)
        let searchField = app.searchFields.firstMatch
        try tap(searchField); searchField.typeText(search)
        let option = app.descendants(matching: .any)["time-zone-option:" + identifier].firstMatch
        try require(option)
        try capture(name, in: app, display: "picker")
        try tap(option)
        try require(app.navigationBars["Settings"])
    }

    private func assertTimes(_ values: [String], in app: XCUIApplication) throws {
        for value in values {
            try require(app.staticTexts.matching(NSPredicate(format: "identifier != 'message-text' AND label CONTAINS %@", value)).firstMatch)
        }
    }

    private func capture(_ name: String, in app: XCUIApplication, display: String, paired: Bool = false) throws {
        let fullName = role + "-" + name, screenshot = XCUIScreen.main.screenshot()
        let shot = XCTAttachment(screenshot: screenshot)
        shot.name = fullName; shot.lifetime = .keepAlways; add(shot)
        let image = try XCTUnwrap(UIImage(data: screenshot.pngRepresentation)?.cgImage)
        try attach(["kind": "time-zone-frame", "role": role, "screenshot_name": fullName,
                    "appearance": name.hasPrefix("dark-") ? "dark" : "light",
                    "comparison_pair": paired, "expected_display_zone": display,
                    "viewport": ["width": app.frame.width, "height": app.frame.height],
                    "screenshot_pixels": [image.width, image.height],
                    "test_process_time_zone": TimeZone.current.identifier,
                    "keyboard_present": app.keyboards.firstMatch.exists,
                    "renderer": "XCUIScreen.main.screenshot; original production source"],
                   name: fullName + "-frame")
        scenes[name] = "captured"
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) throws {
        for _ in 0..<15 {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
        }
        try require(element)
        XCTAssertTrue(element.isHittable)
    }

    private func align(_ element: XCUIElement, in app: XCUIApplication, y: CGFloat = 180) throws {
        try reveal(element, in: app)
        let shift = min(max(element.frame.minY - y, -250), 400)
        if abs(shift) > 20 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -shift)))
        }
        try require(element)
    }

    private enum Failure: Error { case missing, disabled, postcondition }
    private func require(_ element: XCUIElement, timeout: TimeInterval = 10) throws {
        guard element.waitForExistence(timeout: timeout) else {
            XCTFail("Missing element: \(element)"); throw Failure.missing
        }
    }
    private func wait(_ description: String, timeout: TimeInterval = 15, until condition: @escaping () -> Bool) throws {
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in condition() }, object: nil)
        guard XCTWaiter.wait(for: [expected], timeout: timeout) == .completed else {
            XCTFail(description); throw Failure.postcondition
        }
    }
    private func tap(_ element: XCUIElement) throws {
        try require(element)
        guard element.isEnabled else { XCTFail("Disabled target: \(element)"); throw Failure.disabled }
        lastInteraction = "\(element.identifier) \(element.label)"
        element.tap()
    }
    private func replace(_ field: XCUIElement, with value: String) throws {
        try tap(field)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: (field.value as? String)?.count ?? 0) + value)
    }
    private func attach(_ value: [String: Any], name: String) throws {
        let item = XCTAttachment(data: try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]),
                                 uniformTypeIdentifier: "public.json")
        item.name = name; item.lifetime = .keepAlways; add(item)
    }
}
