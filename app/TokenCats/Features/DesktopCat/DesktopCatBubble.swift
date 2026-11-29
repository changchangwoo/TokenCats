import SwiftUI

/// The speech bubble over the desktop cat: a limit warning it says by itself, or today's usage on hover.
struct DesktopCatBubble: View {
    @ObservedObject private var usage = DesktopCatUsageModel.shared
    @ObservedObject private var churu = ChuruModel.shared
    @ObservedObject private var store = StoreModel.shared
    @ObservedObject private var hub = AgentHub.shared
    @AppStorage(AppSettings.Key.roomTheme) private var backgroundID = AppSettings.Default.roomTheme

    static let size = CGSize(width: 260, height: 78)
    private var theme: RoomTheme { store.theme(id: backgroundID) }

    var body: some View {
        VStack(spacing: 3) {
            if let event = usage.event {
                switch event.badge {
                case .needsApproval:
                    line(icon: "questionmark.circle.fill", color: .orange, text: Text("\(event.title) needs you"))
                case .error:
                    line(icon: "exclamationmark.circle.fill", color: .red, text: Text("\(event.title) hit an error"))
                case .done, .working:
                    line(icon: "checkmark.circle.fill", color: Color(red: 0.30, green: 0.69, blue: 0.42),
                         text: Text("\(event.title) is done"))
                }
            } else if let waiting = hub.sessions.first(where: { $0.state == .needsApproval }) {
                // The one state that waits on the user stays up until it is answered.
                line(icon: "questionmark.circle.fill", color: .orange,
                     text: Text("\(Self.short(waiting.terminalTitle ?? waiting.folderName)) needs you"))
            }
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
        .animation(.easeOut(duration: 0.15), value: usage.event)
    }

    private static func short(_ title: String) -> String {
        title.count > 26 ? String(title.prefix(25)) + "…" : title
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
