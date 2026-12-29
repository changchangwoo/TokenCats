import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct SessionNamesTests {
    @Test func aNameIsTrimmedAndCutAtTheLimit() {
        var names = SessionNames()
        let named = names.set("  release notes \n", for: "claude:a")
        #expect(named)
        #expect(names["claude:a"] == "release notes")
        names.set(String(repeating: "가", count: 60), for: "claude:b")
        #expect(names["claude:b"]?.count == SessionNames.maxLength)
    }

    @Test func aBlankNameBringsTheSessionsOwnNameBack() {
        var names = SessionNames()
        names.set("mine", for: "claude:a")
        let cleared = names.set("   ", for: "claude:a")
        #expect(cleared)
        #expect(names["claude:a"] == nil)
        let clearedAgain = names.set("", for: "claude:a")
        #expect(!clearedAgain)
    }

    @Test func namesOfGoneSessionsAreForgotten() {
        var names = SessionNames()
        names.set("stays", for: "claude:a")
        names.set("goes", for: "codex:b")
        let forgot = names.keep(["claude:a"])
        #expect(forgot)
        #expect(names["claude:a"] == "stays")
        #expect(names["codex:b"] == nil)
        let forgotAgain = names.keep(["claude:a"])
        #expect(!forgotAgain)
    }
}

@MainActor
struct AgentHubSessionNameTests {
    private func hub(_ source: FakeEventSource, in directory: URL) -> AgentHub {
        AgentHub(source: source, locator: AgentLocator(inspector: FakeInspector([:])), titles: FakeTitles([:]),
                 storage: .inDirectory(directory))
    }

    @Test func aNameShowsOnTheListSurvivesARestartAndLeavesWithItsSession() async throws {
        let directory = try makeTempDirectory()
        let source = FakeEventSource()
        let first = hub(source, in: directory)
        first.finishRestore()
        first.start()
        _ = source.send(envelope("UserPromptSubmit", ts: 1))
        try await waitUntil { first.sessions.count == 1 }
        let id = first.sessions[0].id

        first.rename(id, to: "release notes")
        let rows = DesktopSessionList.rows(sessions: first.sessions, results: first.results,
                                           names: first.sessionNames, now: Date(timeIntervalSince1970: 2))
        #expect(rows.map(\.title) == ["release notes"])
        #expect(hub(FakeEventSource(), in: directory).sessionNames[id] == "release notes")

        _ = source.send(envelope("SessionEnd", ts: 3))
        try await waitUntil { first.sessions.isEmpty }
        #expect(first.sessionNames[id] == nil)
        #expect(hub(FakeEventSource(), in: directory).sessionNames[id] == nil)
    }

    @Test func namesAreKeptUntilRecoveryHasFoundTheSessions() async throws {
        let directory = try makeTempDirectory()
        var saved = SessionNames()
        saved.set("release notes", for: "claude:s1")
        DataFiles.inDirectory(directory).sessionNames.save(saved)
        let source = FakeEventSource()
        let hub = hub(source, in: directory)
        hub.start()
        _ = source.send(envelope("UserPromptSubmit", session: "other", ts: 1))
        try await waitUntil { hub.sessions.count == 1 }
        #expect(hub.sessionNames["claude:s1"] == "release notes")
    }
}
