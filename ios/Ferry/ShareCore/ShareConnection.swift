import Foundation

/// Installed by the app only after authentication. No token, draft or unlocked
/// flag crosses the App Group. The extension reads the existing Keychain item.
struct ShareConnection: Codable, Equatable {
    let origin: String
    let deviceID: String
    let lockRecord: Data
    let expiresIn: Int?

    static let unavailable = TransferIssue("Open FerryDrop and connect to your server before sharing.")
    static let changed = TransferIssue("Your connection or settings changed. Close this sheet and share again.")

    static var location: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.max1874.ferrydrop.share")?
            .appending(path: "Library/Caches/FerryShare.json")
    }

    static func remove(at file: URL?) throws {
        guard let file else { return }
        do { try FileManager.default.removeItem(at: file) }
        catch let error as CocoaError where error.code == .fileNoSuchFile { }
    }

    func save(to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: file, options: [.atomic, .completeFileProtection])
    }

    static func load(from file: URL? = location) throws -> ShareConnection {
        guard let file, let data = try? Data(contentsOf: file),
              let record = try? JSONDecoder().decode(Self.self, from: data),
              (try? ServerEndpoint(record.origin).origin) == record.origin,
              !record.deviceID.isEmpty, MessageExpiry.valid(record.expiresIn),
              record.lockRecord.isEmpty || record.lockRecord.count == 48 else { throw unavailable }
        return record
    }

    func token(credentials: CredentialStoring = KeychainCredentialStore(), file: URL? = location) throws -> String {
        guard try Self.load(from: file) == self else { throw Self.changed }
        guard let token = try credentials.token(for: origin), !token.isEmpty else { throw Self.unavailable }
        return token
    }
}
