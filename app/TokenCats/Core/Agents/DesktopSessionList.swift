import Foundation

/// One line of the desktop cat's session list.
struct DesktopSessionRow: Equatable, Identifiable, Sendable {
    enum Status: Int, Sendable { case needsApproval, error, done, working }

    let id: String
    let title: String
    let provider: AgentProvider
    let status: Status
    let jumpTarget: SessionJumpTarget?

    /// Only a recorded address in a terminal TokenCats has an adapter for gets the "go there" arrow.
    var canJump: Bool {
        guard let jumpTarget else { return false }
        return jumpTarget.host != .unsupported
    }
}

/// What the list shows: sessions doing something or waiting on the user, and turns that ended a moment ago or
/// that nobody looked at yet. A session sitting idle for hours is not news and stays out.
enum DesktopSessionList {
    static let recentWindow: TimeInterval = 30 * 60
    static let maxRows = 8

    static func rows(sessions: [AgentSession], results: [RecentResult], now: Date) -> [DesktopSessionRow] {
        var rows: [DesktopSessionRow] = []
        var endedAt: [String: Date] = [:]
        for session in sessions {
            let status: DesktopSessionRow.Status
            switch session.state {
            case .needsApproval: status = .needsApproval
            case .error: status = .error
            case .working: status = .working
            case .turnDone:
                let recent = now.timeIntervalSince1970 - session.stateSince <= recentWindow
                guard session.unseenDone || recent else { continue }
                status = .done
            case .idle, .unknown: continue
            }
            rows.append(DesktopSessionRow(id: session.id, title: session.terminalTitle ?? session.folderName,
                                          provider: session.provider, status: status,
                                          jumpTarget: session.jumpTarget))
            endedAt[session.id] = Date(timeIntervalSince1970: session.stateSince)
        }
        for result in results where !rows.contains(where: { $0.id == result.id }) {
            guard !result.seen || now.timeIntervalSince(result.endedAt) <= recentWindow else { continue }
            rows.append(DesktopSessionRow(id: result.id, title: result.title, provider: result.provider,
                                          status: result.outcome == .error ? .error : .done,
                                          jumpTarget: result.jumpTarget))
            endedAt[result.id] = result.endedAt
        }
        return Array(rows.sorted { left, right in
            if left.status != right.status { return left.status.rawValue < right.status.rawValue }
            return (endedAt[left.id] ?? .distantPast) > (endedAt[right.id] ?? .distantPast)
        }.prefix(maxRows))
    }
}
