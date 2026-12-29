/// One room clock, one pointer target. The motion engine still owns positions and collisions.
struct RoomCatLife {
    private var states: [String: CatLife] = [:]

    private var nextLook: Double?

    mutating func animate(_ cats: inout [CatSceneCat], now: Double, baseline: Double, pointer: RoomPoint?,
                          level: (String) -> Int = { _ in 1 }) {
        for id in states.keys where !cats.contains(where: { $0.id == id }) { states[id] = nil }
        let idle = cats.indices.filter { cats[$0].clip == .idle && cats[$0].petFrame == nil }
        let target = pointer.flatMap { p in
            idle.reversed().min { abs(cats[$0].x - p.x) < abs(cats[$1].x - p.x) }
        }
        if nextLook == nil { nextLook = now + 12 }
        var pair: [Int: Double] = [:]
        if let start = nextLook, now >= start {
            if now > start + 1.7 { nextLook = now + 24 }
            else if pointer == nil {
                let ordered = idle.sorted { cats[$0].x < cats[$1].x }
                if let (left, right) = zip(ordered, ordered.dropFirst()).first(where: { cats[$1].x - cats[$0].x < 170 }) {
                    pair = [left: 1, right: -1]
                }
            }
        }
        let walkers = cats.filter { $0.petFrame == nil && ($0.clip == .walkLeft || $0.clip == .walkRight) }
        for i in cats.indices {
            cats[i].idlePose = nil
            let cat = cats[i]
            guard cat.clip == .idle, cat.petFrame == nil else {
                states[cat.id]?.interrupt()
                continue
            }
            if states[cat.id] == nil { states[cat.id] = CatLife(id: cat.id, coat: cat.coat) }
            let local = i == target ? pointer.map { RoomPoint(x: $0.x - cat.x, y: $0.y - baseline + 46) } : nil
            let passing = walkers.min { abs($0.x - cat.x) < abs($1.x - cat.x) }.flatMap { walker -> Double? in
                let dx = walker.x - cat.x
                guard abs(dx) <= 160 else { return nil }
                return max(-1, min(1, dx / 110))
            }
            cats[i].idlePose = states[cat.id]?.step(now: now, pointer: local, bond: level(cat.id),
                                                    neighbor: passing ?? pair[i], walkDirection: cat.lookAhead)
            if cat.heartProgress != nil { cats[i].idlePose?.greetingHeart = nil }
        }
    }
}
