import Foundation

/// Transient offsets in the original 96-point frame. The default draws the exact idle sprite.
struct IdlePose: Equatable, Sendable {
    var breath = 0.0
    var drop = 0.0
    var tilt = 0.0
    var lean = 0.0
    var tail = 0.0
    var eyes = Eyes()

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
    private var last: Double?
    private var elapsed = 0.0
    private var gaze = RoomPoint(x: 0, y: 0)
    private var head = RoomPoint(x: 0, y: 0)
    private var lastPointer: RoomPoint?
    private var attentionUntil = 0.0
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

    func react(to event: Cue) {
        cue = event
        cueAt = elapsed
        nextNap = max(nextNap, elapsed + 25)
        nextTilt = max(nextTilt, elapsed + 8)
        isBusy = true
    }

    /// Pointer relative to the sprite center, in sprite points, positive y down.
    func step(now: Double, pointer: RoomPoint?, bond: Int = 1, neighbor: Double? = nil) -> IdlePose {
        let dt = min(0.25, max(0, now - (last ?? now)))
        last = now
        elapsed += dt
        let t = elapsed
        let nearby = pointer.flatMap { hypot($0.x, $0.y) <= 105 ? $0 : nil }
        let moved = nearby.map { p in lastPointer.map { hypot(p.x - $0.x, p.y - $0.y) >= 1 } ?? true } ?? false
        if let p = nearby, moved {
            attentionUntil = t + 3 + min(2, Double(bond - 1) / 40)
            nextNap = max(nextNap, t + 25)
            if lastPointer == nil || (p.x * Double(earSide) < -18 && t - earAt > 0.55) {
                earAt = t
                earSide = p.x < 0 ? -1 : 1
            }
            if p.x > 16 && p.y > 6 && t - tailAt > 2 { tailAt = t }
            lastPointer = p
        } else if nearby == nil { lastPointer = nil }
        let age = t - cueAt
        if age > 1.5 { cue = nil }
        let social = neighbor.flatMap { direction -> RoomPoint? in
            guard t < nextNap, cue == nil else { return nil }
            return RoomPoint(x: direction * 32, y: 0)
        }
        let target = t < attentionUntil ? nearby : social
        let distance = target.map { hypot($0.x, $0.y) } ?? 0
        let weight = (1 - Self.ease((distance - 65) / 40)) / max(43, distance)
        let x = (target?.x ?? 0) * weight, y = (target?.y ?? 0) * weight
        let fast = 1 - exp(-dt * 19), slow = 1 - exp(-dt * 7)
        gaze.x += (x - gaze.x) * fast
        gaze.y += (y - gaze.y) * fast
        head.x += (x - head.x) * slow
        head.y += (y - head.y) * slow

        if t > nextTail {
            if t - tailAt > 2 { tailAt = t }
            nextTail = t + delay(5...15)
        }
        if t > nextEar {
            if target == nil {
                earAt = t
                earSide = earSide > 0 ? -1 : 1
            }
            nextEar = t + delay(10...30)
        }
        if t > nextBlink + 0.3 { nextBlink = t + delay(3...8) }
        if t > nextTilt + 3.6 || (t >= nextTilt && target != nil) { nextTilt = t + delay(18...40) }
        if t > nextNap + 5.6 { nextNap = t + delay(35...85) }
        let nap = t - nextNap
        let nod = Self.curve(nap, Self.nod)
        let lid = max(Self.curve(nap, Self.sleep), Self.curve(t - nextBlink, Self.blink))
        let tilt = nap >= 0 ? 0 : Self.curve(t - nextTilt, Self.tilt)
        let breath = (1 - cos((t + phase) * 2 * .pi / 3.2)) / 2
        let twitch = Self.curve(t - earAt, Self.twitch)
        let signal = Self.curve(age, Self.signal)
        let fold = (nap >= 0 ? lid * 2 : 0) + (cue == .error ? 3 * signal : cue == .working ? -signal : 0)
        let turn = cue == .approval && target == nil ? 9 * signal : 0
        isBusy = cue != nil || target != nil || nap >= 0 || tilt != 0 || lid > 0 || twitch != 0
        return IdlePose(breath: breath, drop: nod + 1.6 * head.y - 1.3 * breath,
                        tilt: tilt + turn + nod * 0.83 + head.x * 5.5, lean: head.x * 2.5,
                        tail: Self.curve(t - tailAt, Self.wag),
                        eyes: .init(x: Int((gaze.x * 3).rounded()), y: Int(gaze.y.rounded()),
                                    lid: Int((lid * 6).rounded()),
                                    leftEar: Int((fold + (earSide < 0 ? twitch : 0)).rounded()),
                                    rightEar: Int((fold + (earSide > 0 ? twitch : 0)).rounded())))
    }

    private static func ease(_ t: Double) -> Double { (1 - cos(.pi * min(1, max(0, t)))) / 2 }
    private static func curve(_ time: Double, _ keys: [(Double, Double)]) -> Double {
        guard time >= 0, let i = keys.firstIndex(where: { time < $0.0 }), i > 0 else { return 0 }
        let (a, x) = keys[i - 1], (b, y) = keys[i]
        return x + (y - x) * ease((time - a) / (b - a))
    }
    private static let signal = [(0.0,0.0), (0.28,1), (0.95,1), (1.5,0)]
    private static let blink = [(0.0,0.0), (0.08,1), (0.18,1), (0.29,0)]
    private static let twitch = [(0.0,0.0), (0.12,4), (0.26,-1), (0.45,0)]
    private static let wag = [(0.0,0.0), (0.44,6), (0.6,5.5), (1.13,-1.6), (1.6,0)]
    private static let tilt = [(0.0,0.0), (0.45,11), (0.64,9), (1.43,9), (1.8,0), (2.13,-9), (3.03,-8), (3.55,0)]
    private static let nod = [(0.0,0.0), (0.85,1), (1.6,5.3), (1.94,5.5), (2.23,-0.9), (2.52,0.2),
                              (3.1,1), (4.05,6.4), (4.65,6), (5.06,-1.1), (5.58,0)]
    private static let sleep = [(0.0,0.0), (0.72,0.48), (1.35,1), (2.02,1), (2.28,0.14), (2.7,0.24),
                                (3.46,0.82), (3.8,1), (4.78,1), (5.14,0)]
}

/// A single pass is a look. Travel that doubles back over the cat is a stroke.
struct CatStroke {
    private var origin: CGPoint?
    private var previous: CGPoint?
    private var distance = 0.0

    private var lastMove = 0.0

    mutating func moved(to point: CGPoint, now: Double) -> Bool {
        if now - lastMove > 0.5 { self = CatStroke() }
        lastMove = now
        defer { previous = point }
        guard let start = origin, let last = previous else {
            origin = point
            return false
        }
        distance += hypot(point.x - last.x, point.y - last.y)
        return distance > 40 && distance - hypot(point.x - start.x, point.y - start.y) > 10
    }
}
