import Foundation

/// Transient offsets in the original 96-point frame. The default draws the exact idle sprite.
struct IdlePose: Equatable, Sendable {
    var breath = 0.0
    var drop = 0.0
    var tilt = 0.0
    var lean = 0.0
    var tail = 0.0
    var eyes = Eyes()
    var greetingHeart: Double?

    struct Eyes: Hashable, Sendable {
        var x = 0
        var y = 0
        var lid = 0
        var leftEar = 0
        var rightEar = 0
    }
}

/// One per visible cat per surface. Never changes the saved household, rewards or session state.
final class CatLife {
    enum Cue { case working, approval, error }
    private var cue: Cue?
    private var cueAt = 0.0
    private(set) var isBusy = false
    private var needsFastFrames = false

    /// A steady gaze still blocks grooming, but needs only the breathing cadence.
    func desktopFPS(base: Double) -> Double {
        if needsFastFrames || cue != nil || nextBlink - elapsed < 0.2 { return base * 2 }
        if elapsed - tailAt < 1.6 || elapsed - curiousAt < 2.75 { return base }
        return max(5, base / 2)
    }

    private var last: Double?
    private var elapsed = 0.0
    private var gaze = RoomPoint(x: 0, y: 0)
    private var head = RoomPoint(x: 0, y: 0)
    private var lastPointer: RoomPoint?
    private var attentionUntil = 0.0
    var canAutoGroom: Bool { !isBusy && elapsed >= attentionUntil + 5 }
    private var closeSince: Double?
    private var curiousAt = -100.0
    private var turnSide = 1.0
    private var slowBlinkAt = -100.0
    private var greetingsUntilHeart = Int.random(in: 1...3)
    private var greetingHeartAt: Double?
    private var earStrength = 1.0
    private var earSide = 0
    private var earAt = -100.0
    private var tailAt = -100.0
    private var nextBlink: Double
    private var nextTail: Double
    private var nextEar: Double
    private var nextTilt: Double
    private var nextNap: Double
    private let phase: Double
    private var seed: UInt64

    init(id: String, coat: String = "black") {
        seed = (coat + id).utf8.reduce(17) { $0 &* 31 &+ UInt64($1) }
        phase = Double(seed % 29) / 10
        nextBlink = 2 + phase
        nextTail = 3 + phase * 2
        nextEar = 9 + phase * 4
        nextTilt = 13 + phase * 3
        nextNap = 35 + phase * 6
    }

    private func delay(_ range: ClosedRange<Double>) -> Double {
        seed = seed &* 6364136223846793005 &+ 1
        return range.lowerBound + (range.upperBound - range.lowerBound) * Double(seed >> 32) / Double(UInt32.max)
    }

    /// A full-body clip replaces the pose. Keep idle schedules and cooldowns across the interruption.
    func interrupt() {
        guard last != nil else { return }
        last = nil
        isBusy = false
        needsFastFrames = false
        lastPointer = nil
        closeSince = nil
        attentionUntil = elapsed
        gaze = RoomPoint(x: 0, y: 0)
        head = gaze
        cue = nil
        earAt = min(earAt, elapsed - 0.5)
        tailAt = min(tailAt, elapsed - 1.6)
        curiousAt = min(curiousAt, elapsed - 2.8)
        slowBlinkAt = min(slowBlinkAt, elapsed - 1.3)
        greetingHeartAt = nil
        if nextBlink <= elapsed { nextBlink = elapsed + 3 }
        if nextTilt <= elapsed { nextTilt = elapsed + 18 }
        if nextNap <= elapsed { nextNap = elapsed + 35 }
    }

    func react(to event: Cue) {
        greetingHeartAt = nil
        cue = event
        cueAt = elapsed
        nextNap = max(nextNap, elapsed + 25)
        nextTilt = max(nextTilt, elapsed + 8)
        isBusy = true
    }

    // Times in seconds. Cooldowns run across visits so a pass over the cat cannot spam reactions.
    private struct Attention {
        let hold, ear, wagInterval, tiltDelay, tiltInterval, blinkDelay, blinkInterval: Double

        static func forLevel(_ level: Int) -> Self {
            switch level {
            case ...20: return Self(hold: 3, ear: 0.5, wagInterval: 12, tiltDelay: .infinity, tiltInterval: .infinity, blinkDelay: .infinity, blinkInterval: .infinity)
            case ...50: return Self(hold: 4, ear: 0.75, wagInterval: 8, tiltDelay: .infinity, tiltInterval: .infinity, blinkDelay: 2.4, blinkInterval: 40)
            case ...80: return Self(hold: 5, ear: 1, wagInterval: 5, tiltDelay: 0.6, tiltInterval: 14, blinkDelay: 2, blinkInterval: 24)
            default: return Self(hold: 6, ear: 1, wagInterval: 3, tiltDelay: 0.35, tiltInterval: 9, blinkDelay: 1.05, blinkInterval: 14)
            }
        }
    }

