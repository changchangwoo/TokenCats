import AppKit
import Combine
import SwiftUI

@MainActor
final class DesktopCatPanel {
    static let shared = DesktopCatPanel()
    private let model = DesktopCatModel.shared
    private var catPanel: NSPanel?
    private var trayPanel: NSPanel?
    private var subscriptions: Set<AnyCancellable> = []

    private init() {
        model.$selection.map(\.catID).removeDuplicates().sink { [weak self] _ in
            DispatchQueue.main.async { self?.sync() }
        }.store(in: &subscriptions)
        model.$temporarilyHidden.sink { [weak self] _ in
            DispatchQueue.main.async { self?.sync() }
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
            MainActor.assumeIsolated { DesktopCatModel.shared.setHidden(true) }
        }
        distributed.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                DesktopCatModel.shared.setHidden(false)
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
            catPanel?.orderOut(nil)
            trayPanel?.orderOut(nil)
            return
        }
        if catPanel == nil { catPanel = makePanel(size: NSSize(width: 112, height: 112)) }
        guard let catPanel else { return }
        catPanel.contentView = NSHostingView(rootView: DesktopCatView(
            onTap: { [weak self] in self?.toggleTray() },
            onDrag: { [weak self] delta in self?.drag(by: delta) },
            onDragEnd: { [weak self] in self?.savePosition() }).localized())
        if let x = model.selection.x, let y = model.selection.y {
            catPanel.setFrameOrigin(clamped(NSPoint(x: x, y: y), size: catPanel.frame.size))
        } else if let screen = NSScreen.main {
            catPanel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - 152, y: screen.visibleFrame.minY + 70))
        }
        catPanel.orderFrontRegardless()
    }

    private func makePanel(size: NSSize) -> NSPanel {
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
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
        if let trayPanel, trayPanel.isVisible { trayPanel.orderOut(nil); return }
        let hub = AgentHub.shared
        let count = hub.sessions.count + hub.results.filter { result in
            !hub.sessions.contains(where: { $0.id == result.id })
        }.count
        let hasStatus = hub.summary.needsApproval + hub.summary.working + hub.summary.unseenDone > 0
        let height = DesktopSessionTray.preferredHeight(rowCount: count, hasStatus: hasStatus)
        if trayPanel == nil { trayPanel = makePanel(size: NSSize(width: 330, height: height)) }
        guard let trayPanel, let catPanel else { return }
        trayPanel.setContentSize(NSSize(width: 330, height: height))
        trayPanel.hasShadow = true
        trayPanel.contentView = NSHostingView(rootView: DesktopSessionTray(onDismiss: { [weak self] in
            self?.trayPanel?.orderOut(nil)
        }).localized())
        let candidate = NSPoint(x: catPanel.frame.midX - 165, y: catPanel.frame.maxY + 8)
        trayPanel.setFrameOrigin(clamped(candidate, size: trayPanel.frame.size))
        trayPanel.orderFrontRegardless()
    }

    private func drag(by delta: CGSize) {
        guard let catPanel else { return }
        let origin = catPanel.frame.origin
        let point = clamped(NSPoint(x: origin.x + delta.width, y: origin.y - delta.height), size: catPanel.frame.size)
        catPanel.setFrameOrigin(point)
        trayPanel?.orderOut(nil)
    }

    private func savePosition() {
        guard let point = catPanel?.frame.origin else { return }
        model.setPosition(x: point.x, y: point.y)
    }

    func reclamp() {
        guard let catPanel else { return }
        let point = clamped(catPanel.frame.origin, size: catPanel.frame.size)
        catPanel.setFrameOrigin(point)
        model.setPosition(x: point.x, y: point.y)
        trayPanel?.orderOut(nil)
    }

    private func clamped(_ point: NSPoint, size: NSSize) -> NSPoint {
        let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return point }
        return NSPoint(x: min(max(point.x, frame.minX), frame.maxX - size.width),
                       y: min(max(point.y, frame.minY), frame.maxY - size.height))
    }
}
