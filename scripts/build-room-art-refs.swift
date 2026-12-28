// Builds the reference pictures for making room art (docs/design/room-art/) and checks that every room's shipped
// pictures still come from its source in art-src/rooms/.
//
//   swift scripts/build-room-art-refs.swift
//
// Output (docs/design/room-art/):
//   rooms-lineup.png      every background in room-themes.json as the profile card shows it, with the notch's crop
//   style-ref-walls.png   two wall sources, no text: attach to the image generator with a wall prompt
//   style-ref-floors.png  two floor sources, no text: attach with a floor prompt
//   style-ref-props.png   the shipped props at @2x, enlarged 4× on white: attach with a prop prompt
//   layout-wall.png       the part of a 3:1 wall source the app shows (for people; never attach it)
//   layout-floor.png      the same for the floor
//
// It also finds, for each room, the `top` (to 0.01) that reproduces the shipped 1x and @2x pictures from the source
// with the maths of import-room-art.swift, prints the import commands, and exits 1 if a picture cannot be reproduced:
// it was edited by hand, the source changed without a new import, or it was imported with a finer `top`.
// See docs/design/room-art-prompts.md.
import AppKit
import CoreGraphics

let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let out = repo.appendingPathComponent("docs/design/room-art")
let roomArt = repo.appendingPathComponent("app/TokenCats/Resources/RoomArt")
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

/// The sources the wall and floor style sheets are made from: a dark and a lighter room, so the generator takes
/// the style and not one subject.
let styleWalls = ["halloween", "night"], styleFloors = ["halloween", "sakura"]

func load(_ url: URL) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("cannot read \(url.path)") }
    return img
}

// MARK: Rooms

struct Room {
    let id: String
    let name: String
    let wallArt: String
    let floorArt: String
    let floor: UInt32
    let floorEdge: UInt32

    /// `art-src/rooms/<id>/<part>.png` (or .jpg).
    func source(_ part: String) -> URL {
        let dir = repo.appendingPathComponent("art-src/rooms/\(id)")
        for ext in ["png", "jpg", "jpeg"] {
            let url = dir.appendingPathComponent("\(part).\(ext)")
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        fatalError("no \(part) source in \(dir.path)")
    }
}

func hex(_ s: String) -> UInt32 { UInt32(s.dropFirst(), radix: 16)! }

/// English name → Korean name, from the Korean translations; the sheets are labelled in Korean.
let koreanNames = try JSONSerialization.jsonObject(
    with: Data(contentsOf: repo.appendingPathComponent("l10n/ko/store.json"))) as! [String: String]

let manifest = try JSONSerialization.jsonObject(
    with: Data(contentsOf: repo.appendingPathComponent("app/TokenCats/Resources/room-themes.json"))) as! [String: Any]
let rooms: [Room] = (manifest["backgrounds"] as! [[String: Any]]).compactMap { entry in
    guard let art = entry["art"] as? [String: String] else { return nil }
    let colors = entry["colors"] as! [String: String]
    let name = koreanNames[entry["name"] as? String ?? ""] ?? ""
    return Room(id: entry["id"] as! String, name: name, wallArt: art["wall"]!, floorArt: art["floor"]!,
                floor: hex(colors["floor"]!), floorEdge: hex(colors["floorEdge"] ?? colors["edge"]!))
}

// MARK: Drawing helpers

/// A context with a top-left origin, so every rect below reads like image coordinates.
func canvas(_ w: Int, _ h: Int) -> CGContext {
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    return ctx
}

func draw(_ ctx: CGContext, _ img: CGImage, in r: CGRect, nearest: Bool = false) {
    ctx.saveGState()
    ctx.interpolationQuality = nearest ? .none : .high
    ctx.translateBy(x: r.minX, y: r.maxY); ctx.scaleBy(x: 1, y: -1)
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: r.width, height: r.height))
    ctx.restoreGState()
}

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

/// `amount` of the way from `a` to `b` per channel, rounded, like `SceneColor.mixed`.
func mix(_ a: UInt32, _ b: UInt32, _ amount: Double) -> UInt32 {
    [16, 8, 0].reduce(0) { result, shift in
        let from = Double(a >> UInt32(shift) & 0xFF), to = Double(b >> UInt32(shift) & 0xFF)
        return result | UInt32((from * (1 - amount) + to * amount).rounded()) << UInt32(shift)
    }
}

