import SwiftUI

struct DesktopCatView: View {
    @ObservedObject private var model = DesktopCatModel.shared
    @ObservedObject private var hub = AgentHub.shared
    let onTap: () -> Void
    let onDragTo: (NSPoint) -> Void
    let onDragEnd: () -> Void
    @State private var clip = "idle"
    @State private var frame = 0
    @State private var animation: Task<Void, Never>?
    @State private var idleLife: Task<Void, Never>?
    @State private var petUntil = Date.distantPast
    @State private var stroked: CGFloat = 0
    @State private var lastHeartAt = Date.distantPast
    @State private var hearts: [UUID] = []

    /// Room around the art for the badge; the panel is the art plus this.
    static let margin: CGFloat = 16
    private var side: CGFloat { model.selection.catSize }
    private var badge: DesktopCatBadge? {
        DesktopCatBadge.representative(summary: hub.summary, sessions: hub.sessions, results: hub.results)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let cat = model.cat, let art = CatSprites.shared.frame(clip: clip, index: frame, coat: cat.coat) {
                Image(decorative: art, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: side, height: side)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            ForEach(hearts, id: \.self) { id in
                DesktopCatHeart(scale: max(1, side / 96)) { hearts.removeAll { $0 == id } }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            if let badge { DesktopCatBadgeMark(badge: badge) }
            DesktopCatSurface(onClick: onTap, onDragTo: onDragTo, onDragEnd: onDragEnd,
                              onHover: { hovering in
                                  DesktopCatUsageModel.shared.hovering = hovering
                                  if hovering { DesktopCatUsageModel.shared.refreshTokens() } else { stroked = 0 }
                              },
                              onStroke: stroke, menu: makeMenu)
        }
        .frame(width: side + Self.margin, height: side + Self.margin)
        .accessibilityElement()
        .accessibilityLabel("Open sessions and usage")
        .accessibilityAddTraits(.isButton)
        .onReceive(hub.$desktopCompletion.dropFirst().compactMap { $0 }) { _ in
            guard model.visibleCatID != nil else { return }
            groom()
            DesktopCatSound.play(enabled: model.selection.soundEnabled)
        }
        .onAppear(perform: startIdleLife)
        .onDisappear {
            animation?.cancel()
            idleLife?.cancel()
        }
    }

    // MARK: Animation

    private func groom() {
        guard let coat = model.cat?.coat else { return }
        let count = max(1, CatSprites.shared.clipLength("groom", coat: coat))
        animation?.cancel()
        animation = Task { @MainActor in
            clip = "groom"
            for index in 0..<count {
                if Task.isCancelled { return }
                frame = index
                try? await Task.sleep(for: .milliseconds(125))
            }
            if !Task.isCancelled { rest() }
        }
    }

    private func rest() {
        clip = "idle"
        frame = 0
        animation = nil
    }

    /// Seconds of sitting still between two grooms.
    private static let groomCooldown = 10.0

    /// Grooms by itself, so the cat is not a still picture between agent events. The cooldown counts from the end
    /// of whatever it was last doing, so petting or a completion groom pushes the next one back.
    private func startIdleLife() {
        idleLife?.cancel()
        idleLife = Task { @MainActor in
            var restingSince = Date()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if animation != nil { restingSince = Date(); continue }
                if Date().timeIntervalSince(restingSince) >= Self.groomCooldown, model.visibleCatID != nil {
                    groom()
                    restingSince = Date()
                }
            }
        }
    }

    // MARK: Petting

    /// Stroking is pointer travel over the cat. It takes a little travel to start, so crossing the cat on the
    /// way elsewhere does nothing; a heart floats once per `CatHeartInteraction.cooldown`, as in the room.
    private func stroke(_ distance: CGFloat) {
        guard let id = model.cat?.id else { return }
        stroked += distance
        guard stroked > 40 else { return }
        let now = Date()
        let wasPetting = now < petUntil
        petUntil = now.addingTimeInterval(0.7)
        if !wasPetting { startPetPose() }
        if now.timeIntervalSince(lastHeartAt) >= CatHeartInteraction.cooldown {
            lastHeartAt = now
            hearts.append(UUID())
            CatBondModel.shared.pet(id)
            Task { await ChuruModel.shared.record(.pet) }
        }
    }

    private func startPetPose() {
        animation?.cancel()
        animation = Task { @MainActor in
            clip = "pet"
            var index = 0
            while !Task.isCancelled, Date() < petUntil {
                frame = index
                index += 1
                try? await Task.sleep(for: .milliseconds(200))
            }
            if !Task.isCancelled {
                stroked = 0
                rest()
            }
        }
    }

    // MARK: Menu

    private func makeMenu() -> NSMenu {
        let language = AppLanguage.shared
        let menu = NSMenu()
        menu.addItem(ClosureMenuItem(language.string("Sessions and usage"), handler: onTap))
        if let cat = model.cat, let price = StoreModel.shared.catalog?.treatPrice,
           CatBondModel.shared.level(of: cat.id) < CatBondRules.maxLevel {
            let priceText = language.string(StoreFormat.churu(price))
            menu.addItem(ClosureMenuItem(language.string("Give churu · \(priceText)")) {
                Task { @MainActor in
                    if case .treated = await StoreModel.shared.purchase(.treat(catID: cat.id)) {
                        for delay in [0.0, 0.25, 0.5] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { hearts.append(UUID()) }
                        }
                    } else {
                        NSSound.beep()
                    }
                }
            })
        }
        let sizes = NSMenu()
        for size in DesktopCatSelection.sizes {
            sizes.addItem(ClosureMenuItem("\(Int(size)) px", checked: model.selection.catSize == size) {
                model.setSize(size)
            })
        }
        let sizeItem = NSMenuItem(title: language.string("Size"), action: nil, keyEquivalent: "")
        sizeItem.submenu = sizes
        menu.addItem(sizeItem)
        menu.addItem(ClosureMenuItem(language.string("Meow on completion"), checked: model.selection.soundEnabled) {
            model.setSound(!model.selection.soundEnabled)
        })
        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem(language.string("Return to notch")) { model.select(nil) })
        return menu
    }
}

/// The room's pixel heart, rising and fading once.
private struct DesktopCatHeart: View {
    let scale: CGFloat
    let onDone: () -> Void
    @State private var risen = false
    private static let rows = [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."]

    var body: some View {
        Canvas { graphics, _ in
            let pixel = 2 * scale
            var pixels = Path()
            for (row, line) in Self.rows.enumerated() {
                for (column, mark) in line.enumerated() where mark == "X" {
                    pixels.addRect(CGRect(x: CGFloat(column) * pixel, y: CGFloat(row) * pixel, width: pixel, height: pixel))
                }
            }
            graphics.fill(pixels, with: .color(Color(red: 0.96, green: 0.28, blue: 0.46)))
        }
        .frame(width: 14 * scale, height: 12 * scale)
        .offset(y: risen ? 0 : 16 * scale)
        .opacity(risen ? 0 : 1)
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.9)) { risen = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: onDone)
        }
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
            .allowsHitTesting(false)
            .accessibilityLabel(Text(label))
    }
}
