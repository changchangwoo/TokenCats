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
    @State private var life: CatLife?
    @State private var dragging = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lastHeartAt = Date.distantPast
    @State private var hearts: [UUID] = []

    /// Room around the art for the hearts; the panel is the art plus this.
    static let margin: CGFloat = 16
    private var side: CGFloat { model.selection.catSize }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let cat = model.cat, let art = CatSprites.shared.frame(clip: clip, index: frame, coat: cat.coat) {
                Group {
                    if clip == "idle", model.visibleCatID != nil, !dragging, !reduceMotion,
                       let sprite = CatSprites.shared.livingArt(cat.coat) {
                        DesktopIdleSprite(id: cat.id, coat: cat.coat, art: sprite, life: $life)
                    } else {
                        Image(decorative: art, scale: 1).resizable().interpolation(.none)
                    }
                }
                    .frame(width: side, height: side)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(model.selection.catOpacity)
            }
            ForEach(hearts, id: \.self) { id in
                DesktopCatHeart(scale: max(1, side / 96)) { hearts.removeAll { $0 == id } }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            DesktopCatSurface(onClick: onTap, onDragTo: { dragging = true; onDragTo($0) },
                              onDragEnd: { dragging = false; onDragEnd() },
                              onHover: { hovering in
                                  DesktopCatUsageModel.shared.hovering = hovering
                                  if hovering { DesktopCatUsageModel.shared.refreshTokens() }
                              },
                              onStroke: stroke, menu: makeMenu)
        }
        .frame(width: side + Self.margin, height: side + Self.margin)
        .accessibilityElement()
        .accessibilityLabel("Open sessions and usage")
        .accessibilityAddTraits(.isButton)
        .onReceive(hub.$desktopCompletion.dropFirst().compactMap { $0 }) { reaction in
            // A sub-agent finishing while its terminal's main session still works is not the news.
            guard model.visibleCatID != nil,
                  !DesktopSessionList.terminalStillBusy(after: reaction.sessionID, sessions: hub.sessions) else { return }
            groom()
            DesktopCatSound.play(enabled: model.selection.soundEnabled)
            say(.done, about: reaction.sessionID)
        }
        .onChange(of: hub.summary.working > 0) { _, working in
            if working { react(.working) }
        }
        .onChange(of: unseenErrors) { old, new in
            if let id = new.subtracting(old).first {
                react(.error)
                say(.error, about: id)
            }
        }
        .onChange(of: awaitingApproval) { old, new in
            if let id = new.subtracting(old).first {
                react(.approval)
                say(.needsApproval, about: id)
            }
        }
        .onAppear(perform: startIdleLife)
        .onDisappear {
            animation?.cancel()
            idleLife?.cancel()
        }
    }

    // MARK: Status

    private func react(_ cue: CatLife.Cue) {
        guard model.visibleCatID != nil, clip == "idle", !dragging, !reduceMotion else { return }
        life?.react(to: cue)
    }

    private var unseenErrors: Set<String> {
        Set(hub.results.filter { !$0.seen && $0.outcome == .error }.map(\.id))
    }

    private var awaitingApproval: Set<String> {
        Set(hub.sessions.filter { $0.state == .needsApproval }.map(\.id))
    }

    /// States are said in the text bubble above the cat, with the session's name; nothing is drawn on the cat.
    private func say(_ news: DesktopCatNews, about id: String) {
        let title = hub.sessions.first { $0.id == id }.map { $0.terminalTitle ?? $0.folderName }
            ?? hub.results.first { $0.id == id }?.title
        if let title { DesktopCatUsageModel.shared.announce(news, title: title) }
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
                if Date().timeIntervalSince(restingSince) >= Self.groomCooldown, model.visibleCatID != nil,
                   !dragging, reduceMotion || life?.isBusy != true {
                    groom()
                    restingSince = Date()
                }
            }
        }
    }

    // MARK: Petting

    /// Stroking is pointer travel over the cat. It takes a little travel to start, so crossing the cat on the
    /// way elsewhere does nothing; a heart floats once per `CatHeartInteraction.cooldown`, as in the room.
    private func stroke() {
        guard let id = model.cat?.id else { return }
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
            let title = language.string(DesktopCatSelection.name(of: size).title)
            sizes.addItem(ClosureMenuItem(title, checked: model.selection.catSize == size) {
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


private struct DesktopIdleSprite: View {
    let id: String
    let coat: String
    let art: CatIdleArt
    @Binding var life: CatLife?
    @State private var pose = IdlePose()
    @ObservedObject private var battery = BatteryStatusViewModel.shared
    @AppStorage(AppSettings.Key.animationQuality) private var quality = AppSettings.Default.animationQuality
    @AppStorage(AppSettings.Key.batterySaver) private var batterySaver = AppSettings.Default.batterySaver

    var body: some View {
        let power = AppSettings.power
        Canvas { graphics, size in
            graphics.withCGContext { art.draw(pose, in: $0, rect: CGRect(origin: .zero, size: size)) }
        }
        .task(id: power) {
            guard power.smallAnimations, power.quality != .saver else { pose = IdlePose(); life = nil; return }
            if life == nil { life = CatLife(id: id, coat: coat) }
            while !Task.isCancelled {
                let point = DesktopCatPanel.shared.pointer()
                pose = life?.step(now: ProcessInfo.processInfo.systemUptime, pointer: point,
                                  bond: CatBondModel.shared.level(of: id)) ?? IdlePose()
                let fps = power.quality.framesPerSecond * (life?.isBusy == true ? 2 : 1)
                try? await Task.sleep(for: .seconds(1 / fps))
            }
        }
    }
}
