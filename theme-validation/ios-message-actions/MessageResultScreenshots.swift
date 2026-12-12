import XCTest
import UIKit

/// Fork-only helper. Every view belongs to production; the fixture is a disposable loopback server.
@MainActor final class MessageResultScreenshots: XCTestCase {
    private let role = "__FERRY_ROLE__"
    private let alpha = "Harbor alpha", beta = "Harbor beta", file = "harbor-checklist.txt"
    private let draft = "Keep this draft while browsing results."
    private var scenes: [String: String] = [:]
    private var lastInteraction: [String: Any] = [:]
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
                    "last_interaction": lastInteraction,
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
                try openContextMenu(on: row)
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
                try tap(app.buttons["select-message-from-menu"])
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
                try tap(owner.buttons["selection-actions"])
                try require(app.buttons["copy-selected"])
                if context == "types" {
                    XCTAssertFalse(app.buttons["copy-selected"].isEnabled, "Copy must not omit a selected file.")
                    dismissMenu(in: app)
                } else {
                    XCTAssertTrue(app.buttons["copy-selected"].isEnabled)
                    try tapNativeMenuAction(.copy, in: app)
                    try requireGone(app.buttons["copy-selected"])
                    try requireLabel(owner.buttons["selection-actions"], contains: "Copied 1 messages")
                }
                try tap(owner.buttons["recall-selected"])
                try cancelDeleteConfirmation(in: app)
                try require(chosen); XCTAssertTrue(chosen.isSelected)
                XCTAssertEqual(owner.buttons.matching(NSPredicate(format: "identifier == 'select-message' AND selected == true")).count, 1)
                try require(row)
                try tap(owner.buttons["cancel-selection"])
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
        try tap(favorites.buttons["selection-actions"])
        try require(app.buttons["favorite-selected"]); try tapNativeMenuAction(.favorite, in: app)
        try require(app.navigationBars["Remove from favorites"])
        try tap(app.navigationBars["Remove from favorites"].buttons["Apply"])
        try require(app.buttons["Remove favorites"]); try tap(app.buttons["Remove favorites"])
        try require(app.staticTexts["1 of 1 confirmed."], timeout: 15)
        try capture("light-favorites-unfavorite-receipt", in: app)
        try tap(app.navigationBars["Remove from favorites"].buttons["Done"])
        try require(favorites.buttons["cancel-selection"])
        XCTAssertFalse(selection(alpha, in: favorites).exists)
        XCTAssertFalse(favorites.buttons["selection-actions"].isEnabled)
        try tap(favorites.buttons["cancel-selection"])
        try close("favorites", in: app); try assertDraft(in: app)

        let search = try open("search", in: app); try select(alpha, in: app, owner: search)
        let query = search.textFields["Message text, link or filename"]
        try reveal(query, in: app, earlier: true)
        try replace(query, with: "Unrelated")
        try requireGone(search.buttons["cancel-selection"])
        query.typeText("\n")
        try require(message("Unrelated original", in: search))
        XCTAssertFalse(message(alpha, in: search).exists)
        try capture("light-search-query-retired", in: app)
        try close("search", in: app); try assertDraft(in: app)

        let tags = try open("tags", in: app); try select(alpha, in: app, owner: tags)
        try tap(tags.buttons["selection-actions"]); try tapNativeMenuAction(.tags, in: app)
        try require(app.navigationBars["Tags"])
        let work = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'selected-tag-' AND label CONTAINS 'Work'")).firstMatch
        try tap(work)
        try require(app.buttons["Remove from all selected"]); try tapNativeMenuAction(.removeTag, in: app)
        try require(app.staticTexts["1 of 1 confirmed."], timeout: 15)
        try capture("light-tags-removal-receipt", in: app)
        try tap(app.navigationBars["Tags"].buttons["Done"])
        try require(tags.buttons["cancel-selection"])
        XCTAssertFalse(selection(alpha, in: tags).exists)
        XCTAssertFalse(tags.buttons["selection-actions"].isEnabled)
        try tap(tags.buttons["cancel-selection"])
        try close("tags", in: app); try assertDraft(in: app)