    private func respond(to pointer: RoomPoint?, at t: Double, attention: Attention, bond: Int) {
        guard let p = pointer, hypot(p.x, p.y) <= 65, cue == nil else {
            closeSince = nil
            return
        }
        let start = closeSince ?? t
        closeSince = start
        if t - start >= attention.tiltDelay && t - curiousAt >= attention.tiltInterval && t - slowBlinkAt > 1.5 {
            curiousAt = t
            turnSide = p.x < 0 ? -1 : 1
        }
        let due = max(start + attention.blinkDelay, slowBlinkAt + attention.blinkInterval)
        // Don't double-blink immediately before a slow blink.
        if nextBlink >= t && nextBlink < due && due - nextBlink < 1 { nextBlink = due + 1.5 }
        if t >= due && t - curiousAt > 0.6 && nextBlink >= t {
            slowBlinkAt = t
            // Count slow greetings, never frames. This cosmetic heart grants no pet credit.
            if bond > 80 {
                greetingsUntilHeart -= 1
                if greetingsUntilHeart == 0 {
                    greetingHeartAt = t + 0.33
                    greetingsUntilHeart = 3
                }
            }
            nextBlink = max(nextBlink, t + 3)
        }
    }

    /// Pointer relative to the sprite center, in sprite points, positive y down.
    func step(now: Double, pointer: RoomPoint?, bond: Int = 1, neighbor: Double? = nil,
              walkDirection: Double? = nil) -> IdlePose {
        let dt = min(0.25, max(0, now - (last ?? now)))
        last = now
        elapsed += dt
        let t = elapsed
        let attention = Attention.forLevel(bond)
        let nearby = pointer.flatMap { hypot($0.x, $0.y) <= 105 ? $0 : nil }
        let moved = nearby.map { p in lastPointer.map { hypot(p.x - $0.x, p.y - $0.y) >= 1 } ?? true } ?? false
        if let p = nearby, moved {
            attentionUntil = t + attention.hold
            nextNap = max(nextNap, t + 25)
            if t - earAt > 0.55 && (lastPointer == nil || p.x * Double(earSide) < -18) {
                earStrength = attention.ear
                earAt = t
                earSide = p.x < 0 ? -1 : 1
            }
            let byTail = p.x > 16 && p.y > 6
            if (byTail || (bond > 50 && hypot(p.x, p.y) <= 65)) && t - tailAt >= attention.wagInterval {
                tailAt = t
            }
            lastPointer = p
        } else if nearby == nil { lastPointer = nil }
        let age = t - cueAt
        if age > 1.5 { cue = nil }
        // Keep the departure glance visible without waking a cat just for a passing neighbor.
        if walkDirection != nil {
            if nextNap < t + 0.5 { nextNap = t + 35 }
            if nextBlink < t + 0.5 { nextBlink = t + 2 }
        }
        let social = (walkDirection ?? neighbor).flatMap { direction -> RoomPoint? in
            guard t < nextNap, cue == nil else { return nil }
            return RoomPoint(x: direction * 32, y: 0)
        }
        let watching = t < attentionUntil ? nearby : nil
        respond(to: watching, at: t, attention: attention, bond: bond)
        var heart: Double?
        if let start = greetingHeartAt {
            let progress = (t - start) / 0.94
            if progress >= 1 || (progress < 0 && closeSince == nil) {
                greetingHeartAt = nil
            } else if progress >= 0 {
                heart = progress
            }
        }
        let target = watching ?? social
        let distance = target.map { hypot($0.x, $0.y) } ?? 0
        let weight = (1 - Self.ease((distance - 65) / 40)) / max(43, distance)
        let x = (target?.x ?? 0) * weight, y = (target?.y ?? 0) * weight
        let fast = 1 - exp(-dt * 19), slow = 1 - exp(-dt * 7)
        gaze.x += (x - gaze.x) * fast
        gaze.y += (y - gaze.y) * fast
        head.x += (x - head.x) * slow
        head.y += (y - head.y) * slow

        if t > nextTail {
            if nearby == nil && t - tailAt > 2 { tailAt = t }
            nextTail = t + delay(5...15)
        }
        if t > nextEar {
            if target == nil {
                earAt = t
                earStrength = 1
                earSide = earSide > 0 ? -1 : 1
            }
            nextEar = t + delay(10...30)
        }
        if t > nextBlink + 0.3 { nextBlink = t + delay(3...8) }
        if t > nextTilt + 3.6 || (t >= nextTilt && target != nil) { nextTilt = t + delay(18...40) }
        if t > nextNap + 5.6 { nextNap = t + delay(35...85) }
        let nap = t - nextNap
        let nod = Self.curve(nap, Self.nod)
        let affection = Self.curve(t - slowBlinkAt, Self.slowBlink)
        let lid = max(affection, Self.curve(nap, Self.sleep), Self.curve(t - nextBlink, Self.blink))
        let tilt = nap >= 0 ? 0 : Self.curve(t - nextTilt, Self.tilt)
        let breath = (1 - cos((t + phase) * 2 * .pi / 3.2)) / 2
        let twitch = Self.curve(t - earAt, Self.twitch) * earStrength
        let signal = Self.curve(age, Self.signal)
        let fold = (nap >= 0 ? lid * 2 : 0) + (cue == .error ? 3 * signal : cue == .working ? -signal : 0)
        let turn = cue == .approval && target == nil ? 9 * signal : 0
        let greeting = Self.curve(t - curiousAt, Self.curiousTilt)
        let secondWag = bond > 80 ? 0.8 * Self.curve(t - curiousAt - 1.15, Self.wag) : 0
        let curiosity = turnSide * greeting * (bond > 80 ? 6.5 : 4)
        let animating = heart != nil || curiosity != 0 || cue != nil || nap >= 0 || tilt != 0 || lid > 0 || twitch != 0
        isBusy = animating || target != nil
        needsFastFrames = animating || moved || abs(x - head.x) > 0.01 || abs(y - head.y) > 0.01
        return IdlePose(breath: breath, drop: nod + 1.6 * head.y - 1.3 * breath + affection * 3,
                        tilt: tilt + turn + curiosity + nod * 0.83 + head.x * (bond <= 20 ? 2 : 5.5),
                        lean: head.x * 2.5 + turnSide * greeting * 2,
                        tail: Self.curve(t - tailAt, Self.wag) + secondWag,
                        eyes: .init(x: Int((gaze.x * 3).rounded()), y: Int(gaze.y.rounded()),
                                    lid: Int((lid * 6).rounded()),
                                    leftEar: Int((fold + (earSide < 0 ? twitch : 0)).rounded()),
                                    rightEar: Int((fold + (earSide > 0 ? twitch : 0)).rounded())),
                        greetingHeart: heart)
    }

