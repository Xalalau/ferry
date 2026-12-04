import XCTest
@testable import Ferry

/// Byte counts reported from URLSession's delegate queue or the main actor.
private final class SeenBytes: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [Int64] = []
    func add(_ value: Int64) { lock.withLock { values.append(value) } }
    var all: [Int64] { lock.withLock { values } }
}

extension FerryTests {
    // MARK: The Export screen's choice

    func testExportChoiceDefaultsToTheFolderExportAndExplainsEachOption() {
        XCTAssertEqual(ExportMethod.initial, .folder, "The existing folder export stays the default")
        XCTAssertEqual(ExportMethod.allCases, [.zip, .folder])
        XCTAssertEqual(ExportMethod.zip.line, "One ZIP: a single file with the transcript and originals.")
        XCTAssertEqual(ExportMethod.folder.line, "One file at a time: a folder you choose; can resume later.")
    }

    func testByteProgressReportsTheFirstBytesEachMiBAndTheExactTotal() {
        var steps = ByteProgress()
        XCTAssertTrue(steps.advance(to: 10, final: false))
        XCTAssertFalse(steps.advance(to: 500_000, final: false))
        XCTAssertTrue(steps.advance(to: 1 << 20, final: false))
        XCTAssertFalse(steps.advance(to: (1 << 20) + 5, final: false))
        XCTAssertTrue(steps.advance(to: (3 << 20) + 1, final: false))
        XCTAssertTrue(steps.advance(to: (3 << 20) + 9, final: true))
        XCTAssertFalse(steps.advance(to: (3 << 20) + 9, final: true))
        XCTAssertEqual(steps.reported, (3 << 20) + 9)
    }

    // MARK: Wire: the Web's request

    func testExportZipRequestsTheWebTicketInTheOpenTimelineAndReadsItWithoutTheBearer() async throws {
        let timeline = String(repeating: "ab", count: 16), ticket = String(repeating: "Ab_-", count: 10) + "xyz"
        let endpoint = try ServerEndpoint("http://127.0.0.1:8080").scoped(timeline)
        let link = FerryClient.zipLinkRequest(endpoint, token: "device")
        XCTAssertEqual(link.url?.absoluteString, "http://127.0.0.1:8080/api/v1/timelines/\(timeline)/export/zip-link")
        XCTAssertEqual(link.httpMethod, "POST")
        XCTAssertEqual(link.value(forHTTPHeaderField: "Authorization"), "Bearer device")
        XCTAssertNil(link.httpBody, "No JSON: the server refuses a body")
        XCTAssertNil(link.value(forHTTPHeaderField: "Content-Type"))
        XCTAssertEqual(FerryClient.zipLinkRequest(try ServerEndpoint("http://127.0.0.1:8080"), token: "device").url?.path,
                       "/api/v1/export/zip-link", "Default keeps the unprefixed route")
        let read = FerryClient.zipDownloadRequest(endpoint, path: "/api/v1/export/downloads/\(ticket)")
        XCTAssertEqual(read.url?.absoluteString, "http://127.0.0.1:8080/api/v1/export/downloads/\(ticket)")
        XCTAssertNil(read.value(forHTTPHeaderField: "Authorization"))
        XCTAssertEqual(read.value(forHTTPHeaderField: "Accept"), "application/zip")
        XCTAssertFalse(read.httpShouldHandleCookies)

        // A completed streaming response has its end-of-central-directory record.
        let zip = Data((0..<599_978).map { UInt8($0 % 251) })
            + Data([0x50, 0x4b, 0x05, 0x06] + Array(repeating: UInt8(0), count: 18))
        defer { URLStub.handler = nil }
        URLStub.handler = { request in
            let path = request.url?.path ?? ""
            if path.hasSuffix("/export/zip-link") {
                XCTAssertEqual(path, "/api/v1/timelines/\(timeline)/export/zip-link")
                XCTAssertEqual(request.httpMethod, "POST")
                XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer device")
                let body = #"{"url":"/api/v1/export/downloads/\#(ticket)","expires_at":"2026-11-29T10:02:00Z"}"#
                return (HTTPURLResponse(url: request.url!, statusCode: 201, httpVersion: nil,
                                        headerFields: ["Content-Type": "application/json"])!, Data(body.utf8))
            }
            XCTAssertEqual(path, "/api/v1/export/downloads/\(ticket)")
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil,
                                    headerFields: ["Content-Type": "application/zip"])!, zip)
        }
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let seen = SeenBytes()
        let file = try await client.exportZip(endpoint: endpoint, token: "device", name: "Ferry-x.zip") { seen.add($0) }
        XCTAssertEqual(file.url.lastPathComponent, "Ferry-x.zip")
        XCTAssertEqual(try Data(contentsOf: file.url), zip)
        let reported = seen.all
        XCTAssertEqual(reported.last, 600_000, "The exact total at the end")
        XCTAssertEqual(reported, reported.sorted())
        XCTAssertEqual(Set(reported).count, reported.count)
    }

    func testZIPDownloadRequiresItsCompleteEndRecordBeforeOfferingASave() async throws {
        let ticket = String(repeating: "A", count: 43), endpoint = try ServerEndpoint("http://127.0.0.1:8080")
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let sealed = Data([0x50, 0x4b, 0x05, 0x06] + Array(repeating: UInt8(0), count: 16) + [3, 0, 65, 66, 67])
        defer { URLStub.handler = nil }
        for (bytes, valid) in [(Data(repeating: 0x2a, count: 100), false), (Data(sealed.dropLast()), false), (sealed, true)] {
            URLStub.handler = { request in
                if request.httpMethod == "POST" {
                    let reply = Data(#"{"url":"/api/v1/export/downloads/\#(ticket)","expires_at":"2026-12-04T12:00:00Z"}"#.utf8)
                    return (HTTPURLResponse(url: request.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!, reply)
                }
                return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil,
                                        headerFields: ["Content-Type": "application/zip"])!, Data(bytes))
            }
            do {
                _ = try await client.exportZip(endpoint: endpoint, token: "device", name: "archive.zip") { _ in }
                XCTAssertTrue(valid, "Enough bytes without a complete footer must not count as a ZIP")
            } catch {
                XCTAssertFalse(valid, "A complete footer with its comment is accepted")
                XCTAssertTrue(error is TransferIssue)
            }
        }
    }

    // MARK: The model: name, progress, cancellation

    func testOneZipIsNamedFromTheManifestAndLeavingTheAppDropsThePartialFile() async throws {
        let service = ZIPService(), model = makeModel(client: service)
        await model.connect()
        defer { model.setActive(false) }
        let seen = SeenBytes()
        let zip = try await model.exportZip { seen.add($0) }
        XCTAssertEqual(zip.url.lastPathComponent, "Ferry-\(ZIPService.archive).zip", "The Web's download name")
        XCTAssertEqual(service.scopes, [ServerEndpoint.defaultTimeline])
        XCTAssertFalse(model.exporting)
        await waitUntil { seen.all.count == 2 }
        XCTAssertEqual(seen.all.sorted(), [10, 30])

        // Leaving the app (and the lock) cancels a running ZIP; its private file goes with it.
        service.hold = true
        let running = Task { try await model.exportZip { _ in } }
        await waitUntil { service.partial != nil }
        XCTAssertTrue(model.exporting)
        XCTAssertTrue(model.timelineBusy, "A timeline switch waits for it or for Stop")
        let partial = try XCTUnwrap(service.partial)
        XCTAssertTrue(FileManager.default.fileExists(atPath: partial.path))
        model.setActive(false)
        do { _ = try await running.value; XCTFail("Expected cancellation") }
        catch { XCTAssertTrue(AppModel.cancelled(error), "\(error)") }
        XCTAssertFalse(model.exporting)
        XCTAssertFalse(FileManager.default.fileExists(atPath: partial.path))
    }
}

