import XCTest
@testable import Ferry

private enum Limit {
    static let device = #"{"id":"ios","name":"Test iPhone","created_at":"2026-08-30T00:00:00Z"}"#

    static func reply(_ request: URLRequest, _ status: Int, _ body: String) -> (HTTPURLResponse, Data) {
        (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
    }

    static func body(_ request: URLRequest) throws -> [String: Any] {
        let json: Any
        if let data = request.httpBody { json = try JSONSerialization.jsonObject(with: data) }
        else {
            let stream = try XCTUnwrap(request.httpBodyStream); stream.open(); defer { stream.close() }
            json = try JSONSerialization.jsonObject(with: stream)
        }
        return try XCTUnwrap(json as? [String: Any])
    }
}

extension FerryTests {
    // MARK: The shared rules (Web and Android use the same cases)

    func testFileLimitFormatUsesBinaryUnitsAndAtMostTwoDecimals() {
        XCTAssertEqual(FerryFileLimit.maxBytes, 60_129_542_144)
        XCTAssertEqual(FerryFileLimit.defaultBytes, 536_870_912)
        let cases: [(Int64, String)] = [(1, "1 B"), (1023, "1023 B"), (1024, "1 KB"), (1500, "1.46 KB"), (1536, "1.5 KB"),
                                        (536_870_912, "512 MB"), (1_610_612_736, "1.5 GB"), (60_129_542_144, "56 GB")]
        for (bytes, text) in cases { XCTAssertEqual(FileLimitFormat.formatLimit(bytes), text, "\(bytes)") }
        XCTAssertEqual(FileLimitFormat.rangeMessage, "Enter a size from 1 B to 56 GB.")
        XCTAssertEqual(TransferIO.overLimit("clip.mov", limit: 1500).localizedDescription,
                       "“clip.mov” is too large. The limit on this server is 1.46 KB per file.")
    }

    func testFileLimitFieldEditsExactUnitsAndParsesOnlyPlainDecimals() {
        func field(_ bytes: Int64) -> String {
            let edit = FileLimitFormat.editable(bytes)
            return edit.text + " " + edit.unit.rawValue
        }
        XCTAssertEqual(field(536_870_912), "512 MB")
        XCTAssertEqual(field(1500), "1500 B")
        XCTAssertEqual(field(1_610_612_736), "1536 MB")
        XCTAssertEqual(field(60_129_542_144), "56 GB")
        XCTAssertEqual(field(1), "1 B")

        XCTAssertEqual(FileLimitFormat.parse("512", unit: .megabytes), 536_870_912)
        XCTAssertEqual(FileLimitFormat.parse(" 1.5 ", unit: .gigabytes), 1_610_612_736)
        XCTAssertEqual(FileLimitFormat.parse("1.46", unit: .kilobytes), 1495) // round(1495.04)
        XCTAssertEqual(FileLimitFormat.parse("1", unit: .bytes), 1)
        XCTAssertEqual(FileLimitFormat.parse("56", unit: .gigabytes), FerryFileLimit.maxBytes)
        XCTAssertEqual(FileLimitFormat.parse("60129542144", unit: .bytes), FerryFileLimit.maxBytes)
        XCTAssertNil(FileLimitFormat.parse("60129542145", unit: .bytes), "One byte over the bound")
        XCTAssertNil(FileLimitFormat.parse("56.01", unit: .gigabytes))
        XCTAssertNil(FileLimitFormat.parse("57", unit: .gigabytes))
        for text in ["", " ", "0", "0.0", "-1", "abc", "1e3", "1,5", ".5", "5.", "+5", "1 024", "١٢"] {
            XCTAssertNil(FileLimitFormat.parse(text, unit: .megabytes), "“\(text)”")
        }
        XCTAssertEqual(FileLimitFormat.parse("0.5", unit: .bytes), 1, "Rounded to a whole byte")
        XCTAssertNil(FileLimitFormat.parse("0.4", unit: .bytes))
        XCTAssertFalse(FileLimitFormat.valid(0)); XCTAssertTrue(FileLimitFormat.valid(1))
        XCTAssertTrue(FileLimitFormat.valid(FerryFileLimit.maxBytes)); XCTAssertFalse(FileLimitFormat.valid(FerryFileLimit.maxBytes + 1))
    }