func fill(_ ctx: CGContext, _ r: CGRect, _ c: CGColor) { ctx.setFillColor(c); ctx.fill(r) }

func stroke(_ ctx: CGContext, _ r: CGRect, _ c: CGColor, width: CGFloat = 4, dash: [CGFloat] = []) {
    ctx.saveGState(); ctx.setStrokeColor(c); ctx.setLineWidth(width); ctx.setLineDash(phase: 0, lengths: dash)
    ctx.stroke(r.insetBy(dx: width / 2, dy: width / 2)); ctx.restoreGState()
}

func line(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, _ c: CGColor, width: CGFloat, dash: [CGFloat]) {
    ctx.saveGState(); ctx.setStrokeColor(c); ctx.setLineWidth(width); ctx.setLineDash(phase: 0, lengths: dash)
    ctx.move(to: a); ctx.addLine(to: b); ctx.strokePath(); ctx.restoreGState()
}

func hatch(_ ctx: CGContext, _ r: CGRect, _ c: CGColor, gap: CGFloat = 22) {
    ctx.saveGState(); ctx.clip(to: r); ctx.setStrokeColor(c); ctx.setLineWidth(3)
    var x = r.minX - r.height
    while x < r.maxX {
        ctx.move(to: CGPoint(x: x, y: r.maxY)); ctx.addLine(to: CGPoint(x: x + r.height, y: r.minY)); x += gap
    }
    ctx.strokePath(); ctx.restoreGState()
}

func text(_ s: String, at p: CGPoint, size: CGFloat = 24, _ c: UInt32 = 0xFFFFFF, bold: Bool = true) {
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular),
        .foregroundColor: NSColor(cgColor: color(c))!,
    ]
    NSAttributedString(string: s, attributes: attrs).draw(at: p)
}

func write(_ ctx: CGContext, _ name: String) {
    let url = out.appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(dest))
    print("wrote docs/design/room-art/\(name)")
}

// MARK: Geometry (CatRoomScene and import-room-art.swift)

let cardWidth = 840.0, wallHeight = 132.0, floorHeight = 68.0
let notchWidth = 616.0, notchHeight = 190.0
let notchSide = (cardWidth - notchWidth) / 2                  // 112pt hidden on each side in the notch
let notchTopCut = wallHeight + floorHeight - notchHeight      // the notch hides the wall band's top 10pt

// MARK: Which `top` reproduces the shipped art

func pixels(_ img: CGImage, _ w: Int, _ h: Int, top: Double? = nil) -> [UInt8] {
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    if let top {
        // Same maths as import-room-art.swift: fit the width, keep the band `top` asks for.
        let drawnHeight = Double(img.height) * Double(w) / Double(img.width)
        let above = (drawnHeight - Double(h)) * top
        ctx.draw(img, in: CGRect(x: 0, y: Double(h) - drawnHeight + above, width: Double(w), height: drawnHeight))
    } else {
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return Array(UnsafeBufferPointer(start: ctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4),
                                     count: w * h * 4))
}

/// Mean absolute difference per channel, sampling every `stride`-th pixel: a quick score for the search.
func difference(_ a: [UInt8], _ b: [UInt8], stride: Int) -> Double {
    var sum = 0, count = 0, i = 0
    while i < a.count {
        for c in 0..<3 { sum += abs(Int(a[i + c]) - Int(b[i + c])) }
        count += 3; i += 4 * stride
    }
    return Double(sum) / Double(count)
}

/// The largest difference in any channel of any pixel.
func largestDifference(_ a: [UInt8], _ b: [UInt8]) -> Int {
    zip(a, b).reduce(0) { max($0, abs(Int($1.0) - Int($1.1))) }
}

