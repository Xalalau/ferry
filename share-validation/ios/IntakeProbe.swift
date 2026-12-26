import Foundation
import UniformTypeIdentifiers

// Keep Foundation's PDF data registration, but force the first, file-based
// request to return the same nested copy failure observed in the simulator.
nonisolated private final class CopyFailureProvider: NSItemProvider {
    override func loadFileRepresentation(forTypeIdentifier typeIdentifier: String,
        completionHandler: @escaping @Sendable (URL?, (any Error)?) -> Void) -> Progress {
        precondition(typeIdentifier == UTType.pdf.identifier)
        let missing = NSError(domain: NSItemProvider.errorDomain, code: -1)
        let copy = NSError(domain: NSItemProvider.errorDomain, code: -1,
                           userInfo: [NSUnderlyingErrorKey: missing])
        let failure = NSError(domain: NSItemProvider.errorDomain,
                              code: NSItemProvider.ErrorCode.itemUnavailableError.rawValue,
                              userInfo: [NSUnderlyingErrorKey: copy])
        completionHandler(nil, failure)
        return Progress(totalUnitCount: 1)
    }
}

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
            guard case .files(let files) = request, files.count == 1, let file = files.first else {
                fatalError("Expected a single PDF")
            }
            precondition(file.name == "Receipt.pdf" && file.mediaType == "application/pdf" && file.size == limit)
            let received = try withExtendedLifetime(file) {
                let url: URL
                switch file.contents {
                case .dropped(let copy): url = copy.url
                case .snapshot(let owner, false): url = owner.url
                default: fatalError("Missing private PDF copy")
                }
                precondition(url.resolvingSymlinksInPath() != fixture.resolvingSymlinksInPath())
                return try Data(contentsOf: url)
            }
            precondition(received == bytes)
            print("PASS PDF via \(kind) provider, preserved name, MIME type and all \(received.count) bytes")
        }

        let recovered = CopyFailureProvider()
        recovered.suggestedName = "Temporary receipt.pdf"
        recovered.registerDataRepresentation(forTypeIdentifier: UTType.pdf.identifier, visibility: .all) { reply in
            reply(bytes, nil)
            return nil
        }
        recovered.registerDataRepresentation(forTypeIdentifier: UTType.fileURL.identifier, visibility: .all) { _ in
            fatalError("Unexpected raw file URL request")
        }
        let saved = try await ShareRequest.load([recovered], limit: limit)
        guard case .files(let recoveredFiles) = saved, recoveredFiles.count == 1,
              let pdf = recoveredFiles.first, case .snapshot(let owner, false) = pdf.contents else {
            fatalError("Expected private PDF snapshot after copy failure")
        }
        let contents = try Data(contentsOf: owner.url)
        precondition(pdf.name == "Temporary receipt.pdf" && pdf.mediaType == "application/pdf")
        precondition(pdf.size == limit && contents == bytes)
        print("PASS failed PDF file representation recovered through data with exact bytes, name and MIME")
        do {
            _ = try await ShareRequest.load([recovered], limit: limit - 1)
            fatalError("Oversized recovered PDF reached review")
        } catch let failure as TransferIssue {
            precondition(failure.message.contains("too large"))
            print("PASS PDF recovery enforces the server limit")
        }

        let long = String(repeating: "é", count: 32_769)
        let longInput = NSItemProvider(object: long as NSString)
        let prepared = try await ShareRequest.load([longInput], limit: 100_000)
        guard case .files(let textFiles) = prepared, textFiles.count == 1, let textFile = textFiles.first,
              case .snapshot(let copy, false) = textFile.contents else { fatalError("Missing private UTF-8 snapshot") }
        let content = try Data(contentsOf: copy.url)
        precondition(textFile.name == "Shared text.txt" && textFile.mediaType == "text/plain")
        precondition(textFile.size == Int64(long.utf8.count) && content == Data(long.utf8))
        print("PASS UTF-8 text converted to private file with original bytes")
        try await checkLargeTextUpload()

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

    @MainActor private static func checkLargeTextUpload() async throws {
        // Exercise the upload serializer one byte above its in-memory paste limit.
        let size = Int(TransferIO.pasteLimit) + 1
        let request = try await ShareRequest.textMessage(String(repeating: "x", count: size), limit: Int64(size))
        guard case .files(let files) = request, files.count == 1, let file = files.first,
              case .snapshot(_, false) = file.contents else { fatalError("Large text requires a disk snapshot") }
        precondition(file.size == Int64(size))
        let header = Data("header".utf8), trailer = Data("trailer".utf8)
        let body = try await TransferIO.multipart(file, header: header, trailer: trailer)
        let encoded = try Data(contentsOf: body.url, options: .mappedIfSafe)
        let end = header.count + size
        precondition(encoded.count == end + trailer.count)
        precondition(encoded.prefix(header.count) == header && encoded.suffix(trailer.count) == trailer)
        let block = Data(repeating: 0x78, count: 1 << 20)
        for start in stride(from: header.count, to: end, by: block.count) {
            let count = min(block.count, end - start)
            precondition(encoded[start..<(start + count)] == block.prefix(count))
        }
        print("PASS 64 MiB + 1 byte text serialized intact by TransferIO.multipart")
    }
}