    func testFileLimitSliderIsLogarithmicMonotonicAndLandsOnWholeUnits() {
        XCTAssertEqual(FileLimitFormat.bytes(at: 0), 1)
        XCTAssertEqual(FileLimitFormat.bytes(at: 1), FerryFileLimit.maxBytes)
        XCTAssertEqual(FileLimitFormat.bytes(at: -1), 1)
        XCTAssertEqual(FileLimitFormat.bytes(at: 2), FerryFileLimit.maxBytes)
        XCTAssertEqual(FileLimitFormat.fraction(for: 1), 0)
        XCTAssertEqual(FileLimitFormat.fraction(for: FerryFileLimit.maxBytes), 1, accuracy: 1e-12)
        XCTAssertEqual(FileLimitFormat.bytes(at: FileLimitFormat.fraction(for: 536_870_912)), 536_870_912)
        var previous: Int64 = 0
        for step in 0...1000 {
            let bytes = FileLimitFormat.bytes(at: Double(step) / 1000)
            XCTAssertGreaterThanOrEqual(bytes, previous, "step \(step)")
            XCTAssertTrue(FileLimitFormat.valid(bytes))
            // A whole number of the largest unit not above it.
            XCTAssertFalse(FileLimitFormat.formatLimit(bytes).contains("."), "step \(step): \(bytes)")
            previous = bytes
        }
    }

    // MARK: Wire

