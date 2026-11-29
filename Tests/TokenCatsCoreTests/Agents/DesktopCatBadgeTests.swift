import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct DesktopCatBadgeTests {
    private func result(_ outcome: ResultOutcome, seen: Bool) -> RecentResult {
        RecentResult(provider: .claude, sessionId: UUID().uuidString, title: "t", folder: "f", orcaTerminal: nil,
                     endedAt: Date(timeIntervalSince1970: 0), outcome: outcome, seen: seen)
    }

    @Test func nothingToSayShowsNoBadge() {
        #expect(DesktopCatBadge.representative(summary: SessionSummary(), sessions: [], results: []) == nil)
        #expect(DesktopCatBadge.representative(summary: SessionSummary(), sessions: [],
                                               results: [result(.error, seen: true)]) == nil)
    }

    @Test func approvalOutranksEverything() {
        let summary = SessionSummary(working: 2, needsApproval: 1, unseenDone: 1)
        #expect(DesktopCatBadge.representative(summary: summary, sessions: [],
                                               results: [result(.error, seen: false)]) == .needsApproval)
    }

    @Test func unseenErrorOutranksDoneAndWorking() {
        let summary = SessionSummary(working: 1, needsApproval: 0, unseenDone: 1)
        let results = [result(.success, seen: false), result(.error, seen: false)]
        #expect(DesktopCatBadge.representative(summary: summary, sessions: [], results: results) == .error)
    }

    @Test func unseenDoneOutranksWorking() {
        let summary = SessionSummary(working: 1, needsApproval: 0, unseenDone: 0)
        #expect(DesktopCatBadge.representative(summary: summary, sessions: [],
                                               results: [result(.success, seen: false)]) == .done)
        #expect(DesktopCatBadge.representative(summary: summary, sessions: [], results: []) == .working)
    }
}
