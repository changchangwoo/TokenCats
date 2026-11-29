import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct SessionNavigationPlanTests {
    @Test func cmuxRequiresExplicitExternalAccess() {
        let target = SessionJumpTarget(host: .cmux(workspace: "ws-1", surface: "surface-2"), tmux: nil)
        let blocked = SessionNavigationPlan.make(target: target, cmuxReachable: false)
        #expect(blocked.capability == .needsSetup(.cmuxExternalAccess))
        #expect(blocked.actions.isEmpty)

        let enabled = SessionNavigationPlan.make(target: target, cmuxReachable: true)
        #expect(enabled.capability == .exact)
        #expect(enabled.actions == [
            .command("cmux", ["select-workspace", "--workspace", "ws-1"]),
            .command("cmux", ["focus-panel", "--panel", "surface-2"]),
        ])
    }

    @Test func everySupportedHostHasItsOwnExactTarget() {
        #expect(SessionNavigationPlan.make(target: .init(host: .orca("orca-1"), tmux: nil)).actions ==
                [.command("orca", ["terminal", "switch", "--terminal", "orca-1", "--json"])])
        #expect(SessionNavigationPlan.make(target: .init(host: .iterm2("w0t0p0:a b"), tmux: nil)).actions ==
                [.openURL("iterm2:reveal?sessionid=w0t0p0%3Aa%20b")])
        #expect(SessionNavigationPlan.make(target: .init(host: .wezterm("42"), tmux: nil)).actions ==
                [.command("wezterm", ["cli", "activate-pane", "--pane-id", "42"])])
        #expect(SessionNavigationPlan.make(target: .init(host: .terminal("ttys005"), tmux: nil)).actions ==
                [.selectTerminalTTY("/dev/ttys005")])
    }

    @Test func nestedTmuxSelectsItsPaneBeforeTheHost() {
        let target = SessionJumpTarget(host: .iterm2("session"), tmux: .init(socket: "/tmp/tmux-100/default", pane: "%8"))
        let plan = SessionNavigationPlan.make(target: target)
        #expect(plan.actions == [
            .selectTmuxPane(socket: "/tmp/tmux-100/default", pane: "%8"),
            .openURL("iterm2:reveal?sessionid=session"),
        ])
    }

    @Test func missingTargetCannotClaimSuccessfulNavigation() {
        #expect(SessionNavigationPlan.make(target: nil).capability == .unavailable(.missingTarget))
        #expect(SessionNavigationPlan.make(target: nil).actions.isEmpty)
    }

    @Test func differentSessionsInSameFolderKeepDifferentDestinations() {
        let one = SessionNavigationPlan.make(target: .init(host: .wezterm("10"), tmux: nil))
        let two = SessionNavigationPlan.make(target: .init(host: .wezterm("11"), tmux: nil))
        #expect(one.actions != two.actions)
    }

    @Test func removedTerminalAdapterDoesNotCorruptSavedResult() throws {
        let json = #"{"provider":"claude","sessionId":"s1","title":"repo","folder":"repo","orcaTerminal":null,"jumpTarget":{"host":{"future-terminal":{"id":"abc"}},"tmux":null},"endedAt":0,"outcome":"success","seen":false}"#.data(using: .utf8)!
        let result = try JSONDecoder().decode(RecentResult.self, from: json)
        #expect(SessionNavigationPlan.make(target: result.jumpTarget).capability == .unavailable(.unsupportedTerminal))
    }
}