    private static func ease(_ t: Double) -> Double { (1 - cos(.pi * min(1, max(0, t)))) / 2 }
    private static func curve(_ time: Double, _ keys: [(Double, Double)]) -> Double {
        guard time >= 0, let i = keys.firstIndex(where: { time < $0.0 }), i > 0 else { return 0 }
        let (a, x) = keys[i - 1], (b, y) = keys[i]
        return x + (y - x) * ease((time - a) / (b - a))
    }
    private static let signal = [(0.0,0.0), (0.28,1), (0.95,1), (1.5,0)]
    private static let slowBlink = [(0.0,0.0), (0.44,1), (0.72,1), (1.26,0)]
    private static let curiousTilt = [(0.0,0.0), (0.45,1), (1.5,0.85), (2.2,0)]
    private static let blink = [(0.0,0.0), (0.08,1), (0.18,1), (0.29,0)]
    private static let twitch = [(0.0,0.0), (0.12,4), (0.26,-1), (0.45,0)]
    private static let wag = [(0.0,0.0), (0.44,6), (0.6,5.5), (1.13,-1.6), (1.6,0)]
    private static let tilt = [(0.0,0.0), (0.45,11), (0.64,9), (1.43,9), (1.8,0), (2.13,-9), (3.03,-8), (3.55,0)]
    private static let nod = [(0.0,0.0), (0.85,1), (1.6,5.3), (1.94,5.5), (2.23,-0.9), (2.52,0.2),
                              (3.1,1), (4.05,6.4), (4.65,6), (5.06,-1.1), (5.58,0)]
    private static let sleep = [(0.0,0.0), (0.72,0.48), (1.35,1), (2.02,1), (2.28,0.14), (2.7,0.24),
                                (3.46,0.82), (3.8,1), (4.78,1), (5.14,0)]
}
