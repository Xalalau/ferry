import XCTest
@testable import Ferry

@MainActor final class MessageTextFeaturesTests: XCTestCase {
    func testDismissedPreviewsSurviveDecodingAndNeverRemoveTheClickableSourceText() throws {
        let urls = ["https://github.com/max1874/ferry", "https://youtu.be/abcdefghijk", "https://www.swift.org/documentation"]
        let text = urls.joined(separator: "\n")
        let old = try TextFeatureFixture.message(text: text)
        XCTAssertTrue(old.dismissedPreviews.isEmpty)
        let hidden = try TextFeatureFixture.message(text: text, dismissed: urls)
        XCTAssertEqual(hidden.dismissedPreviews, urls)
        let linked = LinkedMessageText(text, dismissed: Set(hidden.dismissedPreviews))
        XCTAssertTrue(linked.cards.isEmpty)
        XCTAssertEqual(String(linked.body.characters), text)
        XCTAssertEqual(linked.body.runs.compactMap(\.link).count, 3, "Removing cards does not remove the links")
        XCTAssertThrowsError(try TextFeatureFixture.message(text: text, dismissed: [urls[0], urls[0]]))
        XCTAssertFalse(DismissedPreviews.valid([String(repeating: "x", count: 4097)]))
        XCTAssertEqual(DismissedPreviews.adding([urls[0], urls[1]], to: [urls[0]]), [urls[0], urls[1]])
        let roundTrip = try JSONDecoder().decode(MessagePayload.self, from: JSONEncoder().encode(hidden))
        XCTAssertEqual(roundTrip.dismissedPreviews, urls)
    }

    func testPreviewCacheIncludesRemovalStateAndKeepsRemainingProviders() {
        let text = "https://github.com/max1874/ferry https://www.swift.org/documentation"
        let memory = LinkPreviewMemory()
        let normal = memory.linked(text, previews: true, videos: true)
        XCTAssertEqual(normal.cards.count, 2)
        let hidden = memory.linked(text, previews: true, videos: true, dismissed: ["https://github.com/max1874/ferry"])
        XCTAssertEqual(hidden.cards.map(\.token), ["https://www.swift.org/documentation"])
        XCTAssertEqual(memory.linked(text, previews: true, videos: true).cards.count, 2)
        XCTAssertEqual(memory.linkedCount, 2)
    }

    func testEquivalentProviderLinksCannotBringBackARemovedCardAndKeepTheirTapURL() throws {
        let first = "https://youtu.be/abcdefghijk?t=20"
        let second = "https://www.youtube.com/watch?v=abcdefghijk&t=20"
        let original = LinkedMessageText(first + " " + second)
        XCTAssertEqual(original.cards.count, 1)
        XCTAssertEqual(original.cards.first?.destination.absoluteString, first)
        XCTAssertTrue(LinkedMessageText(first + " " + second, dismissed: [first]).cards.isEmpty)
        let repository = try XCTUnwrap(LocalSiteLink.describe(Substring("https://github.com/max1874/ferry?tab=readme-ov-file#start"))?.card)
        XCTAssertEqual(repository.destination.absoluteString, "https://github.com/max1874/ferry?tab=readme-ov-file#start")
    }

    func testTextHistoryRequiresTheRequestedMessageAndStrictlyDescendingPaging() throws {
        let page = try TextFeatureFixture.history(current: 8, revisions: [(8, "current"), (4, "previous")], more: true, next: 4)
        try page.validate(message: TextFeatureFixture.messageID, before: nil)
        let earlier = try TextFeatureFixture.history(current: 8, revisions: [(2, "older"), (0, "original")])
        try earlier.validate(message: TextFeatureFixture.messageID, before: 4)
        XCTAssertThrowsError(try page.validate(message: TextFeatureFixture.work, before: nil))
        XCTAssertThrowsError(try page.validate(message: TextFeatureFixture.messageID, before: 8), "Paging is exclusive")
        XCTAssertThrowsError(try TextFeatureFixture.history(current: 8, revisions: [(4, "a"), (4, "b")])
            .validate(message: TextFeatureFixture.messageID, before: nil))
        XCTAssertThrowsError(try TextFeatureFixture.history(current: 8, revisions: [(4, "a")], more: true, next: 3)
            .validate(message: TextFeatureFixture.messageID, before: nil))
        XCTAssertThrowsError(try TextFeatureFixture.history(current: 1, revisions: [(2, "future")])
            .validate(message: TextFeatureFixture.messageID, before: nil))
        XCTAssertNil(earlier.revisions.last?.editedAt, "Old baseline dates may be unavailable")
    }

