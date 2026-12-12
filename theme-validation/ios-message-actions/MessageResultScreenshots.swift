import XCTest
import UIKit

/// Fork-only helper. Every view belongs to production; the fixture is a disposable loopback server.
@MainActor final class MessageResultScreenshots: XCTestCase {
    private let role = "__FERRY_ROLE__"
    private let alpha = "Harbor alpha", beta = "Harbor beta", file = "harbor-checklist.txt"
    private let draft = "Keep this draft while browsing results."
    private var scenes: [String: String] = [:]
    override func setUpWithError() throws { continueAfterFailure = false }
    @MainActor override func tearDown() async throws {
        let app = XCUIApplication()
        guard app.state == .runningForeground else { return }
        let phase = name.contains("Dark") ? "dark" : name.contains("Scope") ? "scope" : "light"
        let diagnostic = role + "-" + phase + "-diagnostic"
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = diagnostic; shot.lifetime = .keepAlways; add(shot)
        try attach(["kind": "result-ui-diagnostic", "role": role, "test_method": name,
                    "failures_before_teardown": testRun?.failureCount ?? -1,
                    "keyboard_present": app.keyboards.firstMatch.exists,
                    "accessibility_tree": app.debugDescription], name: diagnostic + "-state")
        app.terminate()
    }

    func testLightResultActions() throws { try resultJourney(theme: "light") }
    func testDarkResultActions() throws { try resultJourney(theme: "dark") }

