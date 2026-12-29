import Foundation
import ImageIO
import Testing
@testable import TokenCatsCore

struct CatLifeTests {
    @Test func gazeLeadsHeadThenRelaxes() {
        let life = CatLife(id: "black-1")
        _ = life.step(now: 0, pointer: nil)
        let p = RoomPoint(x: -54, y: 0)
        _ = life.step(now: 0.01, pointer: p)
        let pose = life.step(now: 0.08, pointer: p)
        #expect(pose.eyes.x < 0 && pose.eyes.leftEar > 0)
        #expect(Double(-pose.eyes.x) / 3 > -pose.lean / 2.5)
        for i in 1...48 { _ = life.step(now: Double(i)/10, pointer: p) }
        let rest = life.step(now: 5, pointer: p)
        #expect(rest.eyes.x == 0 && abs(rest.lean) < 0.01)
    }

    @Test func idleCatBlinksTiltsAndWakes() {
        let life = CatLife(id: "black-1")
        let poses = (0...800).map { life.step(now: Double($0)/12, pointer: nil) }
        #expect(poses.contains { $0.eyes.lid == 6 && $0.drop < 1 })
        #expect(poses.contains { $0.tilt > 8 })
        #expect(poses.contains { $0.tail > 4 })
        #expect(poses.contains { $0.drop > 4 && $0.eyes.lid == 6 })
    }
}

@Test func onlyNearestRoomCatFollowsAndFullBodyPosesWin() {
    var life = RoomCatLife()
    func resident(_ x: Double, clip: CatClip = .idle, pet: Int? = nil) -> CatSceneCat {
        CatSceneCat(id: "cat-\(x)", coat: "black", x: x, yOffset: 0, clip: clip, clipIndex: 0,
                    petFrame: pet, heartProgress: nil, heartSide: .left)
    }
    var cats = [resident(90), resident(202), resident(390, clip: .walkLeft), resident(500, pet: 0)]
    for i in 0...5 {
        life.animate(&cats, now: Double(i)/12, baseline: 172, pointer: RoomPoint(x: 138, y: 126))
    }
    #expect(cats[0].idlePose?.eyes.x == 3)
    #expect(cats[1].idlePose?.eyes.x == 0)
    #expect(cats[0].idlePose?.breath != cats[1].idlePose?.breath)
    #expect(cats[2].idlePose == nil && cats[3].idlePose == nil)
    for i in 6...150 {
        life.animate(&cats, now: Double(i)/12, baseline: 172, pointer: nil)
    }
    #expect(cats[0].idlePose?.eyes.x == 2)
    #expect(cats[1].idlePose?.eyes.x == -2)
}