    func testSessionReportsTheLimitAndOlderServersKeepTheDefault() async throws {
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let endpoint = try ServerEndpoint("http://127.0.0.1:8080")
        defer { URLStub.handler = nil }
        let cases: [(String, Int64?)] = [(#","max_file_bytes":1500"#, 1500), ("", FerryFileLimit.defaultBytes),
                                         (#","max_file_bytes":0"#, nil), (#","max_file_bytes":60129542145"#, nil)]
        for (field, expected) in cases {
            let body = #"{"device":"# + Limit.device + field + "}"
            URLStub.handler = { request in
                XCTAssertEqual(request.url?.path, "/api/v1/session")
                return Limit.reply(request, 200, body)
            }
            do {
                let info = try await client.sessionInfo(endpoint: endpoint, token: "device")
                XCTAssertEqual(info.maxFileBytes, expected, field)
            } catch {
                XCTAssertNil(expected, field)
                XCTAssertEqual(error as? FerryClient.ClientError, .invalidResponse, field)
            }
        }
        // The join reply may carry it too; an older server omits it.
        let claim = try JSONDecoder().decode(AccessClaim.self, from: Data((#"{"token":"t","max_file_bytes":2048,"device":"# + Limit.device + "}").utf8))
        XCTAssertEqual(claim.max_file_bytes, 2048)
        let older = try JSONDecoder().decode(AccessClaim.self, from: Data((#"{"token":"t","device":"# + Limit.device + "}").utf8))
        XCTAssertNil(older.max_file_bytes)
    }

    func testFileLimitRoutesAreServerWideWithExactBodiesAndDistinctConflicts() async throws {
        let client = FerryClient(session: URLSession(configuration: configuration()))
        let work = try ServerEndpoint("http://127.0.0.1:8080").scoped(String(repeating: "b", count: 32))
        URLStub.handler = { request in
            XCTAssertEqual(request.url?.path, "/api/v1/settings/file-limit", "Server-wide; the scope never prefixes it")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer device")
            switch request.httpMethod ?? "" {
            case "GET": return Limit.reply(request, 200, #"{"max_file_bytes":536870912}"#)
            case "PUT":
                let body = try Limit.body(request)
                XCTAssertEqual(body.keys.sorted(), ["expected_max_file_bytes", "max_file_bytes"])
                XCTAssertEqual((body["max_file_bytes"] as? NSNumber)?.int64Value, 60_129_542_144)
                XCTAssertEqual((body["expected_max_file_bytes"] as? NSNumber)?.int64Value, 536_870_912)
                return Limit.reply(request, 200, #"{"max_file_bytes":60129542144}"#)
            default:
                XCTFail("Unexpected \(request.httpMethod ?? "")"); throw URLError(.badURL)
            }
        }
        defer { URLStub.handler = nil }
        let read = try await client.fileLimit(endpoint: work, token: "device")
        XCTAssertEqual(read, 536_870_912)
        let saved = try await client.setFileLimit(endpoint: work, token: "device", bytes: 60_129_542_144, expected: 536_870_912)
        XCTAssertEqual(saved, 60_129_542_144)

        URLStub.handler = { request in
            Limit.reply(request, 409, #"{"error":{"code":"file_limit_changed","message":"the maximum file size changed on another device"}}"#)
        }
        do { _ = try await client.setFileLimit(endpoint: work, token: "device", bytes: 1024, expected: 536_870_912); XCTFail("409") }
        catch {
            XCTAssertEqual((error as? FerryAPIError)?.status, 409)
            XCTAssertEqual((error as? FerryAPIError)?.code, "file_limit_changed")
        }
        // A reply out of range, or storing something other than what was sent, is invalid.
        URLStub.handler = { request in Limit.reply(request, 200, #"{"max_file_bytes":0}"#) }
        do { _ = try await client.fileLimit(endpoint: work, token: "device"); XCTFail("Accepted 0") }
        catch { XCTAssertEqual(error as? FerryClient.ClientError, .invalidResponse) }
        URLStub.handler = { request in Limit.reply(request, 200, #"{"max_file_bytes":2048}"#) }
        do { _ = try await client.setFileLimit(endpoint: work, token: "device", bytes: 1024, expected: 2048); XCTFail("Accepted another value") }
        catch { XCTAssertEqual(error as? FerryClient.ClientError, .invalidResponse) }
        // Out-of-range values never reach the network.
        URLStub.handler = { request in XCTFail("Sent an invalid value"); return Limit.reply(request, 500, "") }
        do { _ = try await client.setFileLimit(endpoint: work, token: "device", bytes: FerryFileLimit.maxBytes + 1, expected: 1); XCTFail("Sent") }
        catch { XCTAssertEqual(error.localizedDescription, FileLimitFormat.rangeMessage) }
    }

    // MARK: One owner for every pre-upload check

    func testServerLimitGovernsQueueAndSendAndSettingsKeepsItCurrent() async throws {
        let service = FileLimitService(), model = makeModel(client: service)
        await model.connect()
        defer { model.setActive(false) }
        XCTAssertEqual(model.maxFileBytes, 1024, "The session's value")
        let folder = FileManager.default.temporaryDirectory
        let fits = folder.appending(path: "fits-\(UUID().uuidString).bin"), big = folder.appending(path: "big-\(UUID().uuidString).bin")
        try Data(count: 1024).write(to: fits); try Data(count: 1025).write(to: big)
        defer { for url in [fits, big] { try? FileManager.default.removeItem(at: url) } }

        model.selectFile(big)
        XCTAssertTrue(model.files.isEmpty)
        XCTAssertEqual(model.sendError, "“\(big.lastPathComponent)” is too large. The limit on this server is 1 KB per file.")
        model.selectFile(fits)
        XCTAssertEqual(model.files.count, 1); XCTAssertNil(model.sendError)

        // Another device raised it: Settings reads the new value, and a save names the value it showed.
        service.stored = 2048
        let read = try await model.readFileLimit()
        XCTAssertEqual(read, 2048); XCTAssertEqual(model.maxFileBytes, 2048)
        let saved = try await model.saveFileLimit(512)
        XCTAssertEqual(saved, 512); XCTAssertEqual(model.maxFileBytes, 512); XCTAssertEqual(service.expectations, [2048])

        // Lowered below a queued file: Send refuses before anything goes out, and the file stays queued.
        await model.send()
        XCTAssertEqual(model.sendError, "“\(fits.lastPathComponent)” is too large. The limit on this server is 512 B per file.")
        XCTAssertEqual(model.files.count, 1); XCTAssertEqual(service.uploads, 0)

        // A conflict changes nothing on the server or here.
        service.stored = 4096
        do { _ = try await model.saveFileLimit(1024); XCTFail("409") }
        catch { XCTAssertEqual((error as? FerryAPIError)?.code, "file_limit_changed") }
        XCTAssertEqual(model.maxFileBytes, 512); XCTAssertEqual(service.stored, 4096); XCTAssertEqual(service.expectations, [2048, 512])

        // A new session starts from what that server reports, never from the previous one's value.
        model.disconnect()
        XCTAssertEqual(model.maxFileBytes, FerryFileLimit.defaultBytes)
    }
}

/// A server whose limit is `stored`; writes follow the server's compare-and-set.
@MainActor
private final class FileLimitService: ScriptedServiceAPI {
    private let device = Device(id: "ios", name: "Test iPhone", createdAt: "2026-08-30T00:00:00Z")
    var stored: Int64 = 1024
    var expectations: [Int64] = []
    var uploads = 0
    func join(endpoint: ServerEndpoint, password: String, name: String) async throws -> AccessClaim { AccessClaim(device: device, token: "token") }
    func currentDevice(endpoint: ServerEndpoint, token: String) async throws -> Device { device }
    func sessionInfo(endpoint: ServerEndpoint, token: String) async throws -> SessionInfo {
        SessionInfo(device: device, features: ServerFeatures(), maxFileBytes: stored)
    }
    func messages(endpoint: ServerEndpoint, token: String, after: Int64, afterRetraction: Int64) async throws -> MessagesPage {
        MessagesPage(messages: [], nextCursor: after)
    }
    func sendText(endpoint: ServerEndpoint, token: String, text: String) async throws -> MessagePayload {
        throw FerryClient.ClientError.invalidResponse
    }
    func sendFile(endpoint: ServerEndpoint, token: String, file: SelectedFile) async throws -> MessagePayload {
        uploads += 1; throw FerryClient.ClientError.invalidResponse
    }
    func fileLimit(endpoint: ServerEndpoint, token: String) async throws -> Int64 { stored }
    func setFileLimit(endpoint: ServerEndpoint, token: String, bytes: Int64, expected: Int64) async throws -> Int64 {
        expectations.append(expected)
        guard expected == stored else {
            throw FerryAPIError(status: 409, code: "file_limit_changed", message: "the maximum file size changed on another device")
        }
        stored = bytes
        return bytes
    }
}
