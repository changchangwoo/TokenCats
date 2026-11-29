import AppKit

@MainActor enum DesktopCatSound {
    private static var lastPlayedAt = Date.distantPast

    static func play(enabled: Bool) {
        guard enabled, Date().timeIntervalSince(lastPlayedAt) > 3,
              let url = Bundle.main.url(forResource: "meow", withExtension: "wav") else { return }
        lastPlayedAt = Date()
        NSSound(contentsOf: url, byReference: true)?.play()
    }
}