@Test func livingArtPreservesNeutralPoseAndPlantedFeet() throws {
    let dir = resourcesURL.appendingPathComponent("CatArt")
    let catalog = try JSONDecoder().decode(CatAssetCatalog.self,
        from: Data(contentsOf: dir.appendingPathComponent("cat-assets.json")))
    #expect(CatIdleArt.Layout.forCoat("unknown") == nil)
    for (coat, asset) in catalog.cats {
        let source = try #require(CGImageSourceCreateWithURL(dir.appendingPathComponent(asset.sheet) as CFURL, nil))
        let sheet = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        func frame(_ clip: String, _ index: Int) throws -> CGImage {
            let frames = try #require(asset.clips[clip])
            return try #require(sheet.cropping(to: CGRect(x: 96 * frames[index], y: 0, width: 96, height: 96)))
        }
        let idle = try frame("idle", 0)
        let groom = try frame("groom", CatIdleArt.Layout.blinkFrame(coat))
        let art = try #require(CatIdleArt(coat: coat, idle: idle, groom: groom))
        let original = try #require(CatIdleArt.pixels(idle))
        func rendered(_ pose: IdlePose) throws -> [UInt32] {
            let ctx = try #require(CGContext(data: nil, width: 96, height: 96, bitsPerComponent: 8,
                bytesPerRow: 384, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            ctx.translateBy(x: 0, y: 96)
            ctx.scaleBy(x: 1, y: -1)
            art.draw(pose, in: ctx, rect: CGRect(x: 0, y: 0, width: 96, height: 96))
            let image = try #require(ctx.makeImage())
            return try #require(CatIdleArt.pixels(image))
        }
        let neutral = try rendered(IdlePose())
        #expect(neutral.elementsEqual(original), "Neutral pose for \(coat)")
        let layout = try #require(CatIdleArt.Layout.forCoat(coat))
        // Each vacated pupil edge must match its own iris row, including during diagonal looks.
        let edges: [String: (row: Int, left: Int, leftIris: Int, right: Int, rightIris: Int)] = [
            "cheese": (46, 32, 25, 48, 55), "foxfire": (44, 38, 32, 54, 60),
            "norwegian": (42, 31, 25, 47, 52), "siamese": (45, 34, 27, 48, 54),
            "split": (42, 32, 24, 48, 56), "tuxedo": (43, 32, 25, 49, 56)
        ]
        if let edge = edges[coat] {
            let row = 96 * edge.row
            for y in -1...1 {
                let left = try rendered(IdlePose(eyes: .init(x: -3, y: y)))
                let right = try rendered(IdlePose(eyes: .init(x: 3, y: y)))
                #expect(left[row+edge.left] == original[row+edge.leftIris], "Left gaze for \(coat)")
                #expect(right[row+edge.right] == original[row+edge.rightIris], "Right gaze for \(coat)")
            }
        }
        let tip = layout.tailTop * 96
        let base = layout.tailRoot * 96
        let wag = try rendered(IdlePose(tail: 6))
        let initialEdge = try #require((tip..<(tip+96)).last { original[$0] != 0 })
        let peakEdge = try #require((tip..<(tip+96)).last { wag[$0] != 0 })
        #expect((5...8).contains(peakEdge - initialEdge), "Tail travel for \(coat)")
        #expect(wag[base...].elementsEqual(original[base...]), "Anchored tail for \(coat)")
        #expect(stride(from: tip+95, to: base, by: 96).allSatisfy { wag[$0] == 0 }, "Tail clearance for \(coat)")
        // Ear twitches must not cut through the forehead, even between the two ears.
        for ear in [-1, 2, 4] {
            let ears = try rendered(IdlePose(eyes: .init(leftEar: ear, rightEar: ear)))
            let forehead = 18*96..<30*96
            #expect(ears[forehead].elementsEqual(original[forehead]), "Forehead for \(coat)")
        }
        let closed = try rendered(IdlePose(eyes: .init(lid: 6)))
        for x in [-3, 3] {
            let turned = try rendered(IdlePose(eyes: .init(x: x, y: 1, lid: 6)))
            #expect(turned.elementsEqual(closed), "Closed eyes must hide gaze for \(coat)")
        }
        if coat == "panda" {
            for lid in 1...6 {
                let blink = try rendered(IdlePose(eyes: .init(lid: lid)))
                for x in [31, 53] {
                    let green = (blink[38*96+x] >> 8) & 255
                    #expect(green < 100, "The panda's dark patch must remain above the eyelid")
                }
            }
        }
        switch coat {
        case "norwegian":
            let look = try rendered(IdlePose(eyes: .init(x: -3)))
            #expect(look[40*96+27] == original[40*96+29], "No light notch inside the moving pupil")
            #expect(look[42*96+28] == original[42*96+25], "The eye rim must stay behind")
        case "split":
            #expect((closed[34*96+52] & 255) > 120, "No stray lid across the orange fur")
            #expect((closed[38*96+25] & 255) < 60, "Black patch stays above the left eye")
        case "white":
            #expect((closed[43*96+60] & 255) > 240, "No gray rim outside the right lid")
        case "tabby":
            #expect((closed[44*96+61] & 255) > 100, "No vertical line at the outer corner")
        case "cheese":
            #expect(closed[50*96+34] == original[50*96+34], "Preserve pale muzzle")
            #expect((closed[50*96+27] >> 16) & 255 > 100, "Cheek stays lighter than forehead")
        case "dragon-li":
            for lid in 1...6 {
                let blink = try rendered(IdlePose(eyes: .init(lid: lid)))
                for (x, y) in [(31, 36), (34, 37), (36, 40), (37, 43), (45, 43), (46, 40), (47, 38), (50, 36)] {
                    #expect(blink[y*96+x] == original[y*96+x], "Preserve Li Hua markings at \(x),\(y)")
                }
            }
            for y in 36...49 {
                for x in 21...37 {
                    let color = closed[y*96+x]
                    #expect((color >> 8) & 255 <= (color & 255) + 8, "No green iris under the lid")
                }
            }
        default: break
        }
        let chin = layout.chin * 96
        for tilt in [-9.0, 0, 11] {
            let raised = try rendered(IdlePose(breath: 1, drop: -2.9, tilt: tilt))
            for direction in [-1, 1] {
                var x = layout.center
                while (0..<96).contains(x) && original[chin+x] != 0 {
                    let seam = chin + x - 96
                    if original[seam] != 0 {
                        #expect(raised[seam] != 0, "Neck gap for \(coat) at x=\(x), tilt=\(tilt)")
                    }
                    x += direction
                }
            }
        }
        for lid in [0, 3, 6] {
            let pose = IdlePose(breath: 1, drop: -1, tilt: 9, tail: 6, eyes: .init(x: -3, y: 1, lid: lid))
            let pixels = try rendered(pose)
            #expect(pixels.suffix(96 * 12).elementsEqual(original.suffix(96 * 12)), "Feet for \(coat)")
            #expect(!pixels.elementsEqual(original))
        }
    }
}

