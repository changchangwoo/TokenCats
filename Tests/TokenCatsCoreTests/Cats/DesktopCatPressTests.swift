import Testing
@testable import TokenCatsCore

struct DesktopCatPressTests {
    @Test func clickOpensOnceEvenWithJitterOrASecondClick() {
        var press = DesktopCatPress()
        press.begin(at: 0)
        let jitter = press.drag(distance: 5)
        #expect(!jitter)
        let click = press.release(at: 0.1, clickCount: 1)
        #expect(click == .openTray)
        let lateHold = press.hold()
        #expect(!lateHold)
        press.begin(at: 0.2)
        let second = press.release(at: 0.3, clickCount: 2)
        #expect(second == .none)
    }

    @Test func holdingPetsOnceAndConsumesTheRelease() {
        var press = DesktopCatPress()
        press.begin(at: 0)
        let held = press.hold()
        #expect(held)
        let repeated = press.hold()
        #expect(!repeated)
        let dragged = press.drag(distance: 15)
        #expect(!dragged)
        let release = press.release(at: 1, clickCount: 1)
        #expect(release == .none)
    }

    @Test func releaseBeforeDelayedTimerUsesEventDuration() {
        var press = DesktopCatPress()
        press.begin(at: 0)
        let delayed = press.release(at: DesktopCatPress.holdTime, clickCount: 1)
        #expect(delayed == .pet)
        let lateHold = press.hold()
        #expect(!lateHold)
    }

    @Test func draggingCancelsTheHoldEvenAfterReturningToOrigin() {
        var press = DesktopCatPress()
        press.begin(at: 0)
        let started = press.drag(distance: 6)
        #expect(started)
        let returned = press.drag(distance: 0)
        #expect(returned)
        let held = press.hold()
        #expect(!held)
        let release = press.release(at: 2, clickCount: 1)
        #expect(release == .endDrag)
        let extra = press.release(at: 3, clickCount: 1)
        #expect(extra == .none)
    }
}
