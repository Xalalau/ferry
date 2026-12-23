import SwiftUI
import UIKit
import UniformTypeIdentifiers

@main struct ReceiptSender: App {
    var body: some Scene { WindowGroup { Sender() } }
}

struct Sender: View {
    @State private var present = false
    @State private var status = "Ready"
    @State private var photo = false

    var body: some View {
        VStack(spacing: 30) {
            Text(status)
            Button("Share receipt") { photo = false; present = true }
            Button("Share photo") { photo = true; present = true }
        }
        .sheet(isPresented: $present) {
            SystemShare(photo: photo) { success in
                status = success ? (photo ? "Photo delivered" : "Receipt delivered") : "Cancelled"
                present = false
            }
        }
    }
}

struct SystemShare: UIViewControllerRepresentable {
    let photo: Bool
    let result: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let file = Bundle.main.url(forResource: photo ? "Photo" : "Receipt", withExtension: photo ? "png" : "pdf")!
        let provider = NSItemProvider()
        provider.suggestedName = file.lastPathComponent
        provider.registerFileRepresentation(forTypeIdentifier: (photo ? UTType.png : UTType.pdf).identifier,
                                            fileOptions: [], visibility: .all) { reply in
            reply(file, false, nil)
            return nil
        }
        let config = UIActivityItemsConfiguration(itemProviders: [provider])
        let sheet = UIActivityViewController(activityItemsConfiguration: config)
        sheet.completionWithItemsHandler = { _, success, _, _ in
            DispatchQueue.main.async { result(success) }
        }
        return sheet
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
