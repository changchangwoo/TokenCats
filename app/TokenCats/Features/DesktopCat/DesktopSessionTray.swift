import SwiftUI

/// The desktop card uses the same palette and card roles as Collection.
struct DesktopSessionTray: View {
    @ObservedObject private var hub = AgentHub.shared
    @ObservedObject private var model = DesktopCatModel.shared
    @ObservedObject private var store = StoreModel.shared
    @AppStorage(AppSettings.Key.roomTheme) private var backgroundID = AppSettings.Default.roomTheme
    @State private var notice: LocalizedStringResource?
    let onDismiss: () -> Void

    private var theme: RoomTheme { store.theme(id: backgroundID) }
    private var live: [AgentSession] { hub.sessions.sorted { priority($0) < priority($1) } }
    private var past: [RecentResult] {
        hub.results.filter { result in !hub.sessions.contains(where: { $0.id == result.id }) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if live.isEmpty && past.isEmpty {
                emptyState.padding(.vertical, 18)
            } else {
                if hub.summary.needsApproval + hub.summary.working + hub.summary.unseenDone > 0 {
                    statusStrip.padding(.top, 12)
                }
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(live) { session in
                            row(title: session.terminalTitle ?? session.folderName,
                                provider: session.provider, status: state(session.state),
                                color: stateColor(session.state), target: session.jumpTarget, id: session.id)
                        }
                        ForEach(past) { result in
                            row(title: result.title, provider: result.provider,
                                status: result.outcome == .error ? "Error" : "Done",
                                color: result.outcome == .error ? .red : theme.accent.swiftUI,
                                target: result.jumpTarget, id: result.id)
                        }
                    }
                    .padding(.top, 10)
                }
                .scrollIndicators(.automatic)
            }
            if let notice {
                Text(notice)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.accent.swiftUI)
                    .padding(.bottom, 7)
            }
            footer
        }
        .padding(14)
        .frame(width: 330, height: trayHeight, alignment: .topLeading)
        .foregroundStyle(theme.ink.swiftUI)
        .background(RoundedRectangle(cornerRadius: 16).fill(theme.panel.swiftUI))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.panelHighlight.swiftUI, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var hasStatus: Bool { hub.summary.needsApproval + hub.summary.working + hub.summary.unseenDone > 0 }
    private var trayHeight: CGFloat { Self.preferredHeight(rowCount: live.count + past.count, hasStatus: hasStatus) }

    static func preferredHeight(rowCount: Int, hasStatus: Bool) -> CGFloat {
        rowCount == 0 ? 176 : min(400, max(176, CGFloat(110 + min(rowCount, 7) * 40 + (hasStatus ? 30 : 0))))
    }

    private var header: some View {
        HStack(spacing: 7) {
            Image(systemName: "pawprint.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(theme.accent.swiftUI)
            Text("Agent sessions")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(theme.surface.swiftUI))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
    }

    private var emptyState: some View {
        HStack(spacing: 10) {
            if let cat = model.cat {
                CatFace(coat: cat.coat).frame(width: 36, height: 36)
            }
            Text("No agent sessions yet")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(theme.ink.swiftUI.opacity(0.78))
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var statusStrip: some View {
        HStack(spacing: 5) {
            if hub.summary.needsApproval > 0 { statusPill("Needs approval", count: hub.summary.needsApproval, color: .orange) }
            if hub.summary.working > 0 { statusPill("Working", count: hub.summary.working, color: theme.accent.swiftUI) }
            if hub.summary.unseenDone > 0 { statusPill("Done", count: hub.summary.unseenDone, color: theme.accent.swiftUI) }
            Spacer(minLength: 0)
        }
    }

    private func statusPill(_ title: LocalizedStringResource, count: Int, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 5, height: 5)
            Text(title).font(.system(size: 9, weight: .bold, design: .rounded))
            Text(verbatim: "\(count)").font(.system(size: 9, weight: .heavy, design: .rounded))
        }
        .padding(.horizontal, 7).padding(.vertical, 4)
        .background(Capsule().fill(theme.surface.swiftUI))
    }

    private func row(title: String, provider: AgentProvider, status: LocalizedStringResource,
                     color: Color, target: SessionJumpTarget?, id: String) -> some View {
        Button { jump(to: id, target: target, notice: $notice) } label: {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 3, height: 28)
                providerIcon(provider)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 11, weight: .bold, design: .rounded)).lineLimit(1)
                    Text(provider == .claude ? "Claude Code" : "Codex")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.ink.swiftUI.opacity(0.7))
                }
                Spacer(minLength: 3)
                Text(status).font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(theme.ink.swiftUI.opacity(0.55))
            }
            .padding(.horizontal, 9).padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(theme.surface.swiftUI))
        }
        .buttonStyle(.plain)
    }

    private func providerIcon(_ provider: AgentProvider) -> some View {
        Image(systemName: provider == .claude ? "sparkle" : "chevron.left.forwardslash.chevron.right")
            .font(.system(size: provider == .claude ? 12 : 9, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 23, height: 23)
            .background(RoundedRectangle(cornerRadius: 6).fill(provider == .claude
                ? Color(red: 0.85, green: 0.44, blue: 0.33)
                : Color(red: 0.34, green: 0.63, blue: 0.62)))
            .accessibilityHidden(true)
    }

    private var footer: some View {
        VStack(spacing: 9) {
            Rectangle().fill(theme.panelHighlight.swiftUI).frame(height: 1)
            HStack {
                Toggle("Meow on completion", isOn: Binding(get: { model.selection.soundEnabled },
                                                           set: { model.setSound($0) }))
                    .toggleStyle(.checkbox)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                Spacer()
                Button {
                    model.select(nil)
                    onDismiss()
                } label: {
                    Label("Return to notch", systemImage: "arrow.uturn.backward")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.accent.swiftUI)
            }
        }
    }

    private func priority(_ session: AgentSession) -> Int {
        switch session.state {
        case .needsApproval: 0
        case .error: 1
        case .turnDone: 2
        case .working: 3
        default: 4
        }
    }

    private func state(_ value: AgentState) -> LocalizedStringResource {
        switch value {
        case .needsApproval: "Needs approval"
        case .error: "Error"
        case .turnDone: "Done"
        case .working: "Working"
        default: "Idle"
        }
    }

    private func stateColor(_ value: AgentState) -> Color {
        switch value {
        case .needsApproval: .orange
        case .error: .red
        case .working, .turnDone: theme.accent.swiftUI
        default: theme.ink.swiftUI.opacity(0.65)
        }
    }
}