    func testPreviewOnlyEditAndRestorationKeepTheCurrentExpectedVersion() async throws {
        let service = try TextFeatureService()
        let (model, defaults, suite) = try await connected(service)
        defer { model.setActive(false); defaults.removePersistentDomain(forName: suite) }
        let original = try XCTUnwrap(model.messages.first)
        try await model.editText(original, text: original.text!, dismissedPreviews: [TextFeatureFixture.link])
        let hidden = try XCTUnwrap(model.messages.first)
        XCTAssertEqual(hidden.text, original.text)
        XCTAssertEqual(hidden.dismissedPreviews, [TextFeatureFixture.link])
        XCTAssertEqual(hidden.editSequence, 1)
        let history = try await model.textHistory(for: hidden)
        let restored = try XCTUnwrap(history.revisions.last).text
        try await model.editText(hidden, text: restored + "\nRestored")
        XCTAssertEqual(service.expectedVersions, [0, 1], "Restoration compares the current message, never the old revision")
        XCTAssertEqual(model.messages.first?.dismissedPreviews, [TextFeatureFixture.link], "A later text edit cannot resurrect a preview")
        XCTAssertEqual(model.messages.count, 1)
    }

    func testMutesAreScopedToOneOriginAndSuppressAgentRepliesToo() throws {
        let origin = "http://127.0.0.1:8080", another = "http://127.0.0.1:9090"
        let stored = NotifyMuteStore.storing(["default", TextFeatureFixture.agent], origin: origin, in: "")
        XCTAssertEqual(NotifyMuteStore.ids(stored, origin: origin), ["default", TextFeatureFixture.agent])
        XCTAssertTrue(NotifyMuteStore.ids(stored, origin: another).isEmpty)
        let both = NotifyMuteStore.storing([TextFeatureFixture.work], origin: another, in: stored)
        XCTAssertEqual(NotifyMuteStore.ids(both, origin: origin), ["default", TextFeatureFixture.agent])
        XCTAssertEqual(NotifyMuteStore.ids(both, origin: another), [TextFeatureFixture.work])
        var settings = NotifySettings()
        settings.newMessages = true
        settings.muted = ["default", TextFeatureFixture.agent]
        let agent = TimelineInfo(id: TextFeatureFixture.agent, name: "Agent", protected: true)
        XCTAssertFalse(settings.tracks(agent))
        XCTAssertFalse(settings.tracks(.defaultTimeline))
        let reply = try TextFeatureFixture.message(text: "done", agent: true)
        XCTAssertNil(NotifyRules.kind(of: reply, in: agent, settings: settings, viewing: false))
        XCTAssertNil(NotifyRules.kind(of: try TextFeatureFixture.message(), in: .defaultTimeline, settings: settings, viewing: false))
        settings.muted = []
        XCTAssertEqual(NotifyRules.kind(of: reply, in: agent, settings: settings, viewing: false), .agentReply)
    }

