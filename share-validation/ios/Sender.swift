import SwiftUI
import UIKit
import UniformTypeIdentifiers

@main struct ReceiptSender: App {
    var body: some Scene { WindowGroup { Sender() } }
}

// These diagnostics live in the synthetic sender's container and contain no payloads.
private func record(_ event: String, error: Error? = nil) {
    var line = event
    if let error {
        let issue = error as NSError
        line += " \(issue.domain) \(issue.code): \(issue.localizedDescription)"
        if let underlying = issue.userInfo[NSUnderlyingErrorKey] as? NSError {
            line += " (\(underlying.domain) \(underlying.code))"
        }
    }
    NSLog("ReceiptSender: %@", line)
    let dest = FileManager.default.temporaryDirectory
        .appendingPathComponent("sender-\(Date().timeIntervalSince1970)-\(UUID()).log")
    try? (line + "\n").write(to: dest, atomically: true, encoding: .utf8)
}

private func temporaryCopy(of file: URL) throws -> URL {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
    let copy = dir.appendingPathComponent(file.lastPathComponent)
    try FileManager.default.copyItem(at: file, to: copy)
    return copy
}

private enum ShareKind: String, Identifiable {
    case receipt, coordinated, fileURL, data, photo
    var id: String { rawValue }
}

struct Sender: View {
    @State private var item: ShareKind?
    @State private var status = "Ready"

    var body: some View {
        VStack(spacing: 30) {
            Text(status)
            Button("Share receipt") { item = .receipt }
            Button("Share coordinated PDF") { item = .coordinated }
            Button("Share file URL") { item = .fileURL }
            Button("Share PDF data") { item = .data }
            Button("Share photo") { item = .photo }
        }
        .sheet(item: $item) { kind in
            SystemShare(kind: kind) { success in
                status = success ? (kind == .photo ? "Photo delivered" : "Receipt delivered") : "Cancelled"
                item = nil
            }
        }
    }
}

private struct SystemShare: UIViewControllerRepresentable {
    let kind: ShareKind
    let result: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let photo = kind == .photo
        let file = Bundle.main.url(forResource: photo ? "Photo" : "Receipt", withExtension: photo ? "png" : "pdf")!
        let sheet: UIActivityViewController
        if kind == .fileURL {
            do {
                let url = try temporaryCopy(of: file)
                record("Offering file URL \(url.lastPathComponent)")
                sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            } catch {
                record("Cannot prepare file URL", error: error)
                fatalError("Cannot prepare file URL")
            }
        } else {
            let provider = NSItemProvider()
            provider.suggestedName = file.lastPathComponent
            let type = photo ? UTType.png : UTType.pdf
            record("Offering provider \(type.identifier)")
            if kind == .data {
                provider.registerDataRepresentation(forTypeIdentifier: type.identifier, visibility: .all) { reply in
                    let progress = Progress(totalUnitCount: 1)
                    DispatchQueue.global(qos: .userInitiated).async {
                        defer { progress.completedUnitCount = 1 }
                        do {
                            let data = try Data(contentsOf: file)
                            if progress.isCancelled { throw CancellationError() }
                            record("Returning PDF data (\(data.count) bytes)")
                            reply(data, nil)
                        } catch {
                            record("Cannot return PDF data", error: error)
                            reply(nil, error)
                        }
                    }
                    return progress
                }
            } else {
                let coordinated = kind == .coordinated
                provider.registerFileRepresentation(forTypeIdentifier: type.identifier,
                                                    fileOptions: [], visibility: .all) { reply in
                    let progress = Progress(totalUnitCount: 1)
                    DispatchQueue.global(qos: .userInitiated).async {
                        defer { progress.completedUnitCount = 1 }
                        do {
                            record("Loading \(type.identifier)")
                            let copy = try temporaryCopy(of: file)
                            if progress.isCancelled { throw CancellationError() }
                            record("Returning temporary copy \(copy.lastPathComponent), coordinated=\(coordinated)")
                            reply(copy, coordinated, nil)
                        } catch {
                            record("Cannot return \(type.identifier)", error: error)
                            reply(nil, false, error)
                        }
                    }
                    return progress
                }
            }
            let config = UIActivityItemsConfiguration(itemProviders: [provider])
            sheet = UIActivityViewController(activityItemsConfiguration: config)
        }
        sheet.completionWithItemsHandler = { _, success, _, error in
            record("Completed \(kind.rawValue), success=\(success)", error: error)
            DispatchQueue.main.async { result(success && error == nil) }
        }
        return sheet
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
