import Combine
import Foundation

/// Today's tokens and the limit warning for the desktop cat. Reads only while the cat is out.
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

    private init() {}

    func setActive(_ active: Bool) {
        if !active {
            timer?.invalidate()
            timer = nil
            speakTask?.cancel()
            spokenAlert = nil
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

    private func speak(_ alert: DesktopLimitAlert) {
        speakTask?.cancel()
        spokenAlert = alert
        speakTask = Task {
            try? await Task.sleep(for: .seconds(8))
            if !Task.isCancelled { spokenAlert = nil }
        }
    }
}