@Test func desktopSignalsExpireAndBondExtendsAttention() {
    let life = CatLife(id: "resident")
    _ = life.step(now: 0, pointer: nil)
    life.react(to: .working)
    #expect(life.step(now: 0.25, pointer: nil).eyes.leftEar < 0)
    life.react(to: .approval)
    #expect(life.step(now: 0.5, pointer: nil).tilt > 8)
    life.react(to: .error)
    #expect(life.step(now: 0.75, pointer: nil).eyes.rightEar > 1)
    for i in 4...11 { _ = life.step(now: Double(i)/4, pointer: nil) }
    #expect(life.step(now: 3, pointer: nil).eyes.rightEar == 0)
    func gaze(_ bond: Int) -> Int {
        let cat = CatLife(id: "kitten")
        let p = RoomPoint(x: 55, y: 0)
        for i in 0...40 { _ = cat.step(now: Double(i)/10, pointer: p, bond: bond) }
        return cat.step(now: 4.1, pointer: p, bond: bond).eyes.x
    }
    #expect(gaze(1) == 0 && gaze(99) == 3)
}

@Test func bondTiersChangeAttentionWithoutChangingPupilTracking() {
    let pointer = RoomPoint(x: -48, y: 0)
    for (level, seconds, ear) in [(1,3,2), (20,3,2), (21,4,3), (50,4,3), (51,5,4), (80,5,4), (81,6,4), (99,6,4)] {
        let cat = CatLife(id: "resident")
        let frames = (0...160).map { cat.step(now: Double($0)/25, pointer: pointer, bond: level) }
        #expect(frames[3].eyes.leftEar == ear)
        #expect((frames[10].tail > 4) == (level > 50))
        #expect(frames[seconds*25-1].eyes.x == -3)
        #expect(frames[seconds*25+6].eyes.x == 0)
        #expect((frames.contains { $0.tilt < -8 }) == (level > 50))
        #expect((frames[25].lean < -3) == (level > 50))
        #expect((frames[55].tail > 3) == (level > 80))
        #expect((frames[40].eyes.lid == 6) == (level > 80))
        let closed = frames.filter { $0.eyes.lid == 6 }.count
        #expect((closed >= 8) == (level > 20), "Slow blink at level \(level)")
    }
}

