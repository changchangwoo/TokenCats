import SwiftUI

struct DesktopCatView: View {
    @ObservedObject private var model = DesktopCatModel.shared
    @ObservedObject private var hub = AgentHub.shared
    let onTap: () -> Void
    let onDrag: (CGSize) -> Void
    let onDragEnd: () -> Void
    @State private var frame = 0
    @State private var grooming = false
    @State private var lastDrag: CGSize = .zero
    @State private var groomTask: Task<Void, Never>?

    /// Room around the art for the badge; the panel is the art plus this.
    static let margin: CGFloat = 16
    private var side: CGFloat { model.selection.catSize }
    private var badge: DesktopCatBadge? {
        DesktopCatBadge.representative(summary: hub.summary, sessions: hub.sessions, results: hub.results)
    }

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .topTrailing) {
                if let cat = model.cat,
                   let art = CatSprites.shared.frame(clip: grooming ? "groom" : "idle", index: frame, coat: cat.coat) {
                    Image(decorative: art, scale: 1)
                        .resizable()
                        .interpolation(.none)
                        .frame(width: side, height: side)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if let badge { DesktopCatBadgeMark(badge: badge) }
            }
            .frame(width: side + Self.margin, height: side + Self.margin)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open sessions and usage")
        .contextMenu { menu }
        .onHover { hovering in
            DesktopCatUsageModel.shared.hovering = hovering
            if hovering { DesktopCatUsageModel.shared.refreshTokens() }
        }
        .simultaneousGesture(DragGesture(minimumDistance: 6)
            .onChanged { value in
                onDrag(CGSize(width: value.translation.width - lastDrag.width,
                              height: value.translation.height - lastDrag.height))
                lastDrag = value.translation
            }
            .onEnded { _ in lastDrag = .zero; onDragEnd() })
        .onReceive(hub.$desktopCompletion.dropFirst().compactMap { $0 }) { _ in
            guard model.visibleCatID != nil else { return }
            groomTask?.cancel()
            groomTask = Task { @MainActor in
                grooming = true
                for index in 0..<10 {
                    if Task.isCancelled { break }
                    frame = index
                    try? await Task.sleep(for: .milliseconds(125))
                }
                if !Task.isCancelled {
                    grooming = false
                    frame = 0
                }
            }
            DesktopCatSound.play(enabled: model.selection.soundEnabled)
        }
        .onDisappear { groomTask?.cancel() }
    }

    @ViewBuilder private var menu: some View {
        Button("Sessions and usage", action: onTap)
        Menu("Size") {
            ForEach(DesktopCatSelection.sizes, id: \.self) { size in
                Toggle(isOn: Binding(get: { model.selection.catSize == size },
                                     set: { if $0 { model.setSize(size) } })) {
                    Text(verbatim: "\(Int(size)) px")
                }
            }
        }
        Toggle("Meow on completion", isOn: Binding(get: { model.selection.soundEnabled },
                                                   set: { model.setSound($0) }))
        Divider()
        Button("Return to notch") { model.select(nil) }
    }
}

/// Colour and glyph both change with the state, so the mark reads without colour.
struct DesktopCatBadgeMark: View {
    let badge: DesktopCatBadge

    private var glyph: String {
        switch badge {
        case .needsApproval: "exclamationmark"
        case .error: "xmark"
        case .done: "checkmark"
        case .working: "ellipsis"
        }
    }

    private var color: Color {
        switch badge {
        case .needsApproval: .orange
        case .error: .red
        case .done: Color(red: 0.30, green: 0.69, blue: 0.42)
        case .working: Color(red: 0.36, green: 0.55, blue: 0.86)
        }
    }

    private var label: LocalizedStringResource {
        switch badge {
        case .needsApproval: "Needs approval"
        case .error: "Error"
        case .done: "Done"
        case .working: "Working"
        }
    }

    var body: some View {
        Image(systemName: glyph)
            .font(.system(size: 9, weight: .black))
            .foregroundStyle(.white)
            .frame(width: 18, height: 18)
            .background(Circle().fill(color))
            .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 1.5))
            .accessibilityLabel(Text(label))
    }
}
