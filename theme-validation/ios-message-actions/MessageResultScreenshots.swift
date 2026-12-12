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
            let owner = try open(context, in: app)
            let row = context == "types" ? fileMessage(in: owner) : message(alpha, in: owner)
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
                XCTAssertFalse(owner.buttons["cancel-selection"].exists, "A context menu does not select or navigate.")
                try capture(theme + "-" + context + "-menu", in: app)
                app.buttons["select-message-from-menu"].tap()
                try require(owner.buttons["cancel-selection"])
                let chosen = selection(context == "types" ? file : alpha, in: owner)
                try require(chosen)
                XCTAssertTrue(chosen.isSelected, "The menu selects its original.")
                XCTAssertEqual(owner.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND selected == true")).count, 1)
                try require(owner.buttons["selection-actions"])
                XCTAssertTrue(owner.buttons["selection-actions"].label.contains("1 selected"))
                let go = owner.buttons["Go to message"].firstMatch
                try require(go); XCTAssertFalse(go.isEnabled)
                try capture(theme + "-" + context + "-selection", in: app)
                owner.buttons["selection-actions"].tap()
                try require(app.buttons["copy-selected"])
                if context == "types" {
                    XCTAssertFalse(app.buttons["copy-selected"].isEnabled, "Copy must not omit a selected file.")
                    dismissMenu(in: app)
                } else {
                    XCTAssertTrue(app.buttons["copy-selected"].isEnabled)
                    app.buttons["copy-selected"].tap()
                    XCTAssertTrue(owner.buttons["selection-actions"].label.contains("Copied 1 messages"))
                }
                owner.buttons["recall-selected"].tap()
                try cancelDeleteConfirmation(in: app)
                try require(chosen); XCTAssertTrue(chosen.isSelected)
                XCTAssertEqual(owner.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND selected == true")).count, 1)
                try require(row)
                owner.buttons["cancel-selection"].tap()
                try requireGone(owner.buttons["cancel-selection"])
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
        let favorites = try open("favorites", in: app); try select(alpha, in: app, owner: favorites)
        favorites.buttons["selection-actions"].tap()
        try require(app.buttons["favorite-selected"]); app.buttons["favorite-selected"].tap()
        try require(app.navigationBars["Remove from favorites"])
        app.buttons["Apply"].tap()
        try require(app.buttons["Remove favorites"]); app.buttons["Remove favorites"].tap()
        try require(app.staticTexts["1 of 1 confirmed."], timeout: 15)
        try capture("light-favorites-unfavorite-receipt", in: app)
        app.navigationBars["Remove from favorites"].buttons["Done"].tap()
        try require(favorites.buttons["cancel-selection"])
        XCTAssertFalse(selection(alpha, in: favorites).exists)
        XCTAssertFalse(favorites.buttons["selection-actions"].isEnabled)
        favorites.buttons["cancel-selection"].tap()
        try close("favorites", in: app); try assertDraft(in: app)

        let search = try open("search", in: app); try select(alpha, in: app, owner: search)
        let query = search.textFields["Message text, link or filename"]
        try reveal(query, in: app, earlier: true)
        replace(query, with: "Unrelated")
        try requireGone(search.buttons["cancel-selection"])
        query.typeText("\n")
        try require(message("Unrelated original", in: search))
        XCTAssertFalse(message(alpha, in: search).exists)
        try capture("light-search-query-retired", in: app)
        try close("search", in: app); try assertDraft(in: app)

        let tags = try open("tags", in: app); try select(alpha, in: app, owner: tags)
        tags.buttons["selection-actions"].tap(); app.buttons["tag-selected"].tap()
        try require(app.navigationBars["Tags"])
        let work = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'selected-tag-' AND label CONTAINS 'Work'")).firstMatch
        try requireHittable(work); work.tap()
        try require(app.buttons["Remove from all selected"]); app.buttons["Remove from all selected"].tap()
        try require(app.staticTexts["1 of 1 confirmed."], timeout: 15)
        try capture("light-tags-removal-receipt", in: app)
        app.navigationBars["Tags"].buttons["Done"].tap()
        try require(tags.buttons["cancel-selection"])
        XCTAssertFalse(selection(alpha, in: tags).exists)
        XCTAssertFalse(tags.buttons["selection-actions"].isEnabled)
        tags.buttons["cancel-selection"].tap()
        try close("tags", in: app); try assertDraft(in: app)

        let replies = try open("search", in: app)
        try reveal(message(beta, in: replies), in: app)
        message(beta, in: replies).press(forDuration: 1)
        app.buttons["edit-message"].tap()
        try require(app.textViews["edit-message-text"])
        replace(app.textViews["edit-message-text"], with: "Unsaved result edit")
        app.navigationBars["Edit text"].buttons["Cancel"].tap()
        try requireGone(app.textViews["edit-message-text"])
        try require(app.navigationBars["Search"]); try require(message(beta, in: replies))
        message(beta, in: replies).press(forDuration: 1)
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

    /// Use the presented result owner, never a matching row or toolbar behind its sheet.
    private func presentedResults(_ title: String, in app: XCUIApplication) throws -> XCUIElement {
        try require(app.navigationBars[title])
        let ancestors = app.otherElements.containing(.navigationBar, identifier: title).allElementsBoundByIndex
        let owner = try XCTUnwrap(ancestors.last, "Missing presented result owner: \(title)")
        XCTAssertEqual(owner.navigationBars.count, 1, "The owner must contain only its result navigation.")
        XCTAssertEqual(owner.scrollViews.count, 1, "The owner must exclude the timeline behind the sheet.")
        return owner
    }

    private func open(_ context: String, in app: XCUIApplication) throws -> XCUIElement {
        let owner: XCUIElement
        switch context {
        case "favorites":
            try requireHittable(app.buttons["Favorites"].firstMatch)
            app.buttons["Favorites"].firstMatch.tap()
            owner = try presentedResults("Favorites", in: app)
        case "search":
            app.buttons["Search"].firstMatch.tap()
            owner = try presentedResults("Search", in: app)
            let query = owner.textFields["Message text, link or filename"]
            try require(query); replace(query, with: "Harbor"); query.typeText("\n")
        case "tags":
            try requireHittable(app.buttons["timeline-tag-filter"], timeout: 15)
            app.buttons["timeline-tag-filter"].tap()
            try require(app.buttons["Work"].firstMatch); app.buttons["Work"].firstMatch.tap()
            dismissMenu(in: app)
            owner = app // Inline filters replace the timeline rows; they do not present a sheet.
        case "types":
            app.buttons["timeline-filter"].tap()
            try require(app.buttons["Files"].firstMatch); app.buttons["Files"].firstMatch.tap()
            dismissMenu(in: app)
            owner = app
        default: XCTFail("Unknown context"); throw Failure.missing
        }
        try require(context == "types" ? fileMessage(in: owner) : message(alpha, in: owner), timeout: 15)
        return owner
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
    private func select(_ text: String, in app: XCUIApplication, owner: XCUIElement) throws {
        let row = message(text, in: owner)
        try reveal(row, in: app); row.press(forDuration: 1)
        try require(app.buttons["select-message-from-menu"]); app.buttons["select-message-from-menu"].tap()
        try require(owner.buttons["cancel-selection"])
        XCTAssertTrue(selection(text, in: owner).isSelected)
    }
    private func message(_ text: String, in owner: XCUIElement) -> XCUIElement {
        owner.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", text)).firstMatch
    }
    private func fileMessage(in owner: XCUIElement) -> XCUIElement {
        owner.staticTexts.matching(NSPredicate(format: "identifier == 'message-file-name' AND label == %@", file)).firstMatch
    }
    private func selection(_ text: String, in owner: XCUIElement) -> XCUIElement {
        owner.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND label CONTAINS %@", text)).firstMatch
    }
    private func assertDraft(in app: XCUIApplication) throws {
        try require(app.textViews["message-input"])
        XCTAssertEqual(app.textViews["message-input"].value as? String, draft)
    }
    private func dismissMenu(in app: XCUIApplication) { app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.70)).tap() }
    private func cancelDeleteConfirmation(in app: XCUIApplication) throws {
        let confirmation = app.sheets["Delete 1 selected message from all devices?"]
        let delete = confirmation.buttons["Delete"]
        try requireHittable(delete)
        let cancel = confirmation.buttons["Cancel"]
        if cancel.exists {
            try requireHittable(cancel); cancel.tap()
        } else {
            // A native popover omits Cancel and supplies an accessible outside-dismiss region.
            let dismiss = app.otherElements["PopoverDismissRegion"]
            try requireHittable(dismiss); dismiss.tap()
        }
        try requireGone(delete)
        try requireGone(confirmation)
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
