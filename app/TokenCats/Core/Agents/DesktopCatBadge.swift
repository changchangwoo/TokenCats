import Foundation

/// The one mark beside the desktop cat. Several sessions share one cat, so the most urgent state speaks.
enum DesktopCatBadge: Equatable, Sendable {
    case needsApproval, error, done, working

    /// Needs approval → error → finished and not looked at → working.
    static func representative(summary: SessionSummary, sessions: [AgentSession],
                               results: [RecentResult]) -> DesktopCatBadge? {
        if summary.needsApproval > 0 { return .needsApproval }
        let unseen = results.filter { !$0.seen }
        if sessions.contains(where: { $0.state == .error }) || unseen.contains(where: { $0.outcome == .error }) {
            return .error
        }
        if summary.unseenDone > 0 || !unseen.isEmpty { return .done }
        return summary.working > 0 ? .working : nil
    }
}
