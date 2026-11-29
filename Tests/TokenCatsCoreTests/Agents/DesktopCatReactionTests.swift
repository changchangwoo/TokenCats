import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct DesktopCatReactionTests {
    @Test func onlyFirstStopInATurnReacts() {
        let stop = HookEnvelope(provider: .claude, sessionId: "a", event: "Stop", cwd: "/repo",
                                tool: nil, toolSummary: nil, orcaTerminal: nil, ts: 10, hookPpid: nil)
        #expect(DesktopCatReaction.forEvent(stop, previous: .working) != nil)
        #expect(DesktopCatReaction.forEvent(stop, previous: .turnDone) == nil)
        let end = HookEnvelope(provider: .claude, sessionId: "a", event: "SessionEnd", cwd: "/repo",
                               tool: nil, toolSummary: nil, orcaTerminal: nil, ts: 11, hookPpid: nil)
        #expect(DesktopCatReaction.forEvent(end, previous: .working) == nil)
    }
}
