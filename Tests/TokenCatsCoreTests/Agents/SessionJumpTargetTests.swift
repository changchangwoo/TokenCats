import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct SessionJumpTargetTests {
    @Test func cmuxIDsWinOverGhosttyName() {
        let target = SessionJumpTarget.detect(environment: [
            "TERM_PROGRAM": "ghostty", "CMUX_WORKSPACE_ID": "ws-123", "CMUX_SURFACE_ID": "surface-456"
        ], tty: "ttys001")
        #expect(target == SessionJumpTarget(host: .cmux(workspace: "ws-123", surface: "surface-456"), tmux: nil))
    }

    @Test func identifiesOrcaAndITermAndWezTermAndTerminal() {
        #expect(SessionJumpTarget.detect(environment: ["ORCA_TERMINAL_HANDLE": "term-1"], tty: nil)?.host == .orca("term-1"))
        #expect(SessionJumpTarget.detect(environment: ["ITERM_SESSION_ID": "w0t0p0:abc"], tty: nil)?.host == .iterm2("w0t0p0:abc"))
        #expect(SessionJumpTarget.detect(environment: ["WEZTERM_PANE": "42"], tty: nil)?.host == .wezterm("42"))
        #expect(SessionJumpTarget.detect(environment: ["TERM_PROGRAM": "Apple_Terminal"], tty: "ttys003")?.host == .terminal("ttys003"))
    }

    @Test func nestedTmuxKeepsItsOwnPaneAndOuterHost() {
        let target = SessionJumpTarget.detect(environment: [
            "CMUX_WORKSPACE_ID": "ws", "CMUX_SURFACE_ID": "surface", "TMUX": "/tmp/tmux-1/default,77,0", "TMUX_PANE": "%8"
        ], tty: "ttys008")
        #expect(target?.host == .cmux(workspace: "ws", surface: "surface"))
        #expect(target?.tmux == .init(socket: "/tmp/tmux-1/default", pane: "%8"))
    }

    @Test func noStableIdentityDoesNotGuessFromTTYOrFolder() {
        #expect(SessionJumpTarget.detect(environment: ["TERM_PROGRAM": "ghostty"], tty: "ttys001") == nil)
        #expect(SessionJumpTarget.detect(environment: [:], tty: "ttys001") == nil)
    }

    @Test func oldRecentResultWithoutTargetStillLoads() throws {
        let json = #"{"provider":"claude","sessionId":"s1","title":"repo","folder":"repo","orcaTerminal":"legacy","endedAt":0,"outcome":"success","seen":false}"#.data(using: .utf8)!
        let result = try JSONDecoder().decode(RecentResult.self, from: json)
        #expect(result.jumpTarget == nil)
        #expect(result.orcaTerminal == "legacy")
    }

    @Test func terminalTargetSurvivesHookAndRecentResult() throws {
        let json = #"{"provider":"claude","session_id":"s1","event":"Stop","cwd":"/work/repo","ts":5,"terminal_target":{"CMUX_WORKSPACE_ID":"ws","CMUX_SURFACE_ID":"surface"}}"#.data(using: .utf8)!
        let event = try JSONDecoder().decode(HookEnvelope.self, from: json)
        var book = SessionBook()
        book.apply(event, agent: AgentIdentity(pid: 7, startedAt: "t", tty: "ttys001"))
        let session = try #require(book.sessions["claude:s1"])
        #expect(session.jumpTarget?.host == .cmux(workspace: "ws", surface: "surface"))
        var results = RecentResults()
        results.record(session, outcome: .success, at: Date(timeIntervalSince1970: 5))
        #expect(results.items.first?.jumpTarget == session.jumpTarget)
    }

    @Test func emptyNewTargetFallsBackToLegacyOrcaHandle() throws {
        let json = #"{"provider":"codex","session_id":"s1","event":"Stop","cwd":"/work","ts":5,"orca_terminal":"old-handle","terminal_target":{}}"#.data(using: .utf8)!
        let event = try JSONDecoder().decode(HookEnvelope.self, from: json)
        var book = SessionBook()
        book.apply(event)
        #expect(book.sessions["codex:s1"]?.jumpTarget?.host == .orca("old-handle"))
    }
}
