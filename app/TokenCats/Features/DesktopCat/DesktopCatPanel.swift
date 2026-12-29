import AppKit
import Combine
import SwiftUI

@MainActor
final class DesktopCatPanel {
    static let shared = DesktopCatPanel()
    private let model = DesktopCatModel.shared
    private var catPanel: NSPanel?

    func ownsCatWindow(_ window: NSWindow) -> Bool { window === catPanel }
    private var trayPanel: NSPanel?
    private var bubblePanel: NSPanel?
    private var outsideClickMonitors: [Any] = []
    /// Sessions whose lines the open list has shown; they count as looked at once it closes.
    private var shownSessions: Set<String> = []
    private var subscriptions: Set<AnyCancellable> = []

    private init() {
        // start() installs the initial view. Only rebuild it for subsequent changes.
        model.$selection.map(\.catID).removeDuplicates().dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.sync() }
        }.store(in: &subscriptions)
        model.$selection.map(\.catSize).removeDuplicates().dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.resize() }
        }.store(in: &subscriptions)
        model.$temporarilyHidden.dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.sync() }
        }.store(in: &subscriptions)
        FullscreenDetector.shared.$fullscreenStatus.sink { [weak self] status in
            DispatchQueue.main.async { self?.applyFullscreen(status) }
        }.store(in: &subscriptions)
    }

    private var observing = false

    func start() {
        observeSystem()
        sync()
    }

    /// Lock, unlock and display changes, watched here so the cat behaves the same in notch and menu bar mode.
    private func observeSystem() {
        guard !observing else { return }
        observing = true
        let distributed = DistributedNotificationCenter.default()
        distributed.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { DesktopCatModel.shared.setHidden(true, for: .screenLocked) }
        }
        distributed.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                DesktopCatModel.shared.setHidden(false, for: .screenLocked)
                self?.reclamp()
            }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reclamp() }
        }
    }

    private func sync() {
        guard model.visibleCatID != nil else {
            fade(catPanel, to: 0)
            catPanel?.contentView = nil
            closeTray()
            fade(bubblePanel, to: 0)
            DesktopCatUsageModel.shared.setActive(false)
            return
        }
        if catPanel == nil { catPanel = makePanel(size: panelSize) }
        guard let catPanel else { return }
        catPanel.setContentSize(panelSize)
        catPanel.contentView = NSHostingView(rootView: DesktopCatView(
            onTap: { [weak self] in self?.toggleTray() },
            onDragTo: { [weak self] origin in self?.move(to: origin) },
            onDragEnd: { [weak self] in self?.savePosition() }).localized())
        if let x = model.selection.x, let y = model.selection.y {
            catPanel.setFrameOrigin(clamped(NSPoint(x: x, y: y), size: catPanel.frame.size))
        } else if let screen = NSScreen.main {
            catPanel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - 152, y: screen.visibleFrame.minY + 70))
        }
        fade(catPanel, to: 1)
        showBubble()
        DesktopCatUsageModel.shared.setActive(true)
    }

    /// A full-screen app on the cat's display (a video, a talk, a game) sends the cat away until it ends.
    private func applyFullscreen(_ status: [String: Bool]) {
        let spot = catPanel.map { NSPoint(x: $0.frame.midX, y: $0.frame.midY) }
            ?? model.selection.x.flatMap { x in model.selection.y.map { NSPoint(x: x, y: $0) } }
        let screen = spot.flatMap { point in NSScreen.screens.first { $0.frame.contains(point) } } ?? NSScreen.main
        let covered = screen?.displayUUID.flatMap { status[$0] } ?? false
        model.setHidden(covered, for: .fullscreen)
    }

    /// Read a position only while drawing. The interactive window stays the size of the cat.
    func pointer() -> RoomPoint? {
        guard let panel = catPanel, panel.isVisible, NSEvent.pressedMouseButtons == 0 else { return nil }
        let point = NSEvent.mouseLocation
        let scale = 96 / model.selection.catSize
        return RoomPoint(x: (point.x - panel.frame.midX) * scale, y: (panel.frame.midY - point.y) * scale)
    }

    private var panelSize: NSSize {
        let side = model.selection.catSize + DesktopCatView.margin
        return NSSize(width: side, height: side)
    }

    /// Grows and shrinks around the cat's feet, so it stays where it was put.
    private func resize() {
        guard let catPanel, model.visibleCatID != nil else { return }
        let old = catPanel.frame
        let size = panelSize
        let origin = clamped(NSPoint(x: old.midX - size.width / 2, y: old.minY), size: size)
        catPanel.setFrame(NSRect(origin: origin, size: size), display: true)
        model.setPosition(x: origin.x, y: origin.y)
        placeTray()
        placeBubble()
    }

    /// The bubble is its own click-through panel, so it never blocks what is under it.
    private func showBubble() {
        if bubblePanel == nil {
            let panel = makePanel(size: DesktopCatBubble.size)
            panel.ignoresMouseEvents = true
            panel.contentView = NSHostingView(rootView: DesktopCatBubble().localized())
            bubblePanel = panel
        }
        placeBubble()
        fade(bubblePanel, to: 1)
    }

    /// Leaving is immediate: a cat that lingers and fades over a full-screen app is worse than one that is gone.
    /// Coming back fades in, so it does not pop onto the desktop.
    private func fade(_ panel: NSPanel?, to alpha: CGFloat) {
        guard let panel else { return }
        guard alpha > 0 else {
            panel.alphaValue = 0
            panel.orderOut(nil)
            return
        }
        if !panel.isVisible { panel.alphaValue = 0 }
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.25
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = alpha
        }
    }

    private func placeBubble() {
        guard let catPanel, let bubblePanel else { return }
        let size = DesktopCatBubble.size
        var origin = NSPoint(x: catPanel.frame.midX - size.width / 2, y: catPanel.frame.maxY - 6)
        // No room above (cat at the top of the screen): the bubble hangs below instead.
        if let visible = (NSScreen.screens.first { $0.frame.intersects(catPanel.frame) } ?? NSScreen.main)?.visibleFrame,
           origin.y + size.height > visible.maxY {
            origin.y = catPanel.frame.minY - size.height + 6
        }
        bubblePanel.setFrameOrigin(origin)
    }

    /// A borderless panel takes no keyboard input unless it says it can; the session list needs it for renaming.
    private final class TypingPanel: NSPanel {
        override var canBecomeKey: Bool { true }
    }

    private func makePanel(size: NSSize, typing: Bool = false) -> NSPanel {
        let panel = (typing ? TypingPanel.self : NSPanel.self).init(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary]
        panel.hidesOnDeactivate = false
        return panel
    }

    private func toggleTray() {
        if let trayPanel, trayPanel.isVisible { closeTray(); return }
        DesktopCatUsageModel.shared.refreshTokens()
        DesktopCatUsageModel.shared.refreshLimits()
        let hub = AgentHub.shared
        let count = DesktopSessionList.rows(sessions: hub.sessions, results: hub.results, names: hub.sessionNames,
                                            now: Date()).count
        let hasStatus = hub.summary.needsApproval + hub.summary.working + hub.summary.unseenDone > 0
        let height = DesktopSessionTray.preferredHeight(rowCount: count, hasStatus: hasStatus)
        if trayPanel == nil { trayPanel = makePanel(size: NSSize(width: 330, height: height), typing: true) }
        guard let trayPanel, catPanel != nil else { return }
        trayPanel.setContentSize(NSSize(width: 330, height: height))
        trayPanel.hasShadow = true
        shownSessions = []
        trayPanel.contentView = NSHostingView(rootView: DesktopSessionTray(
            onShown: { [weak self] ids in self?.shownSessions.formUnion(ids) },
            onTyping: { [weak self] in self?.trayPanel?.makeKey() },
            onDismiss: { [weak self] in self?.closeTray() }).localized())
        placeTray()
        trayPanel.orderFrontRegardless()
        watchOutsideClicks()
    }

    /// Centred above the cat, kept on screen.
    private func placeTray() {
        guard let trayPanel, let catPanel else { return }
        let size = trayPanel.frame.size
        let origin = NSPoint(x: catPanel.frame.midX - size.width / 2, y: catPanel.frame.maxY + 8)
        trayPanel.setFrameOrigin(clamped(origin, size: size))
    }

    /// Only what the list actually showed counts as looked at, and only once it closes, so its lines stay while it
    /// is open. A visit to Cat settings alone, or a result below the list's cut, keeps its unseen mark.
    private func closeTray() {
        AgentHub.shared.markSeen(shownSessions)
        shownSessions = []
        trayPanel?.orderOut(nil)
        outsideClickMonitors.forEach(NSEvent.removeMonitor)
        outsideClickMonitors = []
    }

    /// The list closes on a click anywhere else: in another app (global) or in another TokenCats window (local).
    /// A click on the cat is left to the cat, which toggles the list itself.
    private func watchOutsideClicks() {
        guard outsideClickMonitors.isEmpty else { return }
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.closeTray() }
        }) { outsideClickMonitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated {
                if let self, event.window !== self.trayPanel, event.window !== self.catPanel { self.closeTray() }
            }
            return event
        }) { outsideClickMonitors.append(local) }
    }

    private func move(to origin: NSPoint) {
        guard let catPanel else { return }
        catPanel.setFrameOrigin(clamped(origin, size: catPanel.frame.size))
        closeTray()
        placeBubble()
    }

    private func savePosition() {
        guard let point = catPanel?.frame.origin else { return }
        model.setPosition(x: point.x, y: point.y)
        applyFullscreen(FullscreenDetector.shared.fullscreenStatus)
    }

    func reclamp() {
        guard let catPanel else { return }
        let point = clamped(catPanel.frame.origin, size: catPanel.frame.size)
        catPanel.setFrameOrigin(point)
        model.setPosition(x: point.x, y: point.y)
        closeTray()
        placeBubble()
    }

    private func clamped(_ point: NSPoint, size: NSSize) -> NSPoint {
        let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return point }
        return NSPoint(x: min(max(point.x, frame.minX), frame.maxX - size.width),
                       y: min(max(point.y, frame.minY), frame.maxY - size.height))
    }
}
