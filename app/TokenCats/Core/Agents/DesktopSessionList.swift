import Foundation

/// One line of the desktop cat's session list.
struct DesktopSessionRow: Equatable, Identifiable, Sendable {
    enum Status: Int, Sendable { case needsApproval, error, done, working, idle }

    let id: String
    let title: String
    let provider: AgentProvider
    let status: Status
    let jumpTarget: SessionJumpTarget?
    /// Every session this line stands for: itself, and the ones in the same terminal tab folded into it.
    var covers: Set<String> = []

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

    /// One agent can run several sessions in one terminal tab (sub-agents, or a new conversation after an old
    /// one). They share a name and a destination, so they are one line: the tab is busy while any of them works,
    /// and done only when none does.
    private static func onePerTerminal(_ rows: [DesktopSessionRow], endedAt: [String: Date]) -> [DesktopSessionRow] {
        func weight(_ status: DesktopSessionRow.Status) -> Int {
            switch status {
            case .needsApproval: 0
            case .error: 1
            case .working: 2
            case .done: 3
            case .idle: 4
            }
        }
        var kept: [DesktopSessionRow] = []
        for row in rows {
            guard let target = row.jumpTarget,
                  let index = kept.firstIndex(where: { $0.jumpTarget == target && $0.provider == row.provider })
            else { kept.append(row); continue }
            let current = kept[index]
            let newer = (endedAt[row.id] ?? .distantPast) > (endedAt[current.id] ?? .distantPast)
            let wins = weight(row.status) < weight(current.status) || (row.status == current.status && newer)
            var line = wins ? row : current
            line.covers = row.covers.union(current.covers)
            kept[index] = line
        }
        return kept
    }

    /// Whether another session in the same terminal tab is still working, so one of them finishing is not yet
    /// "the work is done".
    static func terminalStillBusy(after id: String, sessions: [AgentSession]) -> Bool {
        guard let finished = sessions.first(where: { $0.id == id }), let target = finished.jumpTarget else { return false }
        return sessions.contains { $0.id != id && $0.provider == finished.provider && $0.jumpTarget == target && $0.state == .working }
    }

    static func rows(sessions: [AgentSession], results: [RecentResult], names: SessionNames = SessionNames(),
                     now: Date) -> [DesktopSessionRow] {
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
                let acknowledged = results.first { $0.id == session.id }?.desktopAcknowledged == true
                status = acknowledged ? .idle : .done
            case .idle, .unknown: continue
            }
            rows.append(DesktopSessionRow(id: session.id,
                                          title: names[session.id] ?? session.terminalTitle ?? session.folderName,
                                          provider: session.provider, status: status,
                                          jumpTarget: session.jumpTarget, covers: [session.id]))
            endedAt[session.id] = Date(timeIntervalSince1970: session.stateSince)
        }
        for result in results where !rows.contains(where: { $0.id == result.id }) {
            guard !result.seen || now.timeIntervalSince(result.endedAt) <= recentWindow else { continue }
            let status: DesktopSessionRow.Status
            switch result.outcome {
            case .error: status = .error
            case .success: status = result.desktopAcknowledged == true ? .idle : .done
            }
            rows.append(DesktopSessionRow(id: result.id, title: names[result.id] ?? result.title,
                                          provider: result.provider,
                                          status: status,
                                          jumpTarget: result.jumpTarget, covers: [result.id]))
            endedAt[result.id] = result.endedAt
        }
        rows = onePerTerminal(rows, endedAt: endedAt)
        return Array(rows.sorted { left, right in
            if left.status != right.status { return left.status.rawValue < right.status.rawValue }
            return (endedAt[left.id] ?? .distantPast) > (endedAt[right.id] ?? .distantPast)
        }.prefix(maxRows))
    }
}
