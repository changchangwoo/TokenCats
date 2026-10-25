import Foundation

/// A live turn ending is a one-shot presentation event; restored results never trigger it.
struct DesktopCatReaction: Equatable, Sendable {
    let sessionID: String
    let provider: AgentProvider
    let at: Double

    static func forEvent(_ event: HookEnvelope, previous: AgentState?) -> Self? {
        guard event.event == "Stop", previous != .turnDone else { return nil }
        return Self(sessionID: "\(event.provider.rawValue):\(event.sessionId)", provider: event.provider, at: event.ts)
    }
}
