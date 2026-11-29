import Combine
import Foundation

/// What the bubble over the desktop cat says: session news, the limit warning, and today's tokens on hover.
/// Reads only while the cat is out.
@MainActor
final class DesktopCatUsageModel: ObservableObject {
    static let shared = DesktopCatUsageModel()
    /// The window at warning or critical right now; shown on hover and in the tray.
    @Published private(set) var alert: DesktopLimitAlert?
    /// The same warning while the cat is saying it unprompted.
    @Published private(set) var spokenAlert: DesktopLimitAlert?
    @Published var hovering = false
    private var gate = DesktopLimitAlertGate()
    private var timer: Timer?
    private var speakTask: Task<Void, Never>?
    private var lastTokenRefresh = Date.distantPast
    /// What just happened and where, said for a few seconds: "TokenCats is done".
    @Published private(set) var event: Event?
    private var eventTask: Task<Void, Never>?

    struct Event: Equatable {
        let news: DesktopCatNews
        let title: String
    }

    private init() {}

    func setActive(_ active: Bool) {
        if !active {
            timer?.invalidate()
            timer = nil
            speakTask?.cancel()
            spokenAlert = nil
            eventTask?.cancel()
            event = nil
            hovering = false
            return
        }
        guard timer == nil else { return }
        // Two files and the newest Codex log, every two minutes.
        let timer = Timer.scheduledTimer(withTimeInterval: 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshLimits() }
        }
        timer.tolerance = 20
        self.timer = timer
        refreshLimits()
        refreshTokens()
    }

    /// Counting today's tokens reads the logs, so it runs on demand: on hover and when the tray opens.
    func refreshTokens() {
        guard Date().timeIntervalSince(lastTokenRefresh) > 30 else { return }
        lastTokenRefresh = Date()
        Task { await ChuruModel.shared.refresh() }
    }

    func refreshLimits() {
        Task {
            await UsageLimitsModel.shared.refresh()
            let hidden = Set(UIDisplayModel.shared.settings.home.hiddenProviderIDs)
            let next = DesktopLimitAlert.current(sources: UsageLimitsModel.shared.sources,
                                                 hiddenProviderIDs: hidden, now: Date())
            if next != alert { alert = next }
            if let next, gate.shouldAnnounce(next) { speak(next) }
        }
    }

    func announce(_ news: DesktopCatNews, title: String) {
        eventTask?.cancel()
        event = Event(news: news, title: title.count > 26 ? String(title.prefix(25)) + "…" : title)
        eventTask = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { event = nil }
        }
    }

    private func speak(_ alert: DesktopLimitAlert) {
        speakTask?.cancel()
        spokenAlert = alert
        speakTask = Task {
            try? await Task.sleep(for: .seconds(8))
            if !Task.isCancelled { spokenAlert = nil }
        }
    }
}