    func testHeaderUnmuteAddsTheTimelineToSelectedNotifications() async throws {
        let service = try TextFeatureService()
        let (model, defaults, suite) = try await connected(service)
        defer { model.setActive(false); defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: NotifySettings.Key.newMessages)
        defaults.set(false, forKey: NotifySettings.Key.allTimelines)
        defaults.set(false, forKey: NotifySettings.Key.agentReplies)
        XCTAssertFalse(NotifySettings(defaults: defaults).tracks(.defaultTimeline))
        model.toggleTimelineMute()
        XCTAssertTrue(NotifySettings(defaults: defaults).selected.contains("default"))
        XCTAssertTrue(NotifySettings(defaults: defaults).tracks(.defaultTimeline))
        model.toggleTimelineMute()
        XCTAssertTrue(NotifySettings(defaults: defaults).muted.contains("default"))
        XCTAssertFalse(NotifySettings(defaults: defaults).tracks(.defaultTimeline))
        model.toggleTimelineMute()
        XCTAssertFalse(NotifySettings(defaults: defaults).muted.contains("default"))
        XCTAssertTrue(NotifySettings(defaults: defaults).tracks(.defaultTimeline))
    }

    func testForwardingCreatesACopyWithoutSwitchingOrClearingDraftsAndFiles() async throws {
        let service = try TextFeatureService()
        let (model, defaults, suite) = try await connected(service)
        defer { model.setActive(false); defaults.removePersistentDomain(forName: suite) }
        model.draft = "keep my unsent text"
        model.queueTextFile("keep my unsent file")
        let queued = model.files.map(\.id), source = try XCTUnwrap(model.messages.first)
        let outcome = try await model.forwardText(source, to: service.catalog[1], requestID: TextFeatureFixture.request, expectedBinding: nil)
        guard case .shared = outcome else { return XCTFail("Expected a confirmed new copy") }
        XCTAssertEqual(service.forwarded, [(TextFeatureFixture.work + ":" + (source.text ?? ""))])
        XCTAssertEqual(model.timeline.id, "default")
        XCTAssertEqual(model.draft, "keep my unsent text")
        XCTAssertEqual(model.files.map(\.id), queued)
        XCTAssertEqual(model.messages.map(\.id), [source.id])
    }

    func testForwardingToAgentUsesLiteralPromptAndAnUncertainOutcomeCanOnlyBeRead() async throws {
        let service = try TextFeatureService(text: "/status")
        let (model, defaults, suite) = try await connected(service)
        defer { model.setActive(false); defaults.removePersistentDomain(forName: suite) }
        service.failAfterDispatch = true
        let source = try XCTUnwrap(model.messages.first)
        let outcome = try await model.forwardText(source, to: service.catalog[2], requestID: TextFeatureFixture.request,
                                                  expectedBinding: TextFeatureFixture.binding)
        guard case .uncertain(_, let request) = outcome else { return XCTFail("A timed-out POST is not a rejection") }
        XCTAssertEqual(request, TextFeatureFixture.request)
        let submitted = try XCTUnwrap(service.interactions.first)
        XCTAssertEqual(submitted["kind"] as? String, "prompt", "Forwarding never runs a slash command")
        XCTAssertEqual(submitted["text"] as? String, "/status")
        XCTAssertEqual(submitted["revision"] as? String, TextFeatureFixture.binding)
        _ = try await model.forwardingReceipt(TextFeatureFixture.request, timeline: TextFeatureFixture.agent)
        XCTAssertEqual(service.interactions.count, 1, "Reading a receipt never resends")
        XCTAssertEqual(service.receiptReads, 1)
    }

    func testForwardingRejectsChangedSourceAndRemovedDestinationsBeforeSending() async throws {
        let service = try TextFeatureService()
        let (model, defaults, suite) = try await connected(service)
        defer { model.setActive(false); defaults.removePersistentDomain(forName: suite) }
        let source = try XCTUnwrap(model.messages.first), target = service.catalog[1]
        service.current = try TextFeatureFixture.message(text: "changed", edit: 1)
        do {
            _ = try await model.forwardText(source, to: target, requestID: TextFeatureFixture.request, expectedBinding: nil)
            XCTFail("A changed source must be reviewed")
        } catch {}
        XCTAssertTrue(service.forwarded.isEmpty)
        service.current = source
        service.catalog.removeAll { $0.id == target.id }
        do {
            _ = try await model.forwardText(source, to: target, requestID: TextFeatureFixture.request, expectedBinding: nil)
            XCTFail("A removed destination must not fall back to Default")
        } catch {}
        XCTAssertTrue(service.forwarded.isEmpty)
    }

