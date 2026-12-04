import XCTest
@testable import Ferry

// A server without paged history, as the released v1.0.5 writes its answers: Go's field order for a message,
// `is_current_device` and `sender_kind` always present, RFC 3339 times with nanoseconds, and the page as a map
// with sorted keys and exactly four of them.
private enum Released {
    static func id(_ n: Int) -> String { String(format: "%032x", n) }

    private static func head(_ n: Int, kind: String, mine: Bool) -> String {
        let second = String(format: "%02d", n % 60)
        return "\"id\":\"\(id(n))\",\"sequence\":\(n),\"kind\":\"\(kind)\",\"sender_name\":\"Pixel\",\"sender_kind\":\"android\","
            + "\"is_current_device\":\(mine),\"created_at\":\"2026-08-30T10:15:\(second).123456789Z\""
    }
    static func text(_ n: Int, _ body: String? = nil, mine: Bool = false) -> String {
        "{" + head(n, kind: "text", mine: mine) + ",\"text\":\"\(body ?? "note \(n)")\"}"
    }
    static func file(_ n: Int, mine: Bool = false) -> String {
        "{" + head(n, kind: "file", mine: mine)
            + ",\"file\":{\"name\":\"photo-\(n).jpg\",\"media_type\":\"image/jpeg\",\"size\":2048,\"download_url\":\"/api/v1/files/\(id(n))\"}}"
    }
    static func page(_ rows: [String], next: Int, retracted: [Int] = [], nextRetraction: Int = 0) -> Data {
        let ids = retracted.map { "\"\(id($0))\"" }.joined(separator: ",")
        return Data(("{\"messages\":[\(rows.joined(separator: ","))],\"next_cursor\":\(next),"
            + "\"next_retraction_cursor\":\(nextRetraction),\"retracted_ids\":[\(ids)]}\n").utf8)
    }
    static func decoded(_ data: Data) throws -> PlainFeedPage { try JSONDecoder().decode(PlainFeedPage.self, from: data) }
    static func message(_ json: String) throws -> MessagePayload { try JSONDecoder().decode(MessagePayload.self, from: Data(json.utf8)) }

    /// A current server's first history page: what the plain feed answer must never be mistaken for.
    static let snapshot = Data(#"{"messages":[],"has_more":false,"next_before":0,"favorite_changes":[],"next_cursor":0,"next_edit_cursor":0,"next_favorite_cursor":0,"next_retraction_cursor":0}"#.utf8)
}

extension FerryTests {
    // MARK: Page and mode

