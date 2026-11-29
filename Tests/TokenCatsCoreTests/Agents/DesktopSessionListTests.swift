import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct DesktopSessionListTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func session(_ id: String, _ state: AgentState, ago: TimeInterval = 0, unseen: Bool = false,
                         target: SessionJumpTarget? = nil) -> AgentSession {
        let at = now.timeIntervalSince1970 - ago
        return AgentSession(provider: .codex, sessionId: id, cwd: "/tmp/\(id)", state: state, orcaTerminal: nil,
                            jumpTarget: target, lastEventAt: at, stateSince: at, unseenDone: unseen)
    }

    private func result(_ id: String, _ outcome: ResultOutcome, ago: TimeInterval, seen: Bool) -> RecentResult {
        RecentResult(provider: .codex, sessionId: id, title: id, folder: id, orcaTerminal: nil,
                     endedAt: now.addingTimeInterval(-ago), outcome: outcome, seen: seen)
    }

    @Test func idleSessionsStayOut() {
        let rows = DesktopSessionList.rows(sessions: [session("a", .idle), session("b", .working)], results: [], now: now)
        #expect(rows.map(\.title) == ["b"])
    }

    @Test func aFinishedTurnShowsWhileRecentOrUnseen() {
        let sessions = [session("fresh", .turnDone, ago: 60), session("old", .turnDone, ago: 7_200),
                        session("old-unseen", .turnDone, ago: 7_200, unseen: true)]
        let rows = DesktopSessionList.rows(sessions: sessions, results: [], now: now)
        #expect(Set(rows.map(\.title)) == ["fresh", "old-unseen"])
    }

    @Test func oldSeenResultsDropAndAnIdleSessionsFreshResultStillShows() {
        let results = [result("a", .success, ago: 120, seen: true), result("b", .error, ago: 86_400, seen: true),
                       result("c", .error, ago: 86_400, seen: false)]
        let rows = DesktopSessionList.rows(sessions: [session("a", .idle)], results: results, now: now)
        #expect(rows.map(\.id) == ["codex:c", "codex:a"])
        #expect(rows.map(\.status) == [.error, .done])
    }

    @Test func approvalComesFirstAndTheListIsCapped() {
        let sessions = (0..<12).map { session("w\($0)", .working) } + [session("ask", .needsApproval)]
        let rows = DesktopSessionList.rows(sessions: sessions, results: [], now: now)
        #expect(rows.first?.title == "ask")
        #expect(rows.count == DesktopSessionList.maxRows)
    }

    @Test func onlyARecordedSupportedTerminalCanBeJumpedTo() {
        let sessions = [session("none", .working), session("orca", .working, target: .init(host: .orca("t1"), tmux: nil)),
                        session("other", .working, target: .init(host: .unsupported, tmux: nil))]
        let rows = DesktopSessionList.rows(sessions: sessions, results: [], now: now)
        #expect(rows.filter(\.canJump).map(\.title) == ["orca"])
    }

    @Test func sessionsSharingATerminalTabAreOneLineThatStaysBusyWhileAnyWorks() {
        let tab = SessionJumpTarget(host: .orca("t1"), tmux: nil)
        let sessions = [session("child", .turnDone, ago: 30, target: tab), session("parent", .working, target: tab),
                        session("elsewhere", .turnDone, ago: 30, target: .init(host: .orca("t2"), tmux: nil))]
        let rows = DesktopSessionList.rows(sessions: sessions, results: [], now: now)
        #expect(rows.map(\.title) == ["elsewhere", "parent"])
        #expect(rows.map(\.status) == [.done, .working])
        #expect(rows.map(\.covers) == [["codex:elsewhere"], ["codex:child", "codex:parent"]])
        #expect(DesktopSessionList.terminalStillBusy(after: "codex:child", sessions: sessions))
        #expect(!DesktopSessionList.terminalStillBusy(after: "codex:elsewhere", sessions: sessions))
    }
}