    func testForwardingRejectsOfflineOrChangedAgentBindingBeforeDispatch() async throws {
        let service = try TextFeatureService()
        let (model, defaults, suite) = try await connected(service)
        defer { model.setActive(false); defaults.removePersistentDomain(forName: suite) }
        let source = try XCTUnwrap(model.messages.first), agent = service.catalog[2]
        service.online = false
        do {
            _ = try await model.forwardText(source, to: agent, requestID: TextFeatureFixture.request, expectedBinding: TextFeatureFixture.binding)
            XCTFail("Offline Agent cannot receive a turn")
        } catch {}
        service.online = true
        do {
            _ = try await model.forwardText(source, to: agent, requestID: TextFeatureFixture.request, expectedBinding: "stale-binding")
            XCTFail("A changed binding must be reviewed")
        } catch {}
        XCTAssertTrue(service.interactions.isEmpty)
    }

    private func connected(_ service: TextFeatureService) async throws -> (AppModel, UserDefaults, String) {
        let suite = "MessageTextFeaturesTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let model = AppModel(client: service, credentials: TextFeatureCredentials(), defaults: defaults)
        model.serverAddress = "http://127.0.0.1:8080"
        await model.connect()
        try await model.refreshForwardingDestinations()
        XCTAssertEqual(model.phase, .connected)
        return (model, defaults, suite)
    }
}

private enum TextFeatureFixture {
    static let messageID = String(repeating: "a", count: 32)
    static let work = String(repeating: "b", count: 32)
    static let agent = String(repeating: "c", count: 32)
    static let binding = String(repeating: "d", count: 32)
    static let request = String(repeating: "e", count: 32)
    static let link = "https://github.com/max1874/ferry"

    static func message(id: String = TextFeatureFixture.messageID, text: String = TextFeatureFixture.link, edit: Int64 = 0,
                        dismissed: [String] = [], agent: Bool = false) throws -> MessagePayload {
        var object: [String: Any] = ["id": id, "sequence": 1, "kind": "text", "text": text,
                                     "sender_name": "Other phone", "created_at": "2026-12-05T10:00:00Z",
                                     "edit_sequence": edit, "dismissed_previews": dismissed]
        if agent { object["agent"] = true }
        return try JSONDecoder().decode(MessagePayload.self, from: JSONSerialization.data(withJSONObject: object))
    }

    static func history(current: Int64, revisions: [(Int64, String)], more: Bool = false, next: Int64 = 0) throws -> TextHistoryPage {
        let object: [String: Any] = ["message_id": messageID, "current_edit_sequence": current,
                                     "revisions": revisions.map { ["edit_sequence": $0.0, "text": $0.1, "edited_by": "Other phone"] as [String: Any] },
                                     "has_more": more, "next_before": next]
        return try JSONDecoder().decode(TextHistoryPage.self, from: JSONSerialization.data(withJSONObject: object))
    }
}

@MainActor private final class TextFeatureService: FerryServicing {
    let device = Device(id: "ios-test", name: "Test phone", createdAt: "2026-12-05T10:00:00Z")
    var current: MessagePayload
    var catalog: [TimelineInfo] = [.defaultTimeline, TimelineInfo(id: TextFeatureFixture.work, name: "Work"),
                                  TimelineInfo(id: TextFeatureFixture.agent, name: "Agent", protected: true)]
    var expectedVersions: [Int64] = []
    var forwarded: [String] = []
    var interactions: [[String: Any]] = []
    var receiptReads = 0
    var failAfterDispatch = false
    var online = true

