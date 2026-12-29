import AppKit
import SwiftUI

/// Mouse handling for the desktop cat, in AppKit: a SwiftUI drag measures against a window that is itself
/// moving, which makes the cat lag and jitter. Here the drag follows the pointer in screen coordinates.
struct DesktopCatSurface: NSViewRepresentable {
    let onClick: () -> Void
    /// The window origin the drag asks for.
    let onDragTo: (NSPoint) -> Void
    let onDragEnd: () -> Void
    let onHover: (Bool) -> Void
    let onLongPress: () -> Void
    let menu: () -> NSMenu

    func makeNSView(context: Context) -> DesktopCatSurfaceView { DesktopCatSurfaceView() }

    func updateNSView(_ view: DesktopCatSurfaceView, context: Context) {
        view.onClick = onClick
        view.onDragTo = onDragTo
        view.onDragEnd = onDragEnd
        view.onHover = onHover
        view.onLongPress = onLongPress
        view.makeMenu = menu
    }
}

final class DesktopCatSurfaceView: NSView {
    var onClick: (() -> Void)?
    var onDragTo: ((NSPoint) -> Void)?
    var onDragEnd: (() -> Void)?
    var onHover: ((Bool) -> Void)?
    var onLongPress: (() -> Void)?
    var makeMenu: (() -> NSMenu)?
    private var downAt: NSPoint = .zero
    private var originAtDown: NSPoint = .zero
    private var press = DesktopCatPress()
    private var pendingHold: Task<Void, Never>?
    private var tracking: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
                                  owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) {
        onHover?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHover?(false)
    }

    override func mouseDown(with event: NSEvent) {
        pendingHold?.cancel()
        if event.modifierFlags.contains(.control), let menu = makeMenu?() {
            NSMenu.popUpContextMenu(menu, with: event, for: self)
            return
        }
        downAt = NSEvent.mouseLocation
        originAtDown = window?.frame.origin ?? .zero
        press.begin(at: event.timestamp)
        pendingHold = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(DesktopCatPress.holdTime))
            guard !Task.isCancelled, let self, window?.isVisible == true,
                  NSEvent.pressedMouseButtons & 1 != 0, press.hold() else { return }
            onLongPress?()
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let now = NSEvent.mouseLocation
        guard press.drag(distance: hypot(now.x - downAt.x, now.y - downAt.y)) else { return }
        pendingHold?.cancel()
        onDragTo?(NSPoint(x: originAtDown.x + now.x - downAt.x, y: originAtDown.y + now.y - downAt.y))
    }

    override func mouseUp(with event: NSEvent) {
        pendingHold?.cancel()
        switch press.release(at: event.timestamp, clickCount: event.clickCount) {
        case .openTray: onClick?()
        case .pet: onLongPress?()
        case .endDrag: onDragEnd?()
        case .none: break
        }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        pendingHold?.cancel()
        press = DesktopCatPress()
        super.viewWillMove(toWindow: newWindow)
    }

    override func menu(for event: NSEvent) -> NSMenu? { makeMenu?() }
}

/// A menu item that runs a closure; AppKit menus otherwise need a target object per action.
final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, checked: Bool = false, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
        state = checked ? .on : .off
    }

    @available(*, unavailable) required init(coder: NSCoder) { fatalError("not used") }

    @objc private func run() { handler() }
}
