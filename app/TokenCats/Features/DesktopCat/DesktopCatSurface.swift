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
    /// Pointer travel over the cat with no button down, in points.
    let onStroke: (CGFloat) -> Void
    let menu: () -> NSMenu

    func makeNSView(context: Context) -> DesktopCatSurfaceView { DesktopCatSurfaceView() }

    func updateNSView(_ view: DesktopCatSurfaceView, context: Context) {
        view.onClick = onClick
        view.onDragTo = onDragTo
        view.onDragEnd = onDragEnd
        view.onHover = onHover
        view.onStroke = onStroke
        view.makeMenu = menu
    }
}

final class DesktopCatSurfaceView: NSView {
    var onClick: (() -> Void)?
    var onDragTo: ((NSPoint) -> Void)?
    var onDragEnd: (() -> Void)?
    var onHover: ((Bool) -> Void)?
    var onStroke: ((CGFloat) -> Void)?
    var makeMenu: (() -> NSMenu)?
    private var downAt: NSPoint?
    private var originAtDown: NSPoint = .zero
    private var dragging = false
    private var lastMove: NSPoint?
    private var tracking: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
                                  owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) {
        lastMove = NSEvent.mouseLocation
        onHover?(true)
    }

    override func mouseExited(with event: NSEvent) {
        lastMove = nil
        onHover?(false)
    }

    override func mouseMoved(with event: NSEvent) {
        let now = NSEvent.mouseLocation
        if let lastMove { onStroke?(hypot(now.x - lastMove.x, now.y - lastMove.y)) }
        lastMove = now
    }

    override func mouseDown(with event: NSEvent) {
        downAt = NSEvent.mouseLocation
        originAtDown = window?.frame.origin ?? .zero
        dragging = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let downAt else { return }
        let now = NSEvent.mouseLocation
        if !dragging, hypot(now.x - downAt.x, now.y - downAt.y) < 4 { return }
        dragging = true
        onDragTo?(NSPoint(x: originAtDown.x + now.x - downAt.x, y: originAtDown.y + now.y - downAt.y))
    }

    override func mouseUp(with event: NSEvent) {
        if dragging { onDragEnd?() } else if downAt != nil { onClick?() }
        downAt = nil
        dragging = false
        lastMove = NSEvent.mouseLocation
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