/// The `top` (in steps of 0.01, the precision the table in art-src/README.md keeps) whose import gives the shipped
/// picture at 1x and @2x, every channel within 1; nil if none does.
func measuredTop(source: URL, shipped: String, height: Int) -> Double? {
    let src = load(source), width = Int(cardWidth)
    let target = pixels(load(roomArt.appendingPathComponent("\(shipped).png")), width, height)
    let best = (0...100).map { Double($0) / 100 }
        .map { ($0, difference(pixels(src, width, height, top: $0), target, stride: 7)) }
        .min { $0.1 < $1.1 }!.0
    let target2x = pixels(load(roomArt.appendingPathComponent("\(shipped)@2x.png")), width * 2, height * 2)
    let matches = largestDifference(pixels(src, width, height, top: best), target) <= 1
        && largestDifference(pixels(src, width * 2, height * 2, top: best), target2x) <= 1
    return matches ? best : nil
}

func format(_ top: Double) -> String {
    var s = String(format: "%.2f", top)
    while s.hasSuffix("0") { s.removeLast() }
    if s.hasSuffix(".") { s.removeLast() }
    return s
}

var tops: [String: (wall: Double?, floor: Double?)] = [:]
for room in rooms {
    tops[room.id] = (measuredTop(source: room.source("wall"), shipped: room.wallArt, height: Int(wallHeight)),
                     measuredTop(source: room.source("floor"), shipped: room.floorArt, height: Int(floorHeight)))
}

// MARK: All rooms as the card shows them

do {
    let margin = 24.0, label = 30.0, gap = 18.0, room = wallHeight + floorHeight
    let ctx = canvas(Int(cardWidth + 2 * margin), Int(margin * 2 + Double(rooms.count) * (label + room + gap) - gap))
    fill(ctx, CGRect(x: 0, y: 0, width: cardWidth + 2 * margin, height: 100_000), color(0x1C1E26))
    var y = margin
    for r in rooms {
        let (wall, floor) = tops[r.id]!
        let topText = "wall top \(wall.map(format) ?? "?"), floor top \(floor.map(format) ?? "?")"
        text("\(r.id)  \(r.name)", at: CGPoint(x: margin, y: y + 4), size: 16, 0xF4EFE6)
        text(topText, at: CGPoint(x: margin + 360, y: y + 6), size: 13, 0x9AA6BC, bold: false)
        y += label
        draw(ctx, load(roomArt.appendingPathComponent("\(r.wallArt).png")),
             in: CGRect(x: margin, y: y, width: cardWidth, height: wallHeight))
        let floorTop = y + wallHeight
        draw(ctx, load(roomArt.appendingPathComponent("\(r.floorArt).png")),
             in: CGRect(x: margin, y: floorTop, width: cardWidth, height: floorHeight))
        // Drawn over the floor picture by the app: the edge line and its highlight.
        fill(ctx, CGRect(x: margin, y: floorTop, width: cardWidth, height: 5), color(r.floorEdge))
        fill(ctx, CGRect(x: margin, y: floorTop + 5, width: cardWidth, height: 2), color(mix(r.floor, 0xFFFFFF, 0.2)))
        // The notch and the store preview show only the middle 616pt and not the wall's top 10pt.
        let dash = color(0xFFFFFF, 0.6)
        for x in [margin + notchSide, margin + cardWidth - notchSide] {
            line(ctx, from: CGPoint(x: x, y: y), to: CGPoint(x: x, y: y + room), dash, width: 1, dash: [4, 4])
        }
        line(ctx, from: CGPoint(x: margin + notchSide, y: y + notchTopCut),
             to: CGPoint(x: margin + cardWidth - notchSide, y: y + notchTopCut), dash, width: 1, dash: [4, 4])
        y += room + gap
    }
    write(ctx, "rooms-lineup.png")
}

// MARK: Style reference sheets (no text: generators copy labels)

func sheet(_ ids: [String], part: String, name: String) {
    let ctx = canvas(1536, 512 * ids.count)
    for (i, id) in ids.enumerated() {
        let room = rooms.first { $0.id == id }!
        draw(ctx, load(room.source(part)), in: CGRect(x: 0, y: 512 * i, width: 1536, height: 512))
    }
    write(ctx, name)
}
sheet(styleWalls, part: "wall", name: "style-ref-walls.png")
sheet(styleFloors, part: "floor", name: "style-ref-floors.png")

