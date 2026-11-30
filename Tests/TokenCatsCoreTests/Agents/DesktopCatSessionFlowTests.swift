import Combine
import Foundation
import Testing
@testable import TokenCatsCore

/// The desktop cat's list and announcements, driven the way the app is: hook events into the hub, rows out.
@MainActor
struct DesktopCatSessionFlowTests {
    private let t0 = 1_800_000_000.0

    private func makeHub(now: Box<Double>) throws -> (AgentHub, FakeEventSource, Box<[String]>) {
        let source = FakeEventSource()
        let hub = AgentHub(source: source, locator: AgentLocator(inspector: FakeInspector([:])), titles: FakeTitles([:]),
                           storage: .inDirectory(try makeTempDirectory()),
                           now: { Date(timeIntervalSince1970: now.value) })
        hub.start()
        hub.finishRestore()
        return (hub, source, Box<[String]>([]))
    }

    private func rows(_ hub: AgentHub, at time: Double) -> [DesktopSessionRow] {
        DesktopSessionList.rows(sessions: hub.sessions, results: hub.results, now: Date(timeIntervalSince1970: time))
    }

    private func event(_ name: String, _ session: String, provider: AgentProvider = .claude, at offset: Double,
                       terminal: String?, cwd: String) -> HookEnvelope {
        HookEnvelope(provider: provider, sessionId: session, event: name, cwd: cwd, tool: nil, toolSummary: nil,
                     orcaTerminal: terminal, ts: t0 + offset, hookPpid: nil)
    }

