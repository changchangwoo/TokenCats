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

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .topTrailing) {
                if let cat = model.cat,
                   let art = CatSprites.shared.frame(clip: grooming ? "groom" : "idle", index: frame, coat: cat.coat) {
                    Image(decorative: art, scale: 1)
                        .interpolation(.none)
                        .frame(width: 96, height: 96)
                }
                if hub.summary.needsApproval > 0 || hub.results.contains(where: { !$0.seen }) {
                    Circle().fill(hub.summary.needsApproval > 0 ? .orange : .red)
                        .frame(width: 12, height: 12).offset(x: -10, y: 5)
                }
            }
            .frame(width: 112, height: 112)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open agent sessions")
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
}
