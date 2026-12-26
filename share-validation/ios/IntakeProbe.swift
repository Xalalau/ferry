import Foundation
import UniformTypeIdentifiers

// The host and provider run in one process on macOS. No server, app, or share sheet is involved.
@main struct IntakeProbe {
    @MainActor static func main() async throws {
        let fixture = URL(fileURLWithPath: CommandLine.arguments[1])
        let bytes = try Data(contentsOf: fixture)
        precondition(bytes.count == 638 && bytes.starts(with: Data("%PDF".utf8)))
        let limit = Int64(bytes.count)

        let direct = NSItemProvider()
        direct.suggestedName = fixture.lastPathComponent
        direct.registerFileRepresentation(forTypeIdentifier: UTType.pdf.identifier, fileOptions: [], visibility: .all) { reply in
            reply(fixture, false, nil)
            return nil
        }
        let data = NSItemProvider()
        data.suggestedName = fixture.lastPathComponent
        data.registerDataRepresentation(forTypeIdentifier: UTType.pdf.identifier, visibility: .all) { reply in
            reply(bytes, nil)
            return nil
        }
        for (kind, provider) in [("file", direct), ("data", data)] {
            let request = try await ShareRequest.load([provider], limit: limit)
            guard case .files(let files) = request, files.count == 1, let file = files.first,
                  case .dropped(let copy) = file.contents else { fatalError("Missing private copy") }
            precondition(file.name == "Receipt.pdf" && file.mediaType == "application/pdf" && file.size == limit)
            let received = try Data(contentsOf: copy.url)
            precondition(copy.url != fixture && received == bytes)
            print("PASS PDF via \(kind) provider, preserved name, MIME type and all \(received.count) bytes")
        }

        let long = String(repeating: "é", count: 32_769)
        let longInput = NSItemProvider(object: long as NSString)
        let prepared = try await ShareRequest.load([longInput], limit: 100_000)
        guard case .files(let textFiles) = prepared, textFiles.count == 1, let textFile = textFiles.first,
              case .pasted(let content) = textFile.contents else { fatalError("Missing UTF-8 text attachment") }
        precondition(textFile.name == "Shared text.txt" && textFile.mediaType == "text/plain" && content == Data(long.utf8))
        print("PASS UTF-8 text converted to file with original bytes")

        let multiple = try await ShareRequest.load([NSItemProvider(object: "one" as NSString),
                                                   NSItemProvider(object: "two" as NSString)], limit: 100_000)
        guard case .text(let combined) = multiple, combined == "one\ntwo" else { fatalError("Multiple text items") }
        let many = try await ShareRequest.load(Array(repeating: data, count: 17), limit: limit)
        guard case .files(let selection) = many, selection.count == 17 else { fatalError("Selection cut off") }
        let groups = ShareQueue(.files(Array(repeating: textFile, count: 202)), expiresIn: nil)
        let identifiers = groups.files.compactMap { $0.batchID }
        precondition(identifiers.count == 202 && Set(identifiers.prefix(200)).count == 1 &&
                     Set(identifiers.suffix(2)).count == 1 && identifiers[0] != identifiers[200])
        print("PASS multiple text items, 17 providers and groups of 200 + 2")

        let missing = NSItemProvider()
        missing.registerFileRepresentation(forTypeIdentifier: UTType.pdf.identifier, fileOptions: [], visibility: .all) { reply in
            reply(nil, false, NSError(domain: NSItemProvider.errorDomain, code: NSItemProvider.ErrorCode.itemUnavailableError.rawValue))
            return nil
        }
        do {
            _ = try await ShareRequest.load([data, missing], limit: limit)
            fatalError("An incomplete selection reached review")
        } catch let failure as TransferIssue {
            precondition(failure.message.contains("Save it to Files"))
            print("PASS unavailable PDF rejects the entire selection with recovery instructions")
        }
        do {
            _ = try await ShareRequest.load([direct], limit: limit - 1)
            fatalError("An oversized file reached review")
        } catch let failure as TransferIssue {
            precondition(failure.message.contains("too large"))
            print("PASS one-byte-over-limit PDF rejected")
        }
    }
}
