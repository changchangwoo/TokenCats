import Foundation

/// A press can open the tray, pet once, or move the panel, never more than one.
struct DesktopCatPress {
    enum Action { case openTray, pet, endDrag, none }
    static let holdTime = 0.45
    private static let dragDistance = 6.0

    private var startedAt: TimeInterval?
    private var dragging = false

    mutating func begin(at time: TimeInterval) {
        startedAt = time
        dragging = false
    }

    mutating func drag(distance: Double) -> Bool {
        guard startedAt != nil else { return false }
        dragging = dragging || distance >= Self.dragDistance
        return dragging
    }

    mutating func hold() -> Bool {
        guard startedAt != nil, !dragging else { return false }
        startedAt = nil
        return true
    }

    mutating func release(at time: TimeInterval, clickCount: Int) -> Action {
        guard let start = startedAt else { return .none }
        startedAt = nil
        if dragging { return .endDrag }
        // The main queue may not have delivered the hold timer yet.
        if time - start >= Self.holdTime { return .pet }
        return clickCount == 1 ? .openTray : .none
    }
}