/// A server with one archive. `hold` keeps the ZIP read open until it is cancelled.
private final class ZIPService: ScriptedServiceAPI {
    static let archive = String(repeating: "cd", count: 16)
    private let device = Device(id: "ios", name: "Test iPhone", createdAt: "2026-08-30T00:00:00Z")
    var scopes: [String] = []
    var hold = false
    var partial: URL?
    func join(endpoint: ServerEndpoint, password: String, name: String) async throws -> AccessClaim { AccessClaim(device: device, token: "token") }
    func currentDevice(endpoint: ServerEndpoint, token: String) async throws -> Device { device }
    func messages(endpoint: ServerEndpoint, token: String, after: Int64, afterRetraction: Int64) async throws -> MessagesPage {
        MessagesPage(messages: [], nextCursor: after)
    }
    func sendText(endpoint: ServerEndpoint, token: String, text: String) async throws -> MessagePayload {
        throw FerryClient.ClientError.invalidResponse
    }
    func sendFile(endpoint: ServerEndpoint, token: String, file: SelectedFile) async throws -> MessagePayload {
        throw FerryClient.ClientError.invalidResponse
    }
    func manifest(endpoint: ServerEndpoint, token: String, after: Int64, revision: String?) async throws -> ArchivePage {
        try JSONDecoder().decode(ArchivePage.self, from: Data(
            #"{"archive_id":"\#(Self.archive)","revision":"r1","next_cursor":0,"has_more":false,"items":[]}"#.utf8))
    }
    func exportZip(endpoint: ServerEndpoint, token: String, name: String,
                   progress: @escaping @Sendable (Int64) -> Void) async throws -> TransferFile {
        scopes.append(endpoint.timeline)
        let file = try TransferFile(name: name)
        try Data(count: 30).write(to: file.url)
        if hold {
            partial = file.directory
            try await Task.sleep(for: .seconds(30))
        }
        progress(10); progress(30)
        return file
    }
}
