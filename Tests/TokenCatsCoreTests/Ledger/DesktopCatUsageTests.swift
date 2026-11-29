import Foundation
import Testing
@testable import TokenCatsCore

@Suite struct DesktopCatUsageTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func source(_ id: String, _ metrics: [(LimitWindowKind, Double, TimeInterval)],
                        state: UsageSource.State = .ready) -> UsageSource {
        UsageSource(id: id, name: id.capitalized, state: state, metrics: metrics.map { kind, percent, resetIn in
            UsageMetric(kind: kind, value: "\(Int(percent))%", fraction: percent / 100,
                        resetsAt: now.addingTimeInterval(resetIn))
        })
    }

    @Test func belowSeventyPercentStaysQuiet() {
        #expect(DesktopLimitAlert.current(sources: [source("claude", [(.fiveHour, 69, 600)])], now: now) == nil)
    }

    @Test func theFullestWarningWindowSpeaks() {
        let alert = DesktopLimitAlert.current(sources: [source("claude", [(.fiveHour, 72, 600), (.weekly, 40, 600)]),
                                                        source("codex", [(.weekly, 93, 600)])], now: now)
        #expect(alert?.providerID == "codex")
        #expect(alert?.percent == 93)
        #expect(alert?.tier == .critical)
    }

    @Test func resetHiddenAndUnconnectedWindowsNeverWarn() {
        #expect(DesktopLimitAlert.current(sources: [source("claude", [(.fiveHour, 95, -1)])], now: now) == nil)
        #expect(DesktopLimitAlert.current(sources: [source("claude", [(.fiveHour, 95, 600)])],
                                          hiddenProviderIDs: ["claude"], now: now) == nil)
        #expect(DesktopLimitAlert.current(sources: [source("claude", [(.fiveHour, 95, 600)], state: .waiting)],
                                          now: now) == nil)
    }

    @Test func aTierIsAnnouncedOnceUntilItClimbsOrTheWindowRestarts() {
        var gate = DesktopLimitAlertGate()
        func alert(_ percent: Double, resetIn: TimeInterval = 600) -> DesktopLimitAlert {
            DesktopLimitAlert.current(sources: [source("claude", [(.fiveHour, percent, resetIn)])], now: now)!
        }
        let spoken = [alert(71), alert(80), alert(91), alert(75), alert(75, resetIn: 20_000)].map {
            gate.shouldAnnounce($0)
        }
        #expect(spoken == [true, false, true, false, true])
    }
}