do {
    // Every shipped prop at @2x, bottom-aligned on one baseline, enlarged 4× with hard pixel edges.
    let names = try FileManager.default.contentsOfDirectory(atPath: roomArt.path)
        .filter { $0.hasPrefix("prop-") && $0.hasSuffix("@2x.png") }.sorted()
    let imgs = names.map { load(roomArt.appendingPathComponent($0)) }
    let k = 4.0, gap = 72.0
    let total = imgs.reduce(0.0) { $0 + Double($1.width) * k } + gap * Double(imgs.count - 1)
    let ctx = canvas(max(1536, Int(total) + 144), 1024)
    fill(ctx, CGRect(x: 0, y: 0, width: 100_000, height: 1024), color(0xFFFFFF))
    var x = ((Double(ctx.width) - total) / 2).rounded()
    let baseline = 1024 - 96.0
    for img in imgs {
        let w = Double(img.width) * k, h = Double(img.height) * k
        draw(ctx, img, in: CGRect(x: x, y: baseline - h, width: w, height: h), nearest: true)
        x += w + gap
    }
    write(ctx, "style-ref-props.png")
}

// MARK: Layout guides (for people; do not attach)

// A 2172×724 source is 840×280pt.
let W = 2172.0, H = 724.0, s = W / cardWidth
let wallBand = wallHeight * s          // 341px: the band the card shows
let wallTop = H - wallBand             // the band at top = 1
let side = notchSide * s, topCut = notchTopCut * s
let propTop = wallTop + 78 * s         // the tallest prop (cat tower, 104pt) reaches band y 78pt
let calCard = CGRect(x: 50 * s, y: wallTop + 8 * s, width: 48 * s, height: 60 * s)
let calNotch = CGRect(x: 148 * s, y: wallTop + 22 * s, width: 48 * s, height: 60 * s)
let floorBand = floorHeight * s        // 176px, the band at top = 0
let edgeLine = 7 * s                   // edge (5pt) + highlight (2pt) drawn over the floor picture
let feet = 50 * s                      // cats stand 18pt above the room's bottom edge
let sky = color(0x2A2F3A), band = color(0x5C6F93), hidden = color(0x000000, 0.45)
let cream = color(0xF4EFE6), safe = color(0x9BE7A0)

do {
    let ctx = canvas(Int(W), Int(H))
    fill(ctx, CGRect(x: 0, y: 0, width: W, height: wallTop), sky)
    hatch(ctx, CGRect(x: 0, y: 0, width: W, height: wallTop), color(0xFFFFFF, 0.05))
    fill(ctx, CGRect(x: 0, y: wallTop, width: W, height: wallBand), band)
    for r in [CGRect(x: 0, y: wallTop, width: side, height: wallBand),
              CGRect(x: W - side, y: wallTop, width: side, height: wallBand),
              CGRect(x: side, y: wallTop, width: W - 2 * side, height: topCut)] {
        fill(ctx, r, hidden)
    }
    let zone = CGRect(x: 0, y: propTop, width: W, height: H - propTop)
    fill(ctx, zone, color(0xF2A65A, 0.22)); hatch(ctx, zone, color(0xF2A65A, 0.35), gap: 18)
    let main = CGRect(x: side, y: wallTop + topCut, width: W - 2 * side, height: propTop - wallTop - topCut)
    stroke(ctx, main, safe, width: 5, dash: [18, 10])
    for (r, label) in [(calCard, "calendar (card)"), (calNotch, "calendar (notch)")] {
        fill(ctx, r, color(0xF4EFE6, 0.85)); stroke(ctx, r, color(0x7D6359), width: 4)
        text(label, at: CGPoint(x: r.minX + 6, y: r.maxY + 4), size: 20, 0xF4EFE6)
    }
    stroke(ctx, CGRect(x: 0, y: wallTop, width: W, height: wallBand), cream, width: 4)
    text("WALL SOURCE 2172×724 (3:1)  —  drawn at top = 1; the band slides up with a smaller `top`",
         at: CGPoint(x: 40, y: 34), size: 38)
    text("Not shown: spare sky above the band. Fill it with plain sky; anything placed here is cropped away.",
         at: CGPoint(x: 40, y: 96), size: 28, 0xC9D2E3, bold: false)
    text("Each room's `top` is in art-src/README.md.", at: CGPoint(x: 40, y: 140), size: 24, 0x9AA6BC, bold: false)
    text("Visible band: always 341px tall (840×132pt on the card)  —  y 383 – 724 at top = 1",
         at: CGPoint(x: 40, y: wallTop - 44), size: 28, 0xF4EFE6)
    text("Main scene — always visible", at: CGPoint(x: main.minX + 300, y: main.minY + 12), size: 28, 0x9BE7A0)
    text("x 290 – 1882, y 409 – 584", at: CGPoint(x: main.minX + 300, y: main.minY + 48), size: 22, 0x9BE7A0,
         bold: false)
    text("Cats and props stand in front of this part (y 584 – 724): detail here sits behind them",
         at: CGPoint(x: side + 300, y: propTop + 40), size: 28, 0xFFD9AE)
    text("card only", at: CGPoint(x: 30, y: propTop + 40), size: 24, 0xC9D2E3)
    text("card only", at: CGPoint(x: W - side + 70, y: wallTop + 100), size: 24, 0xC9D2E3)
    text("← notch and store preview hide the outer 290px each side and the band's top 26px →",
         at: CGPoint(x: side + 300, y: main.maxY - 50), size: 22, 0xC9D2E3, bold: false)
    write(ctx, "layout-wall.png")
}