@Test func passingPointerDoesNotQueueAffectionOrChangeIdleBehavior() {
    let low = CatLife(id: "same")
    let high = CatLife(id: "same")
    for i in 0...120 {
        let now = Double(i)/24
        let pointer = i < 5 ? RoomPoint(x: 32, y: 0) : nil
        let a = low.step(now: now, pointer: pointer, bond: 1)
        let b = high.step(now: now, pointer: pointer, bond: 99)
        #expect(a.eyes.lid == b.eyes.lid)
        #expect(abs(a.tilt) <= 2 && abs(b.tilt) <= 5.5)
        #expect(a.eyes.x == b.eyes.x && a.eyes.y == b.eyes.y)
    }
}

@Test func roomGreetingStopsForWalkingGroomingAndPetting() throws {
    for (clip, pet) in [(CatClip.walkLeft, nil), (.walkRight, nil), (.groom, nil), (.idle, 0)] {
        var life = RoomCatLife()
        func resident(_ action: CatClip = .idle, _ frame: Int? = nil) -> CatSceneCat {
            CatSceneCat(id: "resident", coat: "black", x: 100, yOffset: 0, clip: action, clipIndex: 0,
                        petFrame: frame, heartProgress: nil, heartSide: .left)
        }
        var cats = [resident()]
        for frame in 0...20 {
            life.animate(&cats, now: Double(frame)/12, baseline: 172, pointer: RoomPoint(x: 138, y: 109),
                         level: { _ in 99 })
        }
        let greeting = try #require(cats[0].idlePose)
        #expect(greeting.eyes.lid == 6 && greeting.tilt > 8)
        cats = [resident(clip, pet)]
        life.animate(&cats, now: 1.8, baseline: 172, pointer: nil)
        #expect(cats[0].idlePose == nil)
        cats = [resident()]
        life.animate(&cats, now: 3, baseline: 172, pointer: nil)
        let rest = try #require(cats[0].idlePose)
        #expect(rest.eyes == IdlePose.Eyes() && rest.lean == 0 && rest.tilt == 0 && rest.tail == 0)
    }
}

@Test func automaticGroomingWaitsAfterPointerAttention() {
    let cat = CatLife(id: "resident")
    let point = RoomPoint(x: 40, y: -15)
    for frame in 0..<110 {
        _ = cat.step(now: Double(frame)/10, pointer: frame < 62 ? point : nil, bond: 99)
        #expect(!cat.canAutoGroom)
    }
    let ready = (110...125).contains { frame in
        _ = cat.step(now: Double(frame)/10, pointer: nil, bond: 99)
        return cat.canAutoGroom
    }
    #expect(ready)
    _ = cat.step(now: 12.6, pointer: point, bond: 99)
    #expect(!cat.canAutoGroom)
}

@Test func desktopSlowsAfterSettlingAndWakesForMovementOrNews() {
    let life = CatLife(id: "desktop")
    let p = RoomPoint(x: 40, y: 0)
    _ = life.step(now: 0, pointer: nil)
    #expect(life.desktopFPS(base: 12) == 6)
    _ = life.step(now: 0.1, pointer: p)
    #expect(life.desktopFPS(base: 12) == 24)
    for i in 2...13 { _ = life.step(now: Double(i)/10, pointer: p) }
    #expect(life.isBusy && life.desktopFPS(base: 12) == 6)
    _ = life.step(now: 1.4, pointer: nil)
    #expect(life.desktopFPS(base: 12) == 24)
    life.interrupt()
    #expect(!life.isBusy && life.desktopFPS(base: 8) == 5)
    life.react(to: .working)
    #expect(life.desktopFPS(base: 8) == 16)
}

