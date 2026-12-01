import Foundation

// A server without paged history (the released v1.0.5, for example) answers `GET /api/v1/messages` with the
// plain forward feed only: `after`, `after_retraction` and `limit` in, four keys out. It ignores `history`,
// so the first history read of a session comes back as such a page instead of a snapshot. That answer, and
// nothing else, puts the session on the plain feed. No SwiftUI or UIKit here: this file is also compiled and
// exercised on Linux.

/// How this session reads the chat. Decided once per session, by what the server answered to the first
/// history read; a new session (another launch, join or server) decides again.
nonisolated enum HistoryMode: Equatable, Sendable {
    /// No history read has been answered yet. A failed read (no network, a server error) decides nothing.
    case undecided
    /// Paged history and change streams.
    case paged
    /// The plain forward feed: every message from the start, then new messages and deletions.
    case plain

    /// The mode after the first answered history read. A decided session keeps its mode.
    func deciding(plainAnswer: Bool) -> HistoryMode {
        guard self == .undecided else { return self }
        return plainAnswer ? .plain : .paged
    }
}

nonisolated enum PlainFeed {
    /// The contract's largest page, the one the released app asked for.
    static let limit = 200
    /// That contract's fixed maximum file size (64 MiB); such a server has no file size setting to read.
    static let maxFileBytes: Int64 = 64 << 20
    /// For the places that explain why a feature is missing on such a server.
    static let updateNote = "This Ferry server only supports sending, receiving and deleting. Update your Ferry server for the rest."

    /// Exactly the three parameters of the plain feed, in the released app's order. Nothing the server
    /// would have to ignore.
    static func query(after: Int64, afterRetraction: Int64) -> [URLQueryItem] {
        [URLQueryItem(name: "after", value: String(after)), URLQueryItem(name: "limit", value: String(limit)),
         URLQueryItem(name: "after_retraction", value: String(afterRetraction))]
    }

    /// Whether a 200 answer to a history read is really a plain feed page: a well-formed page that carries
    /// neither of the keys every history page has. Anything else (a malformed snapshot, an error document)
    /// is not evidence of a server without paged history.
    static func ignoredHistory(_ body: Data) -> Bool {
        (try? JSONDecoder().decode(HistoryProbe.self, from: body))?.plain == true
    }

    private nonisolated struct HistoryProbe: Decodable {
        let plain: Bool
        private enum Keys: String, CodingKey { case nextBefore = "next_before", hasMore = "has_more" }
        init(from decoder: Decoder) throws {
            _ = try PlainFeedPage(from: decoder)
            let keys = try decoder.container(keyedBy: Keys.self)
            plain = !keys.contains(.nextBefore) && !keys.contains(.hasMore)
        }
    }
}

/// One page of the plain feed: messages ascending by sequence after `after`, and the IDs deleted after
/// `after_retraction`, each with its own cursor.
nonisolated struct PlainFeedPage: Decodable, Sendable {
    let messages: [MessagePayload]
    let nextCursor: Int64
    let retractedIDs: [String]
    let nextRetractionCursor: Int64

    private enum CodingKeys: String, CodingKey {
        case messages
        case nextCursor = "next_cursor"
        case retractedIDs = "retracted_ids"
        case nextRetractionCursor = "next_retraction_cursor"
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        messages = try values.decode([MessagePayload].self, forKey: .messages)
        nextCursor = try values.decode(Int64.self, forKey: .nextCursor)
        // The released app read both deletion keys as optional, for servers older than deleting.
        retractedIDs = try values.decodeIfPresent([String].self, forKey: .retractedIDs) ?? []
        nextRetractionCursor = try values.decodeIfPresent(Int64.self, forKey: .nextRetractionCursor) ?? 0
        guard nextCursor >= 0, nextRetractionCursor >= 0 else {
            throw DecodingError.dataCorruptedError(forKey: .nextCursor, in: values, debugDescription: "Negative feed cursor")
        }
    }

    /// Where the two cursors stand after this page and whether the next page is read at once.
    /// The contract: continue until both lists are shorter than the limit. A cursor never moves back, and a
    /// full list that did not move its cursor is a stalled stream, not a backlog: reading it again at once
    /// would only spin, so it waits for the ordinary poll.
    func step(after: Int64, afterRetraction: Int64, limit: Int = PlainFeed.limit) -> PlainFeedStep {
        let cursor = max(after, nextCursor), retraction = max(afterRetraction, nextRetractionCursor)
        let more = (messages.count >= limit && cursor > after) || (retractedIDs.count >= limit && retraction > afterRetraction)
        return PlainFeedStep(cursor: cursor, retractionCursor: retraction, more: more)
    }
}

nonisolated struct PlainFeedStep: Equatable, Sendable {
    let cursor: Int64
    let retractionCursor: Int64
    /// More of the feed is waiting behind this page.
    let more: Bool
}