        let replies = try open("search", in: app)
        try reveal(message(beta, in: replies), in: app)
        try openContextMenu(on: message(beta, in: replies))
        try tap(app.buttons["edit-message"])
        try require(app.textViews["edit-message-text"])
        try replace(app.textViews["edit-message-text"], with: "Unsaved result edit")
        try tap(app.navigationBars["Edit text"].buttons["Cancel"])
        try requireGone(app.textViews["edit-message-text"])
        try require(app.navigationBars["Search"]); try require(message(beta, in: replies))
        try openContextMenu(on: message(beta, in: replies))
        try require(app.buttons["Reply"].firstMatch); try tap(app.buttons["Reply"].firstMatch)
        try requireGone(app.navigationBars["Search"]); try require(app.buttons["Cancel reply"])
        try assertDraft(in: app)
        try capture("light-search-explicit-reply", in: app)
        try tap(app.buttons["Cancel reply"]); try assertDraft(in: app)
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
        try replace(app.textFields["server-address"], with: server)
        try replace(app.textFields["device-name"], with: "Result actions iPhone")
        try tap(app.buttons["connect-device"])
        try require(app.buttons["open-menu"], timeout: 20)
        try require(app.textViews["message-input"])
        try replace(app.textViews["message-input"], with: draft)
        try tap(app.buttons["open-menu"])
        try require(app.buttons["close-menu"]); try tap(app.buttons["close-menu"])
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
            try tap(app.buttons["Favorites"].firstMatch)
            owner = try presentedResults("Favorites", in: app)
        case "search":
            try tap(app.buttons["Search"].firstMatch)
            owner = try presentedResults("Search", in: app)
            let query = owner.textFields["Message text, link or filename"]
            try require(query); try replace(query, with: "Harbor"); query.typeText("\n")
        case "tags":
            try tap(app.buttons["timeline-tag-filter"], timeout: 15)
            try require(app.buttons["Work"].firstMatch); try tap(app.buttons["Work"].firstMatch)
            dismissMenu(in: app)
            owner = app // Inline filters replace the timeline rows; they do not present a sheet.
        case "types":
            try tap(app.buttons["timeline-filter"])
            try require(app.buttons["Files"].firstMatch); try tap(app.buttons["Files"].firstMatch)
            dismissMenu(in: app)
            owner = app
        default: XCTFail("Unknown context"); throw Failure.missing
        }
        try require(context == "types" ? fileMessage(in: owner) : message(alpha, in: owner), timeout: 15)
        return owner
    }
    private func close(_ context: String, in app: XCUIApplication) throws {
        if context == "favorites" || context == "search" {
            try tap(app.buttons["Back to timeline"])
            try requireGone(app.navigationBars[context == "favorites" ? "Favorites" : "Search"])
        } else {
            let filter = app.buttons[context == "tags" ? "timeline-tag-filter" : "timeline-filter"]
            try tap(filter)
            let all = app.buttons[context == "tags" ? "All tags" : "All"].firstMatch
            try require(all); try tap(all); dismissMenu(in: app)
        }
        try requireHittable(app.buttons["open-menu"]); try assertDraft(in: app)
    }
    private func select(_ text: String, in app: XCUIApplication, owner: XCUIElement) throws {
        let row = message(text, in: owner)
        try reveal(row, in: app); try openContextMenu(on: row)
        try require(app.buttons["select-message-from-menu"]); try tap(app.buttons["select-message-from-menu"])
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
    private func tap(_ element: XCUIElement, timeout: TimeInterval = 8) throws {
        try require(element, timeout: timeout)
        guard element.isEnabled else { XCTFail("Disabled input target: \(element)"); throw Failure.disabled }
        lastInteraction = ["kind": "native-element-tap", "identifier": element.identifier,
                           "label": element.label, "frame": NSCoder.string(for: element.frame)]
        lastInteraction["hittable_before_tap"] = element.isHittable
        // XCTest can reveal an offscreen control before delivering its native tap.
        element.tap()
    }
    private func openContextMenu(on element: XCUIElement) throws {
        try require(element)
        guard element.isEnabled else { XCTFail("Disabled input target: \(element)"); throw Failure.disabled }
        lastInteraction = ["kind": "native-context-menu-long-press", "identifier": element.identifier,
                           "label": element.label, "frame": NSCoder.string(for: element.frame),
                           "hittable_before_press": element.isHittable]
        element.press(forDuration: 1)
    }
    private enum NativeMenuAction: String {
        case copy = "copy-selected", favorite = "favorite-selected", tags = "tag-selected"
        case removeTag = "Remove from all selected"
    }
    private func tapNativeMenuAction(_ action: NativeMenuAction, in app: XCUIApplication) throws {
        let attribute = action == .removeTag ? "label" : "identifier"
        let predicate = NSPredicate(format: "%K == %@", attribute, action.rawValue)
        try require(app.buttons.matching(predicate).firstMatch)
        let menus = app.collectionViews.allElementsBoundByIndex.filter { $0.buttons.matching(predicate).count > 0 }
        guard menus.count == 1, let menu = menus.first else {
            XCTFail("Exactly one presented native menu must own this allowlisted action"); throw Failure.invalidMenu
        }
        let items = menu.buttons.matching(predicate)
        let cells = menu.cells.allElementsBoundByIndex.filter { $0.buttons.matching(predicate).count > 0 }
        guard items.count == 1, cells.count == 1, let cell = cells.first else {
            XCTFail("The native menu action and owning cell must be unique"); throw Failure.invalidMenu
        }
        let item = items.firstMatch
        guard item.isEnabled else { XCTFail("The native menu action must be enabled"); throw Failure.invalidMenu }
        let itemFrame = item.frame, cellFrame = cell.frame
        let menuFrame = menu.frame, windowFrame = app.frame
        lastInteraction = ["kind": "single-native-menu-frame-tap", "selector_attribute": attribute,
                           "selector_value": action.rawValue, "identifier": item.identifier,
                           "label": item.label, "item_frame": NSCoder.string(for: itemFrame),
                           "cell_frame": NSCoder.string(for: cellFrame), "menu_frame": NSCoder.string(for: menuFrame),
                           "window_frame": NSCoder.string(for: windowFrame), "ax_hittable": item.isHittable]
        for frame in [itemFrame, cellFrame, menuFrame, windowFrame] {
            guard frame.width > 0, frame.height > 0,
                  [frame.minX, frame.minY, frame.width, frame.height].allSatisfy({ $0.isFinite }) else {
                XCTFail("Invalid native menu geometry"); throw Failure.invalidFrame
            }
        }
        guard windowFrame.contains(itemFrame), menuFrame.contains(itemFrame), cellFrame.contains(itemFrame) else {
            XCTFail("The identified action must lie inside its native menu cell and app window")
            throw Failure.invalidFrame
        }
        lastInteraction["observed_center"] = ["x": itemFrame.midX, "y": itemFrame.midY]
        // iOS 26.5 exposed an invalid AX activation point for this visible menu row.
        // Send one physical tap relative to that exact row, without an AX tap or retry first.
        item.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }
    private func requireLabel(_ element: XCUIElement, contains text: String, timeout: TimeInterval = 8) throws {
        try require(element, timeout: timeout)
        let matched = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in element.label.contains(text) }, object: element)
        guard XCTWaiter.wait(for: [matched], timeout: timeout) == .completed else {
            XCTFail("Missing expected action feedback: \(text)"); throw Failure.missing
        }
    }
    private func dismissMenu(in app: XCUIApplication) { app.coordinate(withNormalizedOffset: CGVector(dx: 0.04, dy: 0.70)).tap() }
    private func cancelDeleteConfirmation(in app: XCUIApplication) throws {
        let confirmation = app.sheets["Delete 1 selected message from all devices?"]
        let delete = confirmation.buttons["Delete"]
        try requireHittable(delete)
        let cancel = confirmation.buttons["Cancel"]
        if cancel.exists {
            try tap(cancel)
        } else {
            // A native popover omits Cancel and supplies an accessible outside-dismiss region.
            let dismiss = app.otherElements["PopoverDismissRegion"]
            try tap(dismiss)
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
    private enum Failure: Error { case missing, disabled, notHittable, remained, invalidFrame, invalidMenu }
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
    private func replace(_ field: XCUIElement, with value: String) throws {
        try tap(field)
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