@Test func passingCatDrawsGazeAcrossTheRoomWithoutOverridingPointer() throws {
    var life = RoomCatLife()
    func cat(_ id: String, x: Double, clip: CatClip = .idle) -> CatSceneCat {
        CatSceneCat(id: id, coat: "black", x: x, yOffset: 0, clip: clip, clipIndex: 0,
                    petFrame: nil, heartProgress: nil, heartSide: .left)
    }
    var eyes = [Int]()
    for frame in 0...80 {
        var cats = [cat("watcher", x: 280), cat("walker", x: 100 + Double(frame)*5, clip: .walkRight)]
        let pointer = (54...60).contains(frame) ? RoomPoint(x: 230, y: 126) : nil
        life.animate(&cats, now: Double(frame)/12, baseline: 172, pointer: pointer)
        eyes.append(try #require(cats[0].idlePose?.eyes.x))
        #expect(cats[1].idlePose == nil)
    }
    #expect(eyes[0] == 0 && eyes[12] < 0 && eyes[36] == 0 && eyes[52] > 0)
    #expect(eyes[59] == -3 && eyes[65] > 0 && eyes[80] == 0)
}

@Test(arguments: [8, 12])
func catsLookTowardTheirActualDestinationWithoutChangingTheWalk(fps: Int) throws {
    var home = CatHousehold(residents: [])
    for coat in ["black", "panda", "cream", "cheese"] { home.adopt(coat: coat) }
    var room = CatRoom(household: home), reference = room
    var life = RoomCatLife()
    var prior = [CatSceneCat]()
    var directions = Set<Int>()
    var sawSwap = false
    let dt = 1 / Double(fps)
    for frame in 0..<(120 * fps) {
        let t = Double(frame)*dt
        var cats = room.step(dt: dt, now: t, width: 616, anticipate: true)
        let normal = reference.step(dt: dt, now: t, width: 616)
        for i in cats.indices {
            var plain = cats[i]
            plain.lookAhead = nil
            #expect(plain == normal[i])
        }
        life.animate(&cats, now: t, baseline: 172, pointer: nil)
        if cats.filter({ $0.lookAhead != nil }).count == 2 { sawSwap = true }
        for i in prior.indices where prior[i].clip == .idle && (cats[i].clip == .walkRight || cats[i].clip == .walkLeft) {
            let sign = cats[i].clip == .walkRight ? 1 : -1
            #expect(prior[i].lookAhead == Double(sign))
            let pose = try #require(prior[i].idlePose)
            #expect(pose.eyes.x * sign > 0 && pose.eyes.lid == 0)
            directions.insert(sign)
        }
        prior = cats
    }
    #expect(directions == [-1, 1])
    #expect(sawSwap)
}

@Test(arguments: [1, 21, 80, 81, 99])
func onlyCloseBondsGetOneHeartPerThreeSlowGreetings(level: Int) {
    let life = CatLife(id: "black-1")
    var starts = 0
    var previous: Double?
    for frame in 0..<(6 * 26 * 12) {
        let pointer = frame % (26 * 12) < 60 ? RoomPoint(x: 38, y: -17) : nil
        let pose = life.step(now: Double(frame)/12, pointer: pointer, bond: level)
        if let progress = pose.greetingHeart {
            #expect((0..<1).contains(progress))
            if let previous {
                #expect(progress > previous)
            } else {
                starts += 1
                #expect(pose.eyes.lid >= 5)
            }
        }
        previous = pose.greetingHeart
    }
    #expect(starts == (level > 80 ? 2 : 0))
}

@Test func interruptedGreetingsAndIdleNapsDoNotLeaveHearts() {
    let life = CatLife(id: "cat")
    for tick in 0..<1200 {
        let pointer = tick % 200 < 14 ? RoomPoint(x: 42, y: 1) : nil
        let pose = life.step(now: Double(tick)/12, pointer: pointer, bond: 99)
        if tick % 200 == 13 { life.interrupt() }
        #expect(pose.greetingHeart == nil)
    }
    let resting = (1200...2400).map { life.step(now: Double($0)/12, pointer: nil, bond: 99) }
    #expect(resting.contains { $0.eyes.lid == 6 })
    #expect(resting.allSatisfy { $0.greetingHeart == nil })
}