    func testPlainFeedPageDecodesWhatTheReleasedServerWrites() throws {
        let page = try Released.decoded(Released.page([Released.text(3, "first"), Released.file(4, mine: true)], next: 4,
                                                      retracted: [1, 2], nextRetraction: 9))
        XCTAssertEqual(page.messages.map(\.sequence), [3, 4])
        XCTAssertEqual(page.nextCursor, 4)
        XCTAssertEqual(page.retractedIDs, [Released.id(1), Released.id(2)])
        XCTAssertEqual(page.nextRetractionCursor, 9)
        let text = page.messages[0], file = page.messages[1]
        XCTAssertEqual(text.text, "first"); XCTAssertEqual(text.senderName, "Pixel"); XCTAssertEqual(text.senderKind, "android")
        XCTAssertFalse(text.isCurrentDevice)
        XCTAssertEqual(text.createdAt, "2026-08-30T10:15:03.123456789Z")
        XCTAssertTrue(file.isCurrentDevice)
        XCTAssertEqual(file.file?.name, "photo-4.jpg"); XCTAssertEqual(file.file?.size, 2048)
        XCTAssertEqual(file.file?.downloadURL, "/api/v1/files/" + Released.id(4))
        // Nothing such a server cannot send is invented.
        for row in page.messages {
            XCTAssertEqual(row.editSequence, 0); XCTAssertNil(row.editedBy); XCTAssertNil(row.batchID); XCTAssertNil(row.expiresAt)
            XCTAssertTrue(row.tags.isEmpty); XCTAssertNil(row.replyTo); XCTAssertFalse(row.agent); XCTAssertNil(row.senderID)
        }

        // The released app read the deletion keys as optional, for servers older than deleting.
        let oldest = try Released.decoded(Data(("{\"messages\":[" + Released.text(1) + "],\"next_cursor\":1}").utf8))
        XCTAssertTrue(oldest.retractedIDs.isEmpty); XCTAssertEqual(oldest.nextRetractionCursor, 0)
        XCTAssertThrowsError(try Released.decoded(Data(#"{"messages":[]}"#.utf8)), "A page without its cursor")
        XCTAssertThrowsError(try Released.decoded(Data(#"{"messages":[],"next_cursor":-1}"#.utf8)))
        XCTAssertThrowsError(try Released.decoded(Data(#"{"messages":[{"id":"x"}],"next_cursor":1}"#.utf8)), "A malformed row")
    }

    func testHistoryAnswerCountsAsPlainOnlyWhenItIsAWellFormedPlainPage() {
        XCTAssertTrue(PlainFeed.ignoredHistory(Released.page([Released.text(1), Released.file(2)], next: 2)))
        XCTAssertTrue(PlainFeed.ignoredHistory(Released.page([], next: 0)), "An empty server answers the same way")
        XCTAssertFalse(PlainFeed.ignoredHistory(Released.snapshot), "A history page")
        // A snapshot that lost a key is a broken paged server, not a server without paged history.
        XCTAssertFalse(PlainFeed.ignoredHistory(Data(#"{"messages":[],"has_more":false,"next_cursor":0}"#.utf8)))
        XCTAssertFalse(PlainFeed.ignoredHistory(Data(#"{"messages":[],"next_before":0,"next_cursor":0}"#.utf8)))
        XCTAssertFalse(PlainFeed.ignoredHistory(Data(#"{"messages":[{"id":"x"}],"next_cursor":1}"#.utf8)), "A malformed row")
        XCTAssertFalse(PlainFeed.ignoredHistory(Data(#"{"error":{"code":"not_found","message":"no"}}"#.utf8)))
        XCTAssertFalse(PlainFeed.ignoredHistory(Data("404 page not found\n".utf8)))
        XCTAssertFalse(PlainFeed.ignoredHistory(Data()))
    }

    func testPlainFeedStepsForwardUntilBothListsComeBackShort() throws {
        let full = try Released.decoded(Released.page((1...200).map { Released.text($0) }, next: 200))
        XCTAssertEqual(full.step(after: 0, afterRetraction: 0), PlainFeedStep(cursor: 200, retractionCursor: 0, more: true))
        let short = try Released.decoded(Released.page((201...248).map { Released.text($0) }, next: 248))
        XCTAssertEqual(short.step(after: 200, afterRetraction: 0), PlainFeedStep(cursor: 248, retractionCursor: 0, more: false))
        // The deletion list pages on its own cursor, even when no message came with it.
        let deletions = try Released.decoded(Released.page([], next: 248, retracted: Array(1...200), nextRetraction: 200))
        XCTAssertEqual(deletions.step(after: 248, afterRetraction: 0), PlainFeedStep(cursor: 248, retractionCursor: 200, more: true))
        let idle = try Released.decoded(Released.page([], next: 248, nextRetraction: 200))
        XCTAssertEqual(idle.step(after: 248, afterRetraction: 200), PlainFeedStep(cursor: 248, retractionCursor: 200, more: false))
        // A full list that did not move its cursor is never read again at once, and no cursor moves back.
        XCTAssertEqual(full.step(after: 200, afterRetraction: 0), PlainFeedStep(cursor: 200, retractionCursor: 0, more: false))
        XCTAssertEqual(short.step(after: 300, afterRetraction: 7), PlainFeedStep(cursor: 300, retractionCursor: 7, more: false))
        XCTAssertEqual(PlainFeed.query(after: 200, afterRetraction: 7).map { "\($0.name)=\($0.value ?? "")" },
                       ["after=200", "limit=200", "after_retraction=7"], "The released app's own request")
    }

    func testHistoryModeIsDecidedOnceByTheFirstAnswer() {
        XCTAssertEqual(HistoryMode.undecided.deciding(plainAnswer: true), .plain)
        XCTAssertEqual(HistoryMode.undecided.deciding(plainAnswer: false), .paged)
        XCTAssertEqual(HistoryMode.plain.deciding(plainAnswer: false), .plain)
        XCTAssertEqual(HistoryMode.paged.deciding(plainAnswer: true), .paged)
    }

    // MARK: Wire

    func testHistoryReadReportsAPlainFeedAnswerAndThePlainFeedAsksOnlyForItsThreeParameters() async throws {
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let endpoint = try ServerEndpoint("http://127.0.0.1:8080")
        let origin = endpoint.origin
        let plain = Released.page([Released.text(1), Released.file(2)], next: 2, retracted: [9], nextRetraction: 3)
        let broken = Data(#"{"messages":[],"has_more":false,"next_cursor":0}"#.utf8)
        URLStub.handler = { request in
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer session")
            let url = try XCTUnwrap(request.url)
            let data: Data
            switch url.absoluteString.replacingOccurrences(of: origin, with: "") {
            // The released server ignores `history` and answers from the start of its feed.
            case "/api/v1/messages?history=timeline&limit=50": data = plain
            case "/api/v1/messages?history=favorites&limit=50": data = broken
            case "/api/v1/messages?after=2&limit=200&after_retraction=3": data = Released.page([Released.text(3)], next: 3, nextRetraction: 3)
            default: XCTFail("Unexpected request: \(url)"); throw URLError(.badURL)
            }
            return (HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, data)
        }
        defer { URLStub.handler = nil }
        do {
            _ = try await client.history(endpoint: endpoint, token: "session", source: .timeline, before: 0)
            XCTFail("A plain feed page is not a history page")
        } catch { XCTAssertEqual(error as? FerryClient.ClientError, .plainFeedOnly) }
        do {
            _ = try await client.history(endpoint: endpoint, token: "session", source: .favorites, before: 0)
            XCTFail("A snapshot without its keys is not a history page")
        } catch { XCTAssertEqual(error as? FerryClient.ClientError, .pagedHistoryUnavailable, "Still not a plain feed server") }
        let page = try await client.plainFeed(endpoint: endpoint, token: "session", after: 2, afterRetraction: 3)
        XCTAssertEqual(page.messages.map(\.sequence), [3]); XCTAssertEqual(page.nextCursor, 3)
    }

    // MARK: Session

    func testServerWithoutPagedHistoryLoadsItsWholeFeedAndStaysOnIt() async throws {
        let service = ReleasedServer(), model = makeModel(client: service)
        // 448 messages: 450 were sent and two deleted, which leaves their IDs in the deletion list.
        service.rows = (1...450).filter { $0 != 7 && $0 != 300 }.map { $0 % 10 == 0 ? Released.file($0) : Released.text($0) }
        service.deletions = [7, 300]
        model.setExpiryDefault(3600)
        await model.connect()
        defer { model.setActive(false) }
        await waitUntil { model.timelineBefore == 0 }
        XCTAssertEqual(model.historyMode, .plain); XCTAssertTrue(model.plainFeed)
        XCTAssertEqual(model.phase, .connected); XCTAssertNil(model.statusMessage); XCTAssertFalse(model.needsHistoryUpgrade)
        XCTAssertEqual(model.timelineBefore, 0, "Loaded, with nothing earlier to page")
        XCTAssertEqual(model.messages.count, 448)
        XCTAssertEqual(model.messages.map(\.sequence), model.messages.map(\.sequence).sorted())
        XCTAssertEqual(model.messages.first?.sequence, 1); XCTAssertEqual(model.latestSequence, 450)
        XCTAssertEqual(service.historyReads, 1, "One history read decides the session; it is never repeated")
        XCTAssertEqual(service.feedReads, ["0/0", "201/2", "402/2"], "Forward only, one page after another, until a short one")
        XCTAssertTrue(model.isRecalled(Released.id(7)))
        // What such a server lacks is switched off instead of asked for.
        XCTAssertEqual(model.maxFileBytes, 64 << 20)
        XCTAssertNil(model.expiryChoice, "Its text send takes nothing but the text")
        XCTAssertNil(model.storageSession)
        XCTAssertEqual(model.tags.supported, false)
        XCTAssertTrue(model.timelines.isEmpty); XCTAssertNil(model.timelineError)
        model.loadTimelines(); model.openClearHistory()
        XCTAssertNil(model.clear)
        let checked = await model.checkNotifications()
        XCTAssertEqual(checked, .skipped)
        do { _ = try await model.search("note", kind: .all, before: 0); XCTFail("No search on this server") }
        catch { XCTAssertEqual(error as? FerryClient.ClientError, .plainFeedOnly) }
        do { _ = try await model.loadFavorites(before: 0); XCTFail("No favorites on this server") }
        catch { XCTAssertEqual(error as? FerryClient.ClientError, .plainFeedOnly) }
        let previewSettings: [Bool?] = [nil, false, true]
        for setting in previewSettings {
            do { try await model.refreshLinkPreviews(set: setting); XCTFail("No shared preview setting on this server") }
            catch { XCTAssertEqual(error as? FerryClient.ClientError, .plainFeedOnly) }
        }
        XCTAssertFalse(model.linkPreviews)
        XCTAssertEqual(service.unsupported, [], "Nothing the server would answer 404 to")
        XCTAssertEqual(service.historyReads, 1)
    }

    func testPlainFeedSessionSendsReceivesAndDeletesLikeTheReleasedApp() async throws {
        let service = ReleasedServer(), model = makeModel(client: service)
        service.rows = [Released.text(1), Released.file(2)]
        model.setExpiryDefault(3600)
        await model.connect()
        defer { model.setActive(false) }
        await waitUntil { model.timelineBefore == 0 }
        XCTAssertEqual(model.messages.map(\.sequence), [1, 2])

        model.draft = "from the phone"
        XCTAssertTrue(model.canSend)
        await model.send()
        XCTAssertNil(model.sendError)
        XCTAssertEqual(service.sent, ["from the phone"], "Text only: no expiry, no reply")
        XCTAssertEqual(model.messages.map(\.sequence), [1, 2, 3]); XCTAssertEqual(model.messages.last?.isCurrentDevice, true)
        XCTAssertEqual(model.draft, "")

        // Another device sends and deletes; the same feed read brings both.
        service.rows.append(Released.text(4, "from the laptop"))
        service.delete(1)
        model.setActive(false); model.setActive(true)
        await waitUntil { model.messages.map(\.sequence) == [2, 3, 4] }
        XCTAssertEqual(model.messages.map(\.sequence), [2, 3, 4])
        XCTAssertEqual(model.messages.last?.text, "from the laptop")

        let file = try XCTUnwrap(model.messages.first)
        await model.retract(file)
        XCTAssertNil(model.sendError)
        XCTAssertEqual(service.deleted, [Released.id(2)])
        XCTAssertEqual(model.messages.map(\.sequence), [3, 4])
        // Its own deletion comes back through the feed, from the two cursors where the live read stands, and changes nothing.
        model.setActive(false); model.setActive(true)
        await waitUntil { service.feedAnswers == 3 }
        XCTAssertEqual(service.feedReads, ["0/0", "2/0", "4/1"])
        XCTAssertEqual(model.messages.map(\.sequence), [3, 4])
        XCTAssertEqual(service.unsupported, [])
    }

    func testModeIsDecidedAgainByANewSessionAfterTheServerWasUpdated() async throws {
        let service = ReleasedServer(), model = makeModel(client: service)
        service.rows = [Released.text(1)]
        await model.connect()
        await waitUntil { model.timelineBefore == 0 }
        XCTAssertEqual(model.historyMode, .plain)

        service.updated = true
        model.disconnect()
        XCTAssertEqual(model.historyMode, .undecided)
        let feedReads = service.feedReads.count
        await model.connect()
        defer { model.setActive(false) }
        XCTAssertEqual(model.historyMode, .paged); XCTAssertFalse(model.plainFeed)
        XCTAssertEqual(model.timelineBefore, 0)
        XCTAssertEqual(service.historyReads, 2)
        XCTAssertEqual(service.feedReads.count, feedReads, "A session with paged history never reads the plain feed")
        XCTAssertEqual(model.maxFileBytes, FerryFileLimit.defaultBytes)
        XCTAssertNotNil(model.storageSession)
    }

    func testAFailedFirstReadDecidesNothingAndALateFeedPageCannotEnterANewSession() async throws {
        let service = ReleasedServer(), model = makeModel(client: service)
        service.rows = [Released.text(1), Released.text(2)]
        service.historyFailure = URLError(.timedOut)
        await model.connect()
        XCTAssertEqual(model.phase, .offline); XCTAssertEqual(model.historyMode, .undecided); XCTAssertNil(model.timelineBefore)
        XCTAssertTrue(service.feedReads.isEmpty, "No network answer is not a plain feed answer")

        service.historyFailure = nil
        service.holdFeed = true
        model.setActive(false); model.setActive(true)
        await waitUntil { service.holdingFeed }
        XCTAssertEqual(model.historyMode, .plain); XCTAssertNil(model.timelineBefore, "Still loading until a page comes back short")
        // The session ends while the page is in flight: its rows belong to nobody.
        model.disconnect()
        service.releaseFeed()
        await waitUntil { service.feedAnswers == 1 }
        try await Task.sleep(for: .milliseconds(50)) // Let the abandoned read run to its gate.
        XCTAssertTrue(model.messages.isEmpty); XCTAssertNil(model.timelineBefore); XCTAssertEqual(model.historyMode, .undecided)
    }
}

/// The released server's contract and nothing else: join, session, the plain feed, text and file sends, delete.
/// Every other route is recorded in `unsupported`, as a request such a server would answer 404 to.
@MainActor
private final class ReleasedServer: ScriptedServiceAPI {
    private let device = Device(id: "ios", name: "Test iPhone", createdAt: "2026-08-30T00:00:00Z")
    var rows: [String] = []
    var deletions: [Int] = []
    /// The server was replaced by a current one: the next session's history read is answered.
    var updated = false
    var historyFailure: Error?
    var holdFeed = false
    private(set) var historyReads = 0
    private(set) var feedReads: [String] = []
    /// Feed reads that were answered, held ones included once released.
    private(set) var feedAnswers = 0
    private(set) var sent: [String] = []
    private(set) var deleted: [String] = []
    private(set) var unsupported: [String] = []
    private var held: CheckedContinuation<Void, Never>?
    var holdingFeed: Bool { held != nil }
    func releaseFeed() { held?.resume(); held = nil }

    private func sequence(_ row: String) throws -> Int { Int(try Released.message(row).sequence) }
    func delete(_ n: Int) {
        rows.removeAll { (try? sequence($0)) == n }
        deletions.append(n)
    }
    private func missing(_ route: String) -> FerryAPIError {
        unsupported.append(route)
        return FerryAPIError(status: 404, code: "", message: "Ferry Server returned HTTP 404.")
    }

    func join(endpoint: ServerEndpoint, password: String, name: String) async throws -> AccessClaim { AccessClaim(device: device, token: "token") }
    func currentDevice(endpoint: ServerEndpoint, token: String) async throws -> Device { device }

    func history(endpoint: ServerEndpoint, token: String, source: HistorySource, before: Int64) async throws -> HistorySnapshot {
        historyReads += 1
        if let historyFailure { throw historyFailure }
        if updated { return try JSONDecoder().decode(HistorySnapshot.self, from: Released.snapshot) }
        throw FerryClient.ClientError.plainFeedOnly
    }

    func plainFeed(endpoint: ServerEndpoint, token: String, after: Int64, afterRetraction: Int64) async throws -> PlainFeedPage {
        XCTAssertEqual(endpoint.timeline, "default")
        feedReads.append("\(after)/\(afterRetraction)")
        if holdFeed { await withCheckedContinuation { held = $0 } }
        var page: [String] = [], next = Int(after)
        for row in rows {
            let n = try sequence(row)
            guard n > Int(after), page.count < PlainFeed.limit else { continue }
            page.append(row); next = n
        }
        let gone = Array(deletions.dropFirst(Int(afterRetraction)).prefix(PlainFeed.limit))
        feedAnswers += 1
        return try Released.decoded(Released.page(page, next: next, retracted: gone, nextRetraction: Int(afterRetraction) + gone.count))
    }

    func sendText(endpoint: ServerEndpoint, token: String, text: String, expiresIn: Int?) async throws -> MessagePayload {
        XCTAssertNil(expiresIn, "This server refuses a text send that carries anything but its text")
        return try await sendText(endpoint: endpoint, token: token, text: text)
    }
    func sendText(endpoint: ServerEndpoint, token: String, text: String) async throws -> MessagePayload {
        sent.append(text)
        let next = (try rows.map(sequence).max() ?? 0) + 1
        rows.append(Released.text(next, text))
        return try Released.message(Released.text(next, text, mine: true))
    }
    func sendFile(endpoint: ServerEndpoint, token: String, file: SelectedFile) async throws -> MessagePayload { throw FerryClient.ClientError.invalidResponse }
    func retract(endpoint: ServerEndpoint, token: String, id: String) async throws {
        deleted.append(id)
        if let row = rows.first(where: { (try? Released.message($0).id) == id }) { delete(try sequence(row)) }
    }

    // The current app's own reads, which a session on the plain feed must never make.
    func messages(endpoint: ServerEndpoint, token: String, after: Int64, afterRetraction: Int64) async throws -> MessagesPage {
        guard updated else { throw missing("messages?live_only") }
        return MessagesPage(messages: [], nextCursor: after, nextRetractionCursor: afterRetraction)
    }
    func timelines(endpoint: ServerEndpoint, token: String) async throws -> [TimelineInfo] {
        guard updated else { throw missing("timelines") }
        return [.defaultTimeline]
    }
    func tags(endpoint: ServerEndpoint, token: String) async throws -> TagCatalog { throw missing("tags") }
    func serverStorage(endpoint: ServerEndpoint, token: String) async throws -> ServerStorage { throw missing("server/storage") }
    func fileLimit(endpoint: ServerEndpoint, token: String) async throws -> Int64 { throw missing("settings/file-limit") }
    func timelineDetail(endpoint: ServerEndpoint, token: String, id: String) async throws -> TimelineDetail { throw missing("timelines/\(id)") }
    func linkPreviews(endpoint: ServerEndpoint, token: String) async throws -> Bool { throw missing("GET settings/link-previews") }
    func setLinkPreviews(endpoint: ServerEndpoint, token: String, enabled: Bool) async throws -> Bool { throw missing("PUT settings/link-previews") }
    func linkPreview(endpoint: ServerEndpoint, token: String, id: String, url: String) async throws -> LinkPreviewPayload { throw missing("link-preview") }
    func search(endpoint: ServerEndpoint, token: String, term: String, kind: HistoryFilter, before: Int64) async throws -> HistoryResults { throw missing("search") }
    func localAI(endpoint: ServerEndpoint, token: String, enabled: Bool?, revision: String?) async throws -> LocalAIStatus { throw missing("settings/local-ai") }
}
