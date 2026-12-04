import XCTest
@testable import Ferry

extension FerryTests {
    func testSessionReadsSharedPreviewPolicyAndOlderServersDefaultOff() async throws {
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let endpoint = try ServerEndpoint("http://127.0.0.1:8080")
        defer { URLStub.handler = nil }
        let values: [Bool?] = [nil, false, true]
        for value in values {
            URLStub.handler = { request in
                var json: [String: Any] = ["device": ["id": "ios", "name": "Phone", "created_at": "2026-08-30T00:00:00Z"]]
                if let value { json["link_previews"] = value }
                return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                        try JSONSerialization.data(withJSONObject: json))
            }
            let info = try await client.sessionInfo(endpoint: endpoint, token: "device")
            XCTAssertEqual(info.linkPreviews, value ?? false)
        }
    }

    func testPreviewSettingIsAuthenticatedAndServerWideFromANamedTimeline() async throws {
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let endpoint = try ServerEndpoint("http://127.0.0.1:8080").scoped(String(repeating: "ab", count: 16))
        defer { URLStub.handler = nil }
        URLStub.handler = { request in
            XCTAssertEqual(request.url?.path, "/api/v1/settings/link-previews")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer device")
            XCTAssertFalse(request.httpShouldHandleCookies)
            let enabled: Bool
            if request.httpMethod == "PUT" {
                let json: Any
                if let data = request.httpBody { json = try JSONSerialization.jsonObject(with: data) }
                else {
                    let stream = try XCTUnwrap(request.httpBodyStream)
                    stream.open(); defer { stream.close() }
                    json = try JSONSerialization.jsonObject(with: stream)
                }
                XCTAssertEqual(json as? [String: Bool], ["enabled": false])
                enabled = false
            } else {
                XCTAssertEqual(request.httpMethod, "GET")
                enabled = true
            }
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                    try JSONEncoder().encode(["enabled": enabled]))
        }
        let initial = try await client.linkPreviews(endpoint: endpoint, token: "device")
        XCTAssertTrue(initial)
        let saved = try await client.setLinkPreviews(endpoint: endpoint, token: "device", enabled: false)
        XCTAssertFalse(saved)
    }

    func testSharedPolicyBlocksPreviewReadsAndDropsResponsesAfterDisableOrDisconnect() async throws {
        let service = PreviewPolicyService(), model = makeModel(client: service)
        await model.connect()
        defer { model.setActive(false) }
        let message = try JSONDecoder().decode(MessagePayload.self, from: Data(
            #"{"id":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","sequence":1,"kind":"text","text":"https://example.com/news","sender_name":"Phone","created_at":"2026-08-30T00:00:00Z"}"#.utf8))
        XCTAssertFalse(model.linkPreviews)
        do {
            _ = try await model.linkPreview(for: message, url: "https://example.com/news", session: model.sessionID)
            XCTFail("A local preference cannot enable the shared policy")
        } catch { XCTAssertTrue(AppModel.cancelled(error)) }
        XCTAssertEqual(service.previewCalls, 0)

        try await model.refreshLinkPreviews(set: true)
        XCTAssertTrue(model.linkPreviews)
        let preview = Task { try await model.linkPreview(for: message, url: "https://example.com/news", session: model.sessionID) }
        await waitUntil { service.previewWaiter != nil }
        XCTAssertEqual(service.previewCalls, 1)
        try await model.refreshLinkPreviews(set: false)
        service.previewWaiter?.resume(); service.previewWaiter = nil
        let previewResult = await preview.result
        if case .success = previewResult { XCTFail("A reply arriving after previews were disabled was accepted") }

        service.holdSetting = true
        let enabling = Task { try await model.refreshLinkPreviews(set: true) }
        await waitUntil { service.settingWaiter != nil }
        model.disconnect()
        service.settingWaiter?.resume(); service.settingWaiter = nil
        let enablingResult = await enabling.result
        if case .success = enablingResult { XCTFail("An old server setting crossed the session boundary") }
        XCTAssertFalse(model.linkPreviews)
    }

    func testLateSessionPreviewSnapshotCannotUndoAnExplicitChange() async throws {
        for restoring in [false, true] {
            let service = PreviewPolicyService(), credentials = MemoryCredentials()
            service.enabled = true
            service.holdSession = true
            let model = makeModel(client: service, credentials: credentials)
            if restoring { credentials.token = "token" }
            defer { service.releaseWaiters(); model.setActive(false) }
            let connecting = Task {
                if restoring { await model.start() } else { await model.connect() }
            }
            await waitUntil { service.sessionWaiter != nil }
            _ = try XCTUnwrap(service.sessionWaiter)
            if !restoring { XCTAssertEqual(model.phase, .connected, "Settings can open during the join probe") }
            try await model.refreshLinkPreviews(set: false)
            service.sessionWaiter?.resume(); service.sessionWaiter = nil
            await connecting.value
            XCTAssertFalse(model.linkPreviews, "The earlier session snapshot must not restore previews")
            XCTAssertEqual(service.settingCalls, [false])
        }
    }

    func testOldPreviewReadsCannotOverwriteANewerReadWriteOrCancellation() async throws {
        for (write, cancelRead) in [(true, false), (false, false), (true, true)] {
            let service = PreviewPolicyService(), model = makeModel(client: service)
            service.enabled = true
            await model.connect()
            defer { service.releaseWaiters(); model.setActive(false) }
            service.holdRead = true
            let stale = Task { try await model.refreshLinkPreviews() }
            await waitUntil { service.readWaiter != nil }
            _ = try XCTUnwrap(service.readWaiter)
            service.holdRead = false
            if write { try await model.refreshLinkPreviews(set: false) }
            else {
                service.enabled = false
                try await model.refreshLinkPreviews()
            }
            if cancelRead { stale.cancel() }
            service.readWaiter?.resume(); service.readWaiter = nil
            let result = await stale.result
            if case .success = result { XCTFail("An obsolete policy read was accepted") }
            XCTAssertFalse(model.linkPreviews)
        }
    }

    func testLostPreviewWriteReplyRequiresAReadBeforeAnotherChange() async throws {
        for initial in [false, true] {
            let service = PreviewPolicyService(), model = makeModel(client: service)
            service.enabled = initial
            await model.connect()
            defer { model.setActive(false) }
            service.loseSettingReply = true
            do {
                try await model.refreshLinkPreviews(set: !initial)
                XCTFail("The write reply was lost")
            } catch { XCTAssertEqual((error as? URLError)?.code, .networkConnectionLost) }
            XCTAssertEqual(service.enabled, !initial, "A lost response does not mean the server rejected the write")
            XCTAssertFalse(model.linkPreviews, "An unconfirmed policy must not authorize preview traffic")
            service.loseSettingReply = false
            do {
                try await model.refreshLinkPreviews(set: initial)
                XCTFail("A new write needs a read of the unknown server state")
            } catch { XCTAssertTrue(error is TransferIssue) }
            XCTAssertEqual(service.settingCalls, [!initial], "No automatic retry or compensating write")
            try await model.refreshLinkPreviews()
            XCTAssertEqual(model.linkPreviews, !initial)
            try await model.refreshLinkPreviews(set: initial)
            XCTAssertEqual(model.linkPreviews, initial)
            XCTAssertEqual(service.settingCalls, [!initial, initial])
        }
    }

    func testCancelledPreviewWriteCannotReenableOrRaceARead() async throws {
        let service = PreviewPolicyService(), model = makeModel(client: service)
        await model.connect()
        defer { service.releaseWaiters(); model.setActive(false) }
        service.holdSetting = true
        let changing = Task { try await model.refreshLinkPreviews(set: true) }
        await waitUntil { service.settingWaiter != nil }
        _ = try XCTUnwrap(service.settingWaiter)
        // Even another caller cannot read an old value from ahead of an outstanding PUT.
        for request in [Bool?.none, Bool?.some(false)] {
            do {
                try await model.refreshLinkPreviews(set: request)
                XCTFail("A policy write is still in progress")
            } catch { XCTAssertTrue(error is TransferIssue) }
        }
        XCTAssertEqual(service.readCalls, 0)
        XCTAssertEqual(service.settingCalls, [true])
        changing.cancel()
        service.holdSetting = false
        service.settingWaiter?.resume(); service.settingWaiter = nil
        let result = await changing.result
        if case .success = result { XCTFail("The cancelled write's response was accepted") }
        XCTAssertTrue(service.enabled, "The server may commit a cancelled request")
        XCTAssertFalse(model.linkPreviews)
        do {
            try await model.refreshLinkPreviews(set: false)
            XCTFail("Cancellation leaves an unknown outcome that needs a read")
        } catch { XCTAssertTrue(error is TransferIssue) }
        XCTAssertEqual(service.settingCalls, [true])
        try await model.refreshLinkPreviews()
        XCTAssertTrue(model.linkPreviews, "Only the explicit fresh read can confirm that the server enabled previews")
        try await model.refreshLinkPreviews(set: false)
        XCTAssertFalse(model.linkPreviews)
    }
}

@MainActor
private final class PreviewPolicyService: ScriptedServiceAPI {
    private let device = Device(id: "ios", name: "Phone", createdAt: "2026-08-30T00:00:00Z")
    var enabled = false
    var holdSetting = false
    var holdSession = false
    var holdRead = false
    var loseSettingReply = false
    var previewCalls = 0
    var readCalls = 0
    var settingCalls: [Bool] = []
    var previewWaiter: CheckedContinuation<Void, Never>?
    var settingWaiter: CheckedContinuation<Void, Never>?
    var sessionWaiter: CheckedContinuation<Void, Never>?
    var readWaiter: CheckedContinuation<Void, Never>?

    func releaseWaiters() {
        previewWaiter?.resume(); previewWaiter = nil
        settingWaiter?.resume(); settingWaiter = nil
        sessionWaiter?.resume(); sessionWaiter = nil
        readWaiter?.resume(); readWaiter = nil
    }

    func join(endpoint: ServerEndpoint, password: String, name: String) async throws -> AccessClaim { AccessClaim(device: device, token: "token") }
    func currentDevice(endpoint: ServerEndpoint, token: String) async throws -> Device { device }
    func sessionInfo(endpoint: ServerEndpoint, token: String) async throws -> SessionInfo {
        let snapshot = enabled
        if holdSession { await withCheckedContinuation { sessionWaiter = $0 } }
        return SessionInfo(device: device, features: ServerFeatures(), linkPreviews: snapshot)
    }
    func messages(endpoint: ServerEndpoint, token: String, after: Int64, afterRetraction: Int64) async throws -> MessagesPage {
        MessagesPage(messages: [], nextCursor: after)
    }
    func sendText(endpoint: ServerEndpoint, token: String, text: String) async throws -> MessagePayload { throw FerryClient.ClientError.invalidResponse }
    func sendFile(endpoint: ServerEndpoint, token: String, file: SelectedFile) async throws -> MessagePayload { throw FerryClient.ClientError.invalidResponse }
    func linkPreviews(endpoint: ServerEndpoint, token: String) async throws -> Bool {
        readCalls += 1
        let snapshot = enabled
        if holdRead { await withCheckedContinuation { readWaiter = $0 } }
        return snapshot
    }
    func setLinkPreviews(endpoint: ServerEndpoint, token: String, enabled: Bool) async throws -> Bool {
        settingCalls.append(enabled)
        if holdSetting { await withCheckedContinuation { settingWaiter = $0 } }
        self.enabled = enabled
        if loseSettingReply { throw URLError(.networkConnectionLost) }
        return enabled
    }
    func linkPreview(endpoint: ServerEndpoint, token: String, id: String, url: String) async throws -> LinkPreviewPayload {
        previewCalls += 1
        await withCheckedContinuation { previewWaiter = $0 }
        return LinkPreviewPayload(title: "Harbor news", description: "", image: nil)
    }
}