    @Test func twoTabsShowTheirOwnStateAndTheUrgentOneFirst() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        _ = source.send(event("UserPromptSubmit", "a", at: 1, terminal: "term_a", cwd: "/w/alpha"))
        _ = source.send(event("UserPromptSubmit", "b", at: 2, terminal: "term_b", cwd: "/w/beta"))
        _ = source.send(event("PermissionRequest", "b", at: 3, terminal: "term_b", cwd: "/w/beta"))
        try await waitUntil { hub.sessions.count == 2 && hub.summary.needsApproval == 1 }
        let list = rows(hub, at: t0 + 4)
        #expect(list.map(\.title) == ["beta", "alpha"])
        #expect(list.map(\.status) == [.needsApproval, .working])
        #expect(list.map(\.canJump) == [true, true])
        let hosts = list.map { $0.jumpTarget?.host }
        #expect(hosts == [.orca("term_b"), .orca("term_a")])
    }

    @Test func aFinishedTurnAnnouncesOnceStaysHalfAnHourThenLeaves() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        var announced: [String] = []
        let watching = hub.$desktopCompletion.compactMap { $0?.sessionID }.sink { announced.append($0) }
        defer { watching.cancel() }
        _ = source.send(event("UserPromptSubmit", "a", at: 1, terminal: "term_a", cwd: "/w/alpha"))
        now.value = t0 + 10
        _ = source.send(event("Stop", "a", at: 10, terminal: "term_a", cwd: "/w/alpha"))
        _ = source.send(event("Stop", "a", at: 11, terminal: "term_a", cwd: "/w/alpha"))
        try await waitUntil { hub.results.count == 1 && hub.sessions.first?.lastEventAt == t0 + 11 }
        #expect(announced == ["claude:a"])
        #expect(rows(hub, at: t0 + 12).map(\.status) == [.done])
        // Looked at (the list was closed): the row stays while recent, then goes.
        hub.markSeen("claude:a")
        #expect(rows(hub, at: t0 + 600).map(\.status) == [.done])
        #expect(rows(hub, at: t0 + 3 * 3600).isEmpty)
    }

    @Test func anUnseenResultStaysHoweverOld() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        _ = source.send(event("UserPromptSubmit", "a", at: 1, terminal: "term_a", cwd: "/w/alpha"))
        _ = source.send(event("StopFailure", "a", at: 5, terminal: "term_a", cwd: "/w/alpha"))
        try await waitUntil { hub.results.first?.outcome == .error }
        #expect(rows(hub, at: t0 + 2 * 86_400).map(\.status) == [.error])
    }

    @Test func subAgentsInOneTabAreOneRowAndOnlyTheLastStopIsNews() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        _ = source.send(event("UserPromptSubmit", "parent", provider: .codex, at: 1, terminal: "term_c", cwd: "/w/app"))
        _ = source.send(event("UserPromptSubmit", "child", provider: .codex, at: 2, terminal: "term_c", cwd: "/w/app-wt"))
        _ = source.send(event("Stop", "child", provider: .codex, at: 3, terminal: "term_c", cwd: "/w/app-wt"))
        try await waitUntil { hub.results.count == 1 }
        #expect(DesktopSessionList.terminalStillBusy(after: "codex:child", sessions: hub.sessions))
        #expect(rows(hub, at: t0 + 4).map(\.status) == [.working])
        _ = source.send(event("Stop", "parent", provider: .codex, at: 5, terminal: "term_c", cwd: "/w/app"))
        try await waitUntil { hub.results.count == 2 }
        #expect(!DesktopSessionList.terminalStillBusy(after: "codex:parent", sessions: hub.sessions))
        let list = rows(hub, at: t0 + 6)
        #expect(list.map(\.status) == [.done])
        #expect(list.first?.title == "app")
        hub.acknowledgeDesktopCompletion(try #require(list.first).covers)
        #expect(rows(hub, at: t0 + 7).map(\.status) == [.idle])
        #expect(hub.results.filter { !$0.seen }.isEmpty)

        _ = source.send(event("SessionEnd", "parent", provider: .codex, at: 8, terminal: "term_c", cwd: "/w/app"))
        try await waitUntil { hub.sessions.count == 1 }
        #expect(rows(hub, at: t0 + 9).map(\.status) == [.idle])

        _ = source.send(event("UserPromptSubmit", "child", provider: .codex, at: 10, terminal: "term_c", cwd: "/w/app-wt"))
        try await waitUntil { hub.sessions.first?.state == .working }
        #expect(rows(hub, at: t0 + 11).map(\.status) == [.working])

        now.value = t0 + 12
        _ = source.send(event("Stop", "child", provider: .codex, at: 12, terminal: "term_c", cwd: "/w/app-wt"))
        try await waitUntil { hub.sessions.first?.state == .turnDone }
        #expect(rows(hub, at: t0 + 13).map(\.status) == [.done])
    }

    @Test func aSessionWithoutATerminalAddressIsListedButCannotBeJumpedTo() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        _ = source.send(event("UserPromptSubmit", "a", at: 1, terminal: nil, cwd: "/w/alpha"))
        try await waitUntil { hub.sessions.count == 1 }
        let list = rows(hub, at: t0 + 2)
        #expect(list.map(\.title) == ["alpha"])
        #expect(list.first?.canJump == false)
    }

    @Test func aClosedSessionLeavesAndANewPromptClearsItsOldResult() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        _ = source.send(event("UserPromptSubmit", "a", at: 1, terminal: "term_a", cwd: "/w/alpha"))
        _ = source.send(event("Stop", "a", at: 2, terminal: "term_a", cwd: "/w/alpha"))
        _ = source.send(event("UserPromptSubmit", "a", at: 3, terminal: "term_a", cwd: "/w/alpha"))
        try await waitUntil { hub.sessions.first?.state == .working && hub.results.first?.seen == true }
        #expect(rows(hub, at: t0 + 4).map(\.status) == [.working])
        _ = source.send(event("UserPromptSubmit", "b", at: 5, terminal: "term_b", cwd: "/w/beta"))
        _ = source.send(event("SessionEnd", "b", at: 6, terminal: "term_b", cwd: "/w/beta"))
        try await waitUntil { hub.sessions.count == 1 && hub.sessions.first?.sessionId == "a" && hub.sessions.first?.lastEventAt == t0 + 3 }
        #expect(rows(hub, at: t0 + 7).map(\.title) == ["alpha"])
    }

    @Test func sessionsFoundAtLaunchStayOutUntilTheyDoSomething() async throws {
        let now = Box(t0)
        let source = FakeEventSource()
        let hub = AgentHub(source: source, locator: AgentLocator(inspector: FakeInspector([:])), titles: FakeTitles([:]),
                           storage: .inDirectory(try makeTempDirectory()),
                           now: { Date(timeIntervalSince1970: now.value) })
        hub.start()
        hub.finishRestore([RecoveredSession(provider: .claude, sessionId: "old", cwd: "/w/old",
                                            agent: AgentIdentity(pid: 5, startedAt: "s"), orcaTerminal: "term_o",
                                            terminalTitle: nil, branch: nil, state: .unknown)])
        #expect(hub.sessions.count == 1)
        #expect(rows(hub, at: t0 + 1).isEmpty)
        _ = source.send(event("UserPromptSubmit", "old", at: 2, terminal: "term_o", cwd: "/w/old"))
        try await waitUntil { hub.sessions.first?.state == .working }
        #expect(rows(hub, at: t0 + 3).map(\.status) == [.working])
    }

    @Test func closingTheListMarksOnlyWhatItShowed() async throws {
        let now = Box(t0)
        let (hub, source, _) = try makeHub(now: now)
        for index in 0..<(DesktopSessionList.maxRows + 2) {
            _ = source.send(event("UserPromptSubmit", "s\(index)", at: Double(index), terminal: "term_\(index)", cwd: "/w/p\(index)"))
            _ = source.send(event("StopFailure", "s\(index)", at: Double(index) + 0.5, terminal: "term_\(index)", cwd: "/w/p\(index)"))
        }
        try await waitUntil { hub.results.count == DesktopSessionList.maxRows + 2 }
        let shown = rows(hub, at: t0 + 60).reduce(into: Set<String>()) { $0.formUnion($1.covers) }
        #expect(shown.count == DesktopSessionList.maxRows)
        hub.markSeen(shown)
        #expect(hub.results.filter { !$0.seen }.count == 2)
        #expect(hub.results.filter { !$0.seen }.allSatisfy { !shown.contains($0.id) } == true)
    }
}