    init(text: String = TextFeatureFixture.link) throws { current = try TextFeatureFixture.message(text: text) }
    func join(endpoint: ServerEndpoint, password: String, name: String) async throws -> AccessClaim { AccessClaim(device: device, token: "test") }
    func currentDevice(endpoint: ServerEndpoint, token: String) async throws -> Device { device }
    func sessionInfo(endpoint: ServerEndpoint, token: String) async throws -> SessionPayload {
        var info = SessionPayload(device: device)
        info.supportsHistory = true; info.supportsTextHistory = true; info.supportsPreviewDismissal = true
        return info
    }
    func timelines(endpoint: ServerEndpoint, token: String) async throws -> [TimelineInfo] { catalog }
    func history(endpoint: ServerEndpoint, token: String, favorites: Bool, before: Int64) async throws -> HistorySnapshot {
        let row = try JSONSerialization.jsonObject(with: JSONEncoder().encode(current))
        let object: [String: Any] = ["messages": [row], "favorite_changes": [Any](), "has_more": false, "next_before": 0,
                                     "next_cursor": 1, "next_retraction_cursor": 0, "next_edit_cursor": current.editSequence, "next_favorite_cursor": 0]
        return try JSONDecoder().decode(HistorySnapshot.self, from: JSONSerialization.data(withJSONObject: object))
    }
    func messages(endpoint: ServerEndpoint, token: String, after: Int64, afterRetraction: Int64, afterEdit: Int64) async throws -> MessagesPage {
        MessagesPage(messages: [], nextCursor: max(after, 1), supportsEdits: true)
    }
    func message(endpoint: ServerEndpoint, token: String, sequence: Int64, liveOnly: Bool) async throws -> MessagePayload? { current }
    func editText(endpoint: ServerEndpoint, token: String, original: MessagePayload, text: String, dismissedPreviews: [String]) async throws -> MessagePayload {
        expectedVersions.append(original.editSequence)
        current = try TextFeatureFixture.message(text: text, edit: current.editSequence + 1,
                                                 dismissed: DismissedPreviews.adding(dismissedPreviews, to: current.dismissedPreviews))
        return current
    }
    func textHistory(endpoint: ServerEndpoint, token: String, message: String, before: Int64?) async throws -> TextHistoryPage {
        try TextFeatureFixture.history(current: current.editSequence,
                                       revisions: [(current.editSequence, current.text ?? ""), (0, TextFeatureFixture.link)])
    }
    func sendText(endpoint: ServerEndpoint, token: String, text: String) async throws -> MessagePayload { throw FerryClient.ClientError.invalidResponse }
    func sendFile(endpoint: ServerEndpoint, token: String, file: SelectedFile) async throws -> MessagePayload { throw FerryClient.ClientError.invalidResponse }
    func forwardText(endpoint: ServerEndpoint, token: String, text: String) async throws -> MessagePayload {
        forwarded.append(endpoint.timeline + ":" + text)
        if failAfterDispatch { throw URLError(.timedOut) }
        return try TextFeatureFixture.message(id: String(repeating: "f", count: 32), text: text)
    }
    func localAI(endpoint: ServerEndpoint, token: String, enabled: Bool?, revision: String?) async throws -> LocalAIStatus {
        let object: [String: Any] = ["enabled": true, "timeline_id": TextFeatureFixture.agent, "timeline_name": "Agent",
                                     "revision": TextFeatureFixture.binding, "can_operate": true, "online": online,
                                     "commands": [["command": "status", "description": "Status"]]]
        return try JSONDecoder().decode(LocalAIStatus.self, from: JSONSerialization.data(withJSONObject: object))
    }
    func submitInteraction(endpoint: ServerEndpoint, token: String, timeline: String, body: Data, id: String) async throws -> AIReceipt {
        interactions.append(try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any]))
        if failAfterDispatch { throw URLError(.timedOut) }
        return AIReceipt(id: id, state: "queued")
    }
    func interactionReceipt(endpoint: ServerEndpoint, token: String, timeline: String, id: String) async throws -> AIReceipt {
        receiptReads += 1
        return AIReceipt(id: id, state: "queued")
    }
}

@MainActor private final class TextFeatureCredentials: CredentialStoring {
    private var value: String?
    func token(for origin: String) throws -> String? { value }
    func save(token: String, for origin: String) throws { value = token }
    func removeToken(for origin: String) throws { value = nil }
    func removeAll() throws { value = nil }
}
