import XCUIAutomation
import XCTest

@MainActor final class IncomingShareJourney: XCTestCase {
    private lazy var sender = XCUIApplication(bundleIdentifier: "org.example.FerryReceiptSender")

    func testSendReceipt() {
        share("Share receipt", to: "Receipts")
    }

    func testSendReceiptAsFileURL() {
        share("Share file URL", to: "File URLs")
    }

    func testSendReceiptCoordinated() {
        share("Share coordinated PDF", to: "Coordinated")
    }

    func testSendReceiptAsData() {
        share("Share PDF data", to: "PDF data")
    }

    private func share(_ button: String, to destination: String) {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let connect = app.buttons["connect-device"]
        if connect.waitForExistence(timeout: 6) { connect.tap() }
        XCTAssertTrue(app.textViews["message-input"].waitForExistence(timeout: 30), "Failed to join Ferry")
        sender.launch()
        XCTAssertTrue(sender.buttons[button].waitForExistence(timeout: 15))
        sender.buttons[button].tap()
        selectFerry()
        let picker = sender.buttons.matching(NSPredicate(format: "label CONTAINS %@ OR value == %@", "Timeline", "Choose a timeline")).firstMatch
        guard picker.waitForExistence(timeout: 30), picker.wait(for: \.isHittable, toEqual: true, timeout: 10)
        else { return failure("Picker did not appear") }
        capture("Choose timeline")
        picker.tap()
        let room = sender.buttons.matching(NSPredicate(format: "label == %@", destination)).firstMatch
        guard room.waitForExistence(timeout: 12), room.wait(for: \.isHittable, toEqual: true, timeout: 12)
        else { return failure("No hittable \(destination) timeline button") }
        // The menu row can exist before the opening animation exposes its touch target.
        room.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let send = sender.buttons["Send"].firstMatch
        guard send.waitForExistence(timeout: 15),
              send.wait(for: \.isEnabled, toEqual: true, timeout: 12),
              send.wait(for: \.isHittable, toEqual: true, timeout: 12)
        else { return failure("Send unavailable after selecting \(destination)") }
        capture("Receipt review in \(destination)")
        send.tap()
        guard sender.staticTexts["Receipt delivered"].waitForExistence(timeout: 35) else { return failure("No extension confirmation") }
        capture("Share completed in \(destination)")
    }

    private func element(_ label: String) -> XCUIElement {
        sender.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func selectFerry() {
        let target = element("FerryDrop")
        if target.waitForExistence(timeout: 6) { target.tap(); return }
        capture("Activity chooser")
        let more = element("More")
        for _ in 0..<4 {
            if target.exists && target.isHittable { target.tap(); return }
            if more.exists && more.isHittable { more.tap(); break }
            let anchor = sender.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", ["AirDrop", "Messages", "Mail", "Notes"])).firstMatch
            if anchor.exists { anchor.swipeLeft() }
            else if more.exists { more.tap(); break }
            else { sender.collectionViews.firstMatch.swipeLeft() }
        }
        if target.waitForExistence(timeout: 10) { target.tap() }
        else {
            let original = String(sender.debugDescription.suffix(3500))
            capture("PDF provider activities")
            inspectControl("Share file URL")
            inspectControl("Share photo")
            XCTFail("FerryDrop not found for original share.\n" + original)
        }
    }

    private func inspectControl(_ name: String) {
        sender.terminate()
        sender.launch()
        let button = sender.buttons[name]
        guard button.waitForExistence(timeout: 15) else {
            print("FerryDrop control unavailable: " + name)
            return
        }
        button.tap()
        let target = element("FerryDrop")
        if !target.waitForExistence(timeout: 6) {
            let more = element("More")
            if more.exists && more.isHittable { more.tap() }
        }
        let present = target.waitForExistence(timeout: 8)
        print("FerryDrop control \(name): present=\(present)")
        capture("Control " + name)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func failure(_ message: String) {
        capture(message)
        XCTFail(message + "\n" + String(sender.debugDescription.suffix(11500)))
    }
}