    private func resultJourney(theme: String) throws {
        let app = try connect()
        for context in ["favorites", "search", "tags", "types"] {
            try open(context, in: app)
            let row = context == "types" ? fileMessage(in: app) : message(alpha, in: app)
            try reveal(row, in: app)
            try capture(theme + "-" + context + "-list", in: app)
            if role == "after" {
                row.press(forDuration: 1)
                try require(app.buttons["select-message-from-menu"])
                try require(app.buttons["forward-message"])
                try require(app.buttons["recall-message"])
                if context != "types" {
                    try require(app.buttons["copy-message"])
                    try require(app.buttons["edit-message"])
                    try require(app.buttons["Reply"].firstMatch)
                } else {
                    try require(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save original file'")).firstMatch)
                    XCTAssertFalse(app.buttons["copy-message"].exists)
                }
                XCTAssertFalse(app.buttons["cancel-selection"].exists, "A context menu does not select or navigate.")
                try capture(theme + "-" + context + "-menu", in: app)
                app.buttons["select-message-from-menu"].tap()
                try require(app.buttons["cancel-selection"])
                let chosen = selection(context == "types" ? file : alpha, in: app)
                try require(chosen)
                XCTAssertTrue(chosen.isSelected, "The menu selects its original.")
                XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND selected == true")).count, 1)
                try require(app.buttons["selection-actions"])
                XCTAssertTrue(app.buttons["selection-actions"].label.contains("1 selected"))
                let go = app.buttons["Go to message"].firstMatch
                try require(go); XCTAssertFalse(go.isEnabled)
                try capture(theme + "-" + context + "-selection", in: app)
                app.buttons["selection-actions"].tap()
                try require(app.buttons["copy-selected"])
                if context == "types" {
                    XCTAssertFalse(app.buttons["copy-selected"].isEnabled, "Copy must not omit a selected file.")
                    dismissMenu(in: app)
                } else {
                    XCTAssertTrue(app.buttons["copy-selected"].isEnabled)
                    app.buttons["copy-selected"].tap()
                    XCTAssertTrue(app.buttons["selection-actions"].label.contains("Copied 1 messages"))
                }
                app.buttons["recall-selected"].tap()
                try require(app.buttons["Delete"].firstMatch)
                try tapVisible("Cancel", in: app)
                try require(chosen); XCTAssertTrue(chosen.isSelected)
                app.buttons["cancel-selection"].tap()
                try requireGone(app.buttons["cancel-selection"])
                try require(row)
            }
            try close(context, in: app)
            try assertDraft(in: app)
        }
        try attach(["kind": "result-scene-coverage", "role": role, "theme": theme, "scenes": scenes, "passed": true,
                    "boundary": "SwiftUI contextMenu exercised by long press; external mouse hardware is not simulated."],
                   name: role + "-" + theme + "-scene-coverage")
    }

    /// A fresh fixture checks self-removal, source changes, local editing and explicit Reply.
    func testScopeMutationsAndDraftPreservation() throws {
        guard role == "after" else { XCTFail("This method belongs to After."); return }
        let app = try connect()
        try open("favorites", in: app); try select(alpha, in: app)
        app.buttons["selection-actions"].tap()
        try require(app.buttons["favorite-selected"]); app.buttons["favorite-selected"].tap()
        try require(app.navigationBars["Remove from favorites"])
        app.buttons["Apply"].tap()
        try require(app.buttons["Remove favorites"]); app.buttons["Remove favorites"].tap()
        try require(app.staticTexts["1 of 1 confirmed."], timeout: 15)
        try capture("light-favorites-unfavorite-receipt", in: app)
        app.navigationBars["Remove from favorites"].buttons["Done"].tap()
        try require(app.buttons["cancel-selection"])
        XCTAssertFalse(selection(alpha, in: app).exists)
        XCTAssertFalse(app.buttons["selection-actions"].isEnabled)
        app.buttons["cancel-selection"].tap()
        try close("favorites", in: app); try assertDraft(in: app)

        try open("search", in: app); try select(alpha, in: app)
        let query = app.textFields["Message text, link or filename"]
        try reveal(query, in: app, earlier: true)
        replace(query, with: "Unrelated")
        try requireGone(app.buttons["cancel-selection"])
        query.typeText("\n")
        try require(message("Unrelated original", in: app))
        XCTAssertFalse(message(alpha, in: app).exists)
        try capture("light-search-query-retired", in: app)
        try close("search", in: app); try assertDraft(in: app)

        try open("tags", in: app); try select(alpha, in: app)
        app.buttons["selection-actions"].tap(); app.buttons["tag-selected"].tap()
        try require(app.navigationBars["Tags"])
        let work = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'selected-tag-' AND label CONTAINS 'Work'")).firstMatch
        try requireHittable(work); work.tap()
        try require(app.buttons["Remove from all selected"]); app.buttons["Remove from all selected"].tap()
        try require(app.staticTexts["1 of 1 confirmed."], timeout: 15)
        try capture("light-tags-removal-receipt", in: app)
        app.navigationBars["Tags"].buttons["Done"].tap()
        try require(app.buttons["cancel-selection"])
        XCTAssertFalse(selection(alpha, in: app).exists)
        XCTAssertFalse(app.buttons["selection-actions"].isEnabled)
        app.buttons["cancel-selection"].tap()
        try close("tags", in: app); try assertDraft(in: app)

        try open("search", in: app)
        try reveal(message(beta, in: app), in: app)
        message(beta, in: app).press(forDuration: 1)
        app.buttons["edit-message"].tap()
        try require(app.textViews["edit-message-text"])
        replace(app.textViews["edit-message-text"], with: "Unsaved result edit")
        app.navigationBars["Edit text"].buttons["Cancel"].tap()
        try requireGone(app.textViews["edit-message-text"])
        try require(app.navigationBars["Search"]); try require(message(beta, in: app))
        message(beta, in: app).press(forDuration: 1)
        try require(app.buttons["Reply"].firstMatch); app.buttons["Reply"].firstMatch.tap()
        try requireGone(app.navigationBars["Search"]); try require(app.buttons["Cancel reply"])
        try assertDraft(in: app)
        try capture("light-search-explicit-reply", in: app)
        app.buttons["Cancel reply"].tap(); try assertDraft(in: app)
        try attach(["kind": "result-scope-journey", "role": role, "passed": true,
                    "checks": ["unfavorite-removes-only-selected-result", "own-ack-retained", "query-retires-selection",
                               "tag-removal-prunes-selection", "edit-cancel-stays-in-results", "reply-explicitly-navigates",
                               "composer-draft-preserved"]], name: role + "-scope-journey")
    }

    private func connect() throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let server = try XCTUnwrap(Bundle(for: Self.self).object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        try require(app.textFields["server-address"])
        replace(app.textFields["server-address"], with: server)
        replace(app.textFields["device-name"], with: "Result actions iPhone")
        app.buttons["connect-device"].tap()
        try require(app.buttons["open-menu"], timeout: 20)
        try require(app.textViews["message-input"])
        replace(app.textViews["message-input"], with: draft)
        app.buttons["open-menu"].tap()
        try require(app.buttons["close-menu"]); app.buttons["close-menu"].tap()
        try requireGone(app.buttons["close-menu"])
        // Closing navigation may restore the composer's focus. Its draft, not keyboard dismissal,
        // is the invariant required before entering a result surface.
        try assertDraft(in: app)
        return app
    }

    private func open(_ context: String, in app: XCUIApplication) throws {
        switch context {
        case "favorites":
            try requireHittable(app.buttons["Favorites"].firstMatch)
            app.buttons["Favorites"].firstMatch.tap()
            try require(app.navigationBars["Favorites"])
            try require(message(alpha, in: app), timeout: 15)
        case "search":
            app.buttons["Search"].firstMatch.tap()
            let query = app.textFields["Message text, link or filename"]
            try require(query); replace(query, with: "Harbor"); query.typeText("\n")
            try require(message(alpha, in: app), timeout: 15)
        case "tags":
            try requireHittable(app.buttons["timeline-tag-filter"], timeout: 15)
            app.buttons["timeline-tag-filter"].tap()
            try require(app.buttons["Work"].firstMatch); app.buttons["Work"].firstMatch.tap()
            dismissMenu(in: app)
            try require(message(alpha, in: app), timeout: 15)
        case "types":
            app.buttons["timeline-filter"].tap()
            try require(app.buttons["Files"].firstMatch); app.buttons["Files"].firstMatch.tap()
            dismissMenu(in: app)
            try require(fileMessage(in: app), timeout: 15)
        default: XCTFail("Unknown context"); throw Failure.missing
        }
    }
    private func close(_ context: String, in app: XCUIApplication) throws {
        if context == "favorites" || context == "search" {
            try requireHittable(app.buttons["Back to timeline"])
            app.buttons["Back to timeline"].tap()
            try requireGone(app.navigationBars[context == "favorites" ? "Favorites" : "Search"])
        } else {
            let filter = app.buttons[context == "tags" ? "timeline-tag-filter" : "timeline-filter"]
            try requireHittable(filter); filter.tap()
            let all = app.buttons[context == "tags" ? "All tags" : "All"].firstMatch
            try require(all); all.tap(); dismissMenu(in: app)
        }
        try requireHittable(app.buttons["open-menu"]); try assertDraft(in: app)
    }
    private func select(_ text: String, in app: XCUIApplication) throws {
        let row = message(text, in: app)
        try reveal(row, in: app); row.press(forDuration: 1)
        try require(app.buttons["select-message-from-menu"]); app.buttons["select-message-from-menu"].tap()
        try require(app.buttons["cancel-selection"])
        XCTAssertTrue(selection(text, in: app).isSelected)
    }
    private func message(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", text)).firstMatch
    }
    private func fileMessage(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'message-file-name' AND label == %@", file)).firstMatch
    }
    private func selection(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND label CONTAINS %@", text)).firstMatch
    }
    private func assertDraft(in app: XCUIApplication) throws {
        try require(app.textViews["message-input"])
        XCTAssertEqual(app.textViews["message-input"].value as? String, draft)
    }
    private func dismissMenu(in app: XCUIApplication) { app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.70)).tap() }
    private func tapVisible(_ label: String, in app: XCUIApplication) throws {
        let target = app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex.first { $0.isHittable }
        try XCTUnwrap(target).tap()
    }
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, earlier: Bool = false) throws {
        for _ in 0..<7 {
            if element.exists && element.isHittable { return }
            if earlier { app.swipeDown() } else { app.swipeUp() }
        }
        try requireHittable(element)
    }
    private enum Failure: Error { case missing, notHittable, remained }
    private func require(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        guard element.waitForExistence(timeout: timeout) else { XCTFail("Missing element: \(element)"); throw Failure.missing }
    }
    private func requireHittable(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        try require(element, timeout: timeout)
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in element.isHittable }, object: element)
        guard XCTWaiter.wait(for: [ready], timeout: timeout) == .completed else { XCTFail("Not hittable: \(element)"); throw Failure.notHittable }
    }
    private func requireGone(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in !element.exists }, object: element)
        guard XCTWaiter.wait(for: [gone], timeout: timeout) == .completed else { XCTFail("Remained: \(element)"); throw Failure.remained }
    }
    private func replace(_ field: XCUIElement, with value: String) {
        field.tap()
        let existing = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing) + value)
    }
    private func capture(_ name: String, in app: XCUIApplication) throws {
        let screenshot = app.screenshot(), fullName = role + "-" + name
        let shot = XCTAttachment(screenshot: screenshot)
        shot.name = fullName; shot.lifetime = .keepAlways; add(shot)
        let image = try XCTUnwrap(UIImage(data: screenshot.pngRepresentation)?.cgImage)
        let frame = app.frame
        try attach(["kind": "result-scene-frame", "role": role, "screenshot_name": fullName,
                    "appearance": name.hasPrefix("dark-") ? "dark" : "light",
                    "viewport": ["kind": "window_points", "width": frame.width, "height": frame.height],
                    "screenshot_pixels": [image.width, image.height],
                    "renderer": "XCUIApplication.screenshot on production iPhone Simulator"], name: fullName + "-frame")
        scenes[name] = "captured"
    }
    private func attach(_ value: [String: Any], name: String) throws {
        let item = XCTAttachment(data: try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys]), uniformTypeIdentifier: "public.json")
        item.name = name; item.lifetime = .keepAlways; add(item)
    }
}
