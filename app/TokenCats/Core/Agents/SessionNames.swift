import Foundation

/// Names the user gave agent sessions, by session id. A session without one shows its terminal or folder name.
struct SessionNames: Codable, Equatable, Sendable {
    static let maxLength = 40

    private(set) var names: [String: String] = [:]

    subscript(id: String) -> String? { names[id] }

    /// Trims the name and cuts it at `maxLength`; a blank name brings the session's own name back.
    /// True when anything changed.
    @discardableResult
    mutating func set(_ name: String, for id: String) -> Bool {
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxLength))
        let next = trimmed.isEmpty ? nil : trimmed
        guard names[id] != next else { return false }
        names[id] = next
        return true
    }

    /// Forgets the names of sessions that are gone. True when anything changed.
    @discardableResult
    mutating func keep(_ ids: Set<String>) -> Bool {
        let kept = names.filter { ids.contains($0.key) }
        guard kept.count != names.count else { return false }
        names = kept
        return true
    }
}
