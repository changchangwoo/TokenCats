/// One room clock, one pointer target. The motion engine still owns positions and collisions.
struct RoomCatLife {
    private var states: [String: CatLife] = [:]

    mutating func animate(_ cats: inout [CatSceneCat], now: Double, baseline: Double, pointer: RoomPoint?) {
        states = states.filter { id, _ in cats.contains { $0.id == id } }
        let target = pointer.flatMap { p in
            cats.indices.reversed().min { abs(cats[$0].x - p.x) < abs(cats[$1].x - p.x) }
        }
        for i in cats.indices {
            let cat = cats[i]
            guard cat.clip == .idle, cat.petFrame == nil else { continue }
            let state = states[cat.id, default: CatLife(id: cat.id)]
            states[cat.id] = state
            let local = i == target ? pointer.map { RoomPoint(x: $0.x - cat.x, y: $0.y - baseline + 46) } : nil
            cats[i].idlePose = state.step(now: now, pointer: local)
        }
    }
}
