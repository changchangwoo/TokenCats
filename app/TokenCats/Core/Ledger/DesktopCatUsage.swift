import Foundation

/// The fullest limit window that has reached the warning tier, for the bubble over the desktop cat.
struct DesktopLimitAlert: Equatable, Sendable {
    let providerID: String
    let providerName: String
    let kind: LimitWindowKind
    let percent: Int
    let tier: LimitTier
    let resetsAt: Date?

    /// Hidden providers and windows that already reset never warn.
    static func current(sources: [UsageSource], hiddenProviderIDs: Set<String> = [], now: Date) -> DesktopLimitAlert? {
        sources.filter { $0.state == .ready && !hiddenProviderIDs.contains($0.id) }
            .flatMap { source in
                source.metrics.compactMap { metric -> DesktopLimitAlert? in
                    guard let fraction = metric.fraction, metric.resetsAt.map({ $0 > now }) ?? true else { return nil }
                    let tier = UsageDashboard.tier(fraction * 100)
                    guard tier != .normal else { return nil }
                    return DesktopLimitAlert(providerID: source.id, providerName: source.name, kind: metric.kind,
                                             percent: Int((fraction * 100).rounded()), tier: tier,
                                             resetsAt: metric.resetsAt)
                }
            }
            .max { $0.percent < $1.percent }
    }
}

/// Speaks once when a window enters a tier, and again only when it climbs or a new window starts.
struct DesktopLimitAlertGate: Sendable {
    private struct Spoken: Sendable {
        let tier: LimitTier
        let resetsAt: Date?
    }
    private var spoken: [String: Spoken] = [:]

    mutating func shouldAnnounce(_ alert: DesktopLimitAlert) -> Bool {
        let key = "\(alert.providerID)|\(alert.kind)"
        if let last = spoken[key], last.resetsAt == alert.resetsAt, rank(alert.tier) <= rank(last.tier) {
            return false
        }
        spoken[key] = Spoken(tier: alert.tier, resetsAt: alert.resetsAt)
        return true
    }

    private func rank(_ tier: LimitTier) -> Int {
        switch tier {
        case .normal: 0
        case .warning: 1
        case .critical: 2
        }
    }
}
