import XCTest

@MainActor
final class FerryUITests: XCTestCase {
    func testMacminiDeploymentJourney() throws {
        let bundle = Bundle(for: Self.self)
        let server = try XCTUnwrap(bundle.object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        let password = bundle.object(forInfoDictionaryKey: "FERRY_UI_PASSWORD") as? String ?? ""
        let app = XCUIApplication()
        app.launch()

        replace(app.textFields["server-address"], with: server)
        replace(app.textFields["device-name"], with: "iPhone 17 Pro")
        replace(app.secureTextFields["access-password"], with: password)
        app.buttons["connect-device"].tap()

        assertConnected(as: "iPhone 17 Pro", in: app)

        let input = app.textViews["message-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        input.tap()
        input.typeText("from iphone via macmini 42817")
        app.buttons["send-message"].tap()
        XCTAssertTrue(message("from iphone via macmini 42817", in: app).waitForExistence(timeout: 10))
        XCTAssertTrue(message("from web via macmini 42817", in: app).waitForExistence(timeout: 60))
    }

    func testRealServerJourney() throws {
        let bundle = Bundle(for: Self.self)
        let server = try XCTUnwrap(bundle.object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        let password = bundle.object(forInfoDictionaryKey: "FERRY_UI_PASSWORD") as? String ?? ""
        let app = XCUIApplication()
        app.launch()

        replace(app.textFields["server-address"], with: server)
        replace(app.textFields["device-name"], with: "iPhone UI Test")
        replace(app.secureTextFields["access-password"], with: password)
        app.buttons["connect-device"].tap()

        assertConnected(as: "iPhone UI Test", in: app)
        let input = app.textViews["message-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        input.tap()
        input.typeText("hello from iOS")
        app.buttons["send-message"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == 'hello from iOS'")).firstMatch.waitForExistence(timeout: 10))

        app.buttons["attach-file"].tap()
        let files = app.buttons["Files"].firstMatch
        XCTAssertTrue(files.waitForExistence(timeout: 3), "The attach menu offers Photos and Files")
        files.tap()
        selectFixture(in: app)
        XCTAssertTrue(app.descendants(matching: .any)["selected-file"].waitForExistence(timeout: 5))
        app.buttons["send-message"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'message-file-name' AND label == 'ios-fixture.txt'")).firstMatch.waitForExistence(timeout: 10))

        XCTAssertTrue(app.secureTextFields["access-password"].waitForExistence(timeout: 30))
        XCTAssertEqual(app.descendants(matching: .any)["access-error"].label, "This device is no longer connected.")
    }

    /// The message menu and the selection bar on a message this test sends and then deletes itself.
    func testMessageMenuJourney() throws {
        let bundle = Bundle(for: Self.self)
        let server = try XCTUnwrap(bundle.object(forInfoDictionaryKey: "FERRY_UI_SERVER") as? String)
        let password = bundle.object(forInfoDictionaryKey: "FERRY_UI_PASSWORD") as? String ?? ""
        let app = XCUIApplication()
        app.launch()

        replace(app.textFields["server-address"], with: server)
        replace(app.textFields["device-name"], with: "iPhone Menu Test")
        replace(app.secureTextFields["access-password"], with: password)
        app.buttons["connect-device"].tap()
        assertConnected(as: "iPhone Menu Test", in: app)

        let body = "menu journey \(UUID().uuidString.prefix(8))"
        let input = app.textViews["message-input"]
        XCTAssertTrue(input.waitForExistence(timeout: 3))
        input.tap()
        input.typeText(body)
        app.buttons["send-message"].tap()
        let sent = message(body, in: app)
        XCTAssertTrue(sent.waitForExistence(timeout: 10))

        // A long press opens the message menu: Select text follows Copy, and the last action is Delete.
        sent.press(forDuration: 1.2)
        let selectText = app.buttons["select-text"]
        XCTAssertTrue(selectText.waitForExistence(timeout: 5))
        XCTAssertEqual(selectText.label, "Select text")
        XCTAssertTrue(app.buttons["copy-message"].exists)
        XCTAssertEqual(app.buttons["recall-message"].label, "Delete")
        selectText.tap()

        // The sheet shows the whole text in a selectable text view and closes with Done.
        let selectable = app.textViews["select-text-body"]
        XCTAssertTrue(selectable.waitForExistence(timeout: 5))
        XCTAssertEqual(selectable.value as? String, body)
        XCTAssertTrue(app.navigationBars["Select text"].exists)
        app.buttons["select-text-done"].tap()
        XCTAssertTrue(selectable.waitForNonExistence(timeout: 5))

        // Selecting messages offers Delete and Cancel; Cancel leaves the mode and the message.
        app.buttons["more-options"].tap()
        let selectMessages = app.buttons["Select messages"]
        XCTAssertTrue(selectMessages.waitForExistence(timeout: 3))
        selectMessages.tap()
        let deleteNone = app.buttons["Delete 0"]
        XCTAssertTrue(deleteNone.waitForExistence(timeout: 3))
        XCTAssertFalse(deleteNone.isEnabled)
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["open-menu"].waitForExistence(timeout: 3))

        // Delete from the message menu asks first, then the message leaves the chat.
        sent.press(forDuration: 1.2)
        let delete = app.buttons["recall-message"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(app.staticTexts["Delete this message from all devices?"].waitForExistence(timeout: 5))
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertTrue(sent.waitForNonExistence(timeout: 10))
    }

    /// Once connected the chat shows its top bar. The device entry sits in the navigation menu sheet: open the
    /// menu, check the profile button, and close the menu again.
    private func assertConnected(as name: String, in app: XCUIApplication) {
        let menu = app.buttons["open-menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap()
        let currentDevice = app.buttons["current-device"]
        XCTAssertTrue(currentDevice.waitForExistence(timeout: 5))
        XCTAssertEqual(currentDevice.label, "Open profile settings")
        XCTAssertEqual(currentDevice.value as? String, name)
        app.buttons["close-menu"].tap()
        XCTAssertTrue(currentDevice.waitForNonExistence(timeout: 5))
    }

    private func replace(_ field: XCUIElement, with value: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        let existingCount = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existingCount) + value)
    }

    private func message(_ body: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'message-text' AND label == %@", body)).firstMatch
    }

    private func selectFixture(in app: XCUIApplication) {
        let fixture = app.cells.matching(NSPredicate(format: "identifier BEGINSWITH 'ios-fixture'")).firstMatch
        if !fixture.waitForExistence(timeout: 3) {
            let browse = app.buttons["Browse"].firstMatch
            if browse.exists { browse.tap() }
            let onMyPhone = app.staticTexts["On My iPhone"].firstMatch
            if onMyPhone.waitForExistence(timeout: 3) { onMyPhone.tap() }
            let ferry = app.staticTexts["FerryDrop"].firstMatch
            if ferry.waitForExistence(timeout: 3) { ferry.tap() }
        }
        XCTAssertTrue(fixture.waitForExistence(timeout: 20), "The seeded fixture must appear in the system document picker")
        fixture.tap()
    }
}
