import SwiftUI

/// The desktop card uses the same palette and card roles as Collection.
struct DesktopSessionTray: View {
    @ObservedObject private var hub = AgentHub.shared
    @ObservedObject private var model = DesktopCatModel.shared
    @ObservedObject private var store = StoreModel.shared
    @ObservedObject private var churu = ChuruModel.shared
    @ObservedObject private var limits = UsageLimitsModel.shared
    @ObservedObject private var display = UIDisplayModel.shared
    @AppStorage(AppSettings.Key.roomTheme) private var backgroundID = AppSettings.Default.roomTheme
    @State private var notice: LocalizedStringResource?
    /// The cat's own settings, shown in place of the status.
    @State private var showingSettings: Bool
    /// The line whose name is being typed, and what has been typed so far.
    @State private var renaming: String?
    @State private var draft = ""
    @FocusState private var typingName: Bool
    /// The sessions whose lines are on screen, reported whenever the list is shown or changes.
    let onShown: (Set<String>) -> Void
    /// Called before a name is typed, so the window can take the keyboard.
    let onTyping: () -> Void
    let onDismiss: () -> Void

    init(startInSettings: Bool = false, onShown: @escaping (Set<String>) -> Void = { _ in },
         onTyping: @escaping () -> Void = {}, onDismiss: @escaping () -> Void) {
        _showingSettings = State(initialValue: startInSettings)
        self.onShown = onShown
        self.onTyping = onTyping
        self.onDismiss = onDismiss
    }

    /// A finished turn, on the session list and in the cat's bubble.
    static let doneGreen = Color(red: 0.44, green: 0.83, blue: 0.54)

