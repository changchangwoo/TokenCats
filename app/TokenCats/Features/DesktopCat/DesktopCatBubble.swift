import SwiftUI

/// The speech bubble over the desktop cat: a limit warning it says by itself, or today's usage on hover.
struct DesktopCatBubble: View {
    @ObservedObject private var usage = DesktopCatUsageModel.shared
    @ObservedObject private var churu = ChuruModel.shared
    @ObservedObject private var store = StoreModel.shared
    @AppStorage(AppSettings.Key.roomTheme) private var backgroundID = AppSettings.Default.roomTheme

    static let size = CGSize(width: 240, height: 54)
    private var theme: RoomTheme { store.theme(id: backgroundID) }

    var body: some View {
        VStack(spacing: 3) {
            if let alert = usage.spokenAlert ?? (usage.hovering ? usage.alert : nil) {
                line(icon: "exclamationmark.triangle.fill", color: alert.tier == .critical ? .red : .orange,
                     text: Text(verbatim: "\(alert.providerName) · ") + Text(alert.kind.title)
                        + Text(verbatim: " \(alert.percent)%"))
            }
            if usage.hovering {
                if let tokens = churu.snapshot?.todayTokens {
                    line(icon: "pawprint.fill", color: theme.accent.swiftUI,
                         text: Text("Today \(TokenCount.compact(tokens)) tokens"))
                } else {
                    line(icon: "pawprint.fill", color: theme.accent.swiftUI, text: Text("Counting today's tokens…"))
                }
            }
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .bottom)
        .animation(.easeOut(duration: 0.15), value: usage.hovering)
        .animation(.easeOut(duration: 0.15), value: usage.spokenAlert)
    }

    private func line(icon: String, color: Color, text: Text) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold)).foregroundStyle(color)
            text.font(.system(size: 10, weight: .bold, design: .rounded)).lineLimit(1)
        }
        .padding(.horizontal, 9).padding(.vertical, 4)
        .foregroundStyle(theme.ink.swiftUI)
        .background(RoundedRectangle(cornerRadius: 9).fill(theme.panel.swiftUI))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(theme.panelHighlight.swiftUI, lineWidth: 1))
        .fixedSize()
        .transition(.opacity)
    }
}
