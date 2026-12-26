import Foundation
import SwiftUI

/// Simulator-only container for the unmodified FerryShare extension. Get a fresh
/// server session and populate the same App Group and Keychain as the full app.
@main struct ConnectionFixture: App {
    @State private var state = "Connecting"
    private struct Claim: Decodable {
        struct Device: Decodable { let id: String }
        let device: Device
        let token: String
    }
    var body: some Scene {
        WindowGroup {
            Text(state).task {
                do {
                    let origin = "http://127.0.0.1:8080"
                    var request = URLRequest(url: URL(string: origin + "/api/v1/access/join")!)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("iphone", forHTTPHeaderField: "X-Ferry-Device-Kind")
                    request.httpBody = try JSONSerialization.data(withJSONObject: ["device_name": "Share host", "password": ""])
                    let (data, _) = try await URLSession.shared.data(for: request)
                    let claim = try JSONDecoder().decode(Claim.self, from: data)
                    let store = ShareConnectionStore()
                    guard let file = store.file else { throw ShareConnection.unavailable }
                    try store.credentials.save(token: claim.token, for: origin)
                    let connection = ShareConnection(origin: origin, deviceID: claim.device.id, lockRecord: Data(), expiresIn: nil)
                    try connection.save(to: file)
                    guard try store.token(for: connection) == claim.token else { throw ShareConnection.changed }
                    state = "Connected"
                } catch { state = "Could not connect" }
            }
        }
    }
}
