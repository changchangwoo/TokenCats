import Foundation

/// A dotted release number such as "2.1.335", compared part by part.
struct AgentVersion: Comparable, Sendable {
    let parts: [Int]

    init(_ parts: Int...) { self.parts = parts }

    /// nil unless the text is numbers joined by dots.
    init?(_ text: String) {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.isEmpty, !parts.contains(nil) else { return nil }
        self.parts = parts.compactMap { $0 }
    }

    static func < (l: AgentVersion, r: AgentVersion) -> Bool {
        for index in 0..<max(l.parts.count, r.parts.count) {
            let (a, b) = (index < l.parts.count ? l.parts[index] : 0, index < r.parts.count ? r.parts[index] : 0)
            if a != b { return a < b }
        }
        return false
    }

    static func == (l: AgentVersion, r: AgentVersion) -> Bool { !(l < r) && !(r < l) }
}

/// The Claude Code release a new session would run: the one of the most recently started live session, else the
/// one the installer's launcher points at. nil when neither tells, never a guess.
struct ClaudeCodeVersion {
    var sessionsDirectory: URL
    var launcher: URL

    static var live: ClaudeCodeVersion {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return ClaudeCodeVersion(sessionsDirectory: home.appendingPathComponent(".claude/sessions"),
                                 launcher: home.appendingPathComponent(".local/bin/claude"))
    }

    func current() -> AgentVersion? { newestSession() ?? launcherTarget() }

    private struct SessionFile: Decodable {
        let version: String
        let startedAt: Double
    }

    private func newestSession() -> AgentVersion? {
        let files = (try? FileManager.default.contentsOfDirectory(at: sessionsDirectory, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }
            .compactMap { try? JSONDecoder().decode(SessionFile.self, from: Data(contentsOf: $0)) }
            .max { $0.startedAt < $1.startedAt }
            .flatMap { AgentVersion($0.version) }
    }

    /// The launcher is a link to a file named after its release.
    private func launcherTarget() -> AgentVersion? {
        guard let target = try? FileManager.default.destinationOfSymbolicLink(atPath: launcher.path) else { return nil }
        return AgentVersion((target as NSString).lastPathComponent)
    }
}