do {
    let ctx = canvas(Int(W), Int(H))
    fill(ctx, CGRect(x: 0, y: 0, width: W, height: H), sky)
    hatch(ctx, CGRect(x: 0, y: floorBand, width: W, height: H - floorBand), color(0xFFFFFF, 0.05))
    fill(ctx, CGRect(x: 0, y: 0, width: W, height: floorBand), band)
    fill(ctx, CGRect(x: 0, y: 0, width: W, height: edgeLine), color(0x15172A, 0.85))
    for r in [CGRect(x: 0, y: 0, width: side, height: floorBand),
              CGRect(x: W - side, y: 0, width: side, height: floorBand)] { fill(ctx, r, hidden) }
    line(ctx, from: CGPoint(x: 0, y: feet), to: CGPoint(x: W, y: feet), color(0xF2A65A), width: 4, dash: [16, 10])
    stroke(ctx, CGRect(x: 0, y: 0, width: W, height: floorBand), cream, width: 4)
    text("edge line drawn over (y 0 – 18)", at: CGPoint(x: side + 40, y: edgeLine + 6), size: 22, 0xF4EFE6)
    text("cats' feet (y 129)", at: CGPoint(x: side + 40, y: feet - 34), size: 22, 0xFFD9AE)
    text("Visible band  y 0 – 176  (840×68pt)  —  only about one brick row shows",
         at: CGPoint(x: side + 700, y: edgeLine + 6), size: 26, 0xF4EFE6)
    text("FLOOR SOURCE 2172×724 (3:1)  —  drawn at top = 0; the band slides down with a larger `top`",
         at: CGPoint(x: 40, y: floorBand + 40), size: 38)
    text("Repeat the same even pattern down the whole picture, so any row can be the one that shows.",
         at: CGPoint(x: 40, y: floorBand + 102), size: 28, 0xC9D2E3, bold: false)
    text("Every row carries the theme. No perspective, no big single objects.",
         at: CGPoint(x: 40, y: floorBand + 146), size: 28, 0xC9D2E3, bold: false)
    text("card only", at: CGPoint(x: 60, y: floorBand - 44), size: 22, 0xC9D2E3)
    text("card only", at: CGPoint(x: W - side + 60, y: floorBand - 44), size: 22, 0xC9D2E3)
    write(ctx, "layout-floor.png")
}

// MARK: Report

print("\nImport commands that reproduce the shipped room art:")
var failed = false
for room in rooms {
    let (wall, floor) = tops[room.id]!
    for (part, top) in [("wall", wall), ("floor", floor)] {
        let path = room.source(part).path.replacingOccurrences(of: repo.path + "/", with: "")
        if let top {
            print("swift scripts/import-room-art.swift \(part) \(path) \(room.id) \(format(top))")
        } else {
            print("✗ \(room.id) \(part): no `top` reproduces the shipped picture from \(path)")
            failed = true
        }
    }
}
if failed { exit(1) }
