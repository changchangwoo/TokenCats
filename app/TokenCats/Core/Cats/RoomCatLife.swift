/// One room clock, one pointer target. The motion engine still owns positions and collisions.
struct RoomCatLife {
    private var states: [String: CatLife] = [:]

    private var nextLook: Double?

    mutating func animate(_ cats: inout [CatSceneCat], now: Double, baseline: Double, pointer: RoomPoint?,
                          level: (String) -> Int = { _ in 1 }) {
        states = states.filter { id, _ in cats.contains { $0.id == id } }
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
        for i in cats.indices {
            cats[i].idlePose = nil
            let cat = cats[i]
            guard cat.clip == .idle, cat.petFrame == nil else { continue }
            let state = states[cat.id, default: CatLife(id: cat.id, coat: cat.coat)]
            states[cat.id] = state
            let local = i == target ? pointer.map { RoomPoint(x: $0.x - cat.x, y: $0.y - baseline + 46) } : nil
            cats[i].idlePose = state.step(now: now, pointer: local, bond: level(cat.id), neighbor: pair[i])
        }
    }
}