    private var theme: RoomTheme { store.theme(id: backgroundID) }
    private var rows: [DesktopSessionRow] {
        DesktopSessionList.rows(sessions: hub.sessions, results: hub.results, names: hub.sessionNames, now: Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if showingSettings {
                settings.padding(.top, 12)
                Spacer(minLength: 0)
            } else {
                status
            }
        }
        .padding(14)
        .frame(width: 330, height: trayHeight, alignment: .topLeading)
        .foregroundStyle(theme.ink.swiftUI)
        .background(RoundedRectangle(cornerRadius: 16).fill(theme.panel.swiftUI))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.panelHighlight.swiftUI, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private var status: some View {
        Group {
            usage.padding(.top, 10)
            if rows.isEmpty {
                emptyState.padding(.vertical, 18)
            } else {
                if hub.summary.needsApproval + hub.summary.working + hub.summary.unseenDone > 0 {
                    statusStrip.padding(.top, 12)
                }
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(rows) { row in sessionRow(row) }
                    }
                    .padding(.top, 10)
                }
                .scrollIndicators(.automatic)
            }
            if notice == nil { Spacer(minLength: 8).frame(height: 8) }
            if let notice {
                Text(notice)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.accent.swiftUI)
                    .padding(.top, 9)
                    .padding(.bottom, 8)
            }
            footer
        }
        .onChange(of: shown, initial: true) { _, ids in onShown(ids) }
    }

    private var shown: Set<String> { rows.reduce(into: []) { $0.formUnion($1.covers) } }

    private var hasStatus: Bool { hub.summary.needsApproval + hub.summary.working + hub.summary.unseenDone > 0 }
    private var trayHeight: CGFloat { Self.preferredHeight(rowCount: rows.count, hasStatus: hasStatus) }

    static func preferredHeight(rowCount: Int, hasStatus: Bool) -> CGFloat {
        usageHeight + (rowCount == 0 ? 176 : min(400, max(176, CGFloat(124 + min(rowCount, 7) * 40 + (hasStatus ? 30 : 0)))))
    }

    /// Today's line and one line per provider, on a card.
    private static let usageHeight: CGFloat = 78

    private var cards: [UsageCard] {
        UsagePresentation.cards(sources: limits.sources, settings: display.settings.home, now: Date())
    }

    private var usage: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Text("Today").font(.system(size: 10, weight: .bold, design: .rounded))
                Spacer()
                if let tokens = churu.snapshot?.todayTokens {
                    Text("\(TokenCount.compact(tokens)) tokens")
                        .font(.system(size: 10, weight: .heavy, design: .rounded)).monospacedDigit()
                } else {
                    Text(verbatim: "…").font(.system(size: 10, weight: .heavy, design: .rounded))
                }
            }
            ForEach(cards.prefix(2)) { card in
                HStack(spacing: 6) {
                    Text(verbatim: card.name).font(.system(size: 10, weight: .bold, design: .rounded))
                    Spacer(minLength: 4)
                    if card.details.isEmpty {
                        Text(card.summary.text).font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.ink.swiftUI.opacity(0.7))
                    } else {
                        ForEach(Array(card.details.prefix(3).enumerated()), id: \.offset) { _, detail in
                            limitChip(detail)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9).padding(.vertical, 7)
        .frame(height: Self.usageHeight - 10, alignment: .top)
        .background(RoundedRectangle(cornerRadius: 8).fill(theme.surface.swiftUI))
    }

    private func limitChip(_ detail: UsageDetail) -> some View {
        let color: Color = switch detail.tier {
        case .critical: .red
        case .warning: .orange
        case .normal: theme.ink.swiftUI
        }
        return HStack(spacing: 3) {
            Text(detail.kind.title).foregroundStyle(theme.ink.swiftUI.opacity(0.7))
            if let value = detail.value {
                Text(verbatim: value).foregroundStyle(color).monospacedDigit()
            } else if detail.notes.contains(.reset) {
                Text("Reset").foregroundStyle(theme.ink.swiftUI.opacity(0.7))
            }
        }
        .font(.system(size: 9, weight: .bold, design: .rounded))
        .lineLimit(1)
    }

    private var header: some View {
        HStack(spacing: 7) {
            if showingSettings {
                Button { showingSettings = false } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(theme.surface.swiftUI))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            } else {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.accent.swiftUI)
            }
            Text(showingSettings ? "Cat settings" : "Agent sessions")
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
            if hub.summary.unseenDone > 0 { statusPill("Done", count: hub.summary.unseenDone, color: Self.doneGreen) }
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

    @ViewBuilder private func sessionRow(_ row: DesktopSessionRow) -> some View {
        if renaming == row.id {
            // Not inside the button: a click in the field would press it.
            rowContent(row)
        } else {
            Button {
                if row.status == .done { hub.acknowledgeDesktopCompletion(row.covers) }
                if row.canJump { jump(to: row.id, target: row.jumpTarget, notice: $notice) }
            } label: {
                rowContent(row)
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button("Rename…") { startRenaming(row) }
                if hub.sessionNames[row.id] != nil {
                    Button("Use original name") { hub.rename(row.id, to: "") }
                }
            }
        }
    }

    private func rowContent(_ row: DesktopSessionRow) -> some View {
        let color = color(row.status)
        return HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 3, height: 28)
            providerIcon(row.provider)
            VStack(alignment: .leading, spacing: 3) {
                if renaming == row.id {
                    TextField("Name", text: $draft)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .focused($typingName)
                        .onSubmit { finishRenaming(row.id) }
                        .onExitCommand { renaming = nil }
                } else {
                    Text(row.title).font(.system(size: 11, weight: .bold, design: .rounded)).lineLimit(1)
                }
                Text(row.provider == .claude ? "Claude Code" : "Codex")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.ink.swiftUI.opacity(0.7))
            }
            Spacer(minLength: 3)
            Text(label(row.status)).font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            // The arrow promises a jump, so it shows only where one can happen.
            if row.canJump {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(theme.ink.swiftUI.opacity(0.55))
            }
        }
        .padding(.horizontal, 9).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 8).fill(theme.surface.swiftUI))
    }

    private func startRenaming(_ row: DesktopSessionRow) {
        draft = row.title
        renaming = row.id
        onTyping()
        typingName = true
    }

    private func finishRenaming(_ id: String) {
        hub.rename(id, to: draft)
        renaming = nil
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

    /// The status page ends with one way into the cat's settings; the controls themselves live there.
    private var footer: some View {
        VStack(spacing: 9) {
            Rectangle().fill(theme.panelHighlight.swiftUI).frame(height: 1)
            HStack {
                Spacer()
                Button { showingSettings = true } label: {
                    Label("Cat settings", systemImage: "gearshape.fill")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.accent.swiftUI)
            }
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 10) {
            settingRow("Cat") {
                Picker("Cat", selection: Binding(get: { model.selection.catID ?? "" },
                                                 set: { if !$0.isEmpty { model.select($0) } })) {
                    ForEach(store.household.roomResidentsByEntry, id: \.id) { cat in
                        Text(CatNames.display(cat, in: store.household).text).tag(cat.id)
                    }
                }
                .labelsHidden()
                .controlSize(.small)
                .fixedSize()
            }
            settingRow("Size") {
                Picker("Size", selection: Binding(get: { model.selection.catSize }, set: { model.setSize($0) })) {
                    ForEach(DesktopCatSelection.sizes, id: \.self) { size in
                        Text(DesktopCatSelection.name(of: size).title).tag(size)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.small)
                .fixedSize()
            }
            settingRow("Opacity") {
                Slider(value: Binding(get: { model.selection.catOpacity }, set: { model.setOpacity($0) }),
                       in: DesktopCatSelection.opacityRange) { editing in
                    if !editing { model.saveOpacity() }
                }
                .controlSize(.mini)
                .tint(theme.accent.swiftUI)
                .frame(maxWidth: 150)
                Text(verbatim: "\(Int((model.selection.catOpacity * 100).rounded()))%")
                    .font(.system(size: 10, weight: .bold, design: .rounded)).monospacedDigit()
                    .frame(width: 34, alignment: .trailing)
            }
            settingRow("Meow on completion") {
                Toggle("Meow on completion", isOn: Binding(get: { model.selection.soundEnabled },
                                                           set: { model.setSound($0) }))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.mini)
            }
            Rectangle().fill(theme.panelHighlight.swiftUI).frame(height: 1)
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

    private func settingRow<Control: View>(_ title: LocalizedStringResource,
                                           @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 10, weight: .semibold, design: .rounded))
            Spacer(minLength: 6)
            control()
        }
        .frame(height: 22)
    }

    private func label(_ status: DesktopSessionRow.Status) -> LocalizedStringResource {
        switch status {
        case .needsApproval: "Needs approval"
        case .error: "Error"
        case .done: "Done"
        case .working: "Working"
        case .idle: "Idle"
        }
    }

    private func color(_ status: DesktopSessionRow.Status) -> Color {
        switch status {
        case .needsApproval: .orange
        case .error: .red
        case .done: Self.doneGreen
        case .working: theme.accent.swiftUI
        case .idle: theme.ink.swiftUI.opacity(0.7)
        }
    }
}

extension DesktopCatSelection.SizeName {
    var title: LocalizedStringResource {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }
}
