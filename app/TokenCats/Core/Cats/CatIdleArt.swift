import CoreGraphics
import Foundation

/// The idle sprite is the authority. Only the eyes and ears need new pixels during an interaction.
final class CatIdleArt {
    struct Layout {
        let center: Int
        let chin: Int
        let tailX: Int
        let tailTop: Int
        let tailRoot: Int
        let eyes: [CGRect]
        let pupils: [CGRect]

        // Aim for 7.5 px at the tip. Short, bushy tails need less shear to keep their shape.
        var tailSwingScale: Double { min(0.45, 7.5 / Double(tailRoot - tailTop)) / 6 }

        static func blinkFrame(_ coat: String) -> Int { coat == "black" ? 8 : 3 }

        static func forCoat(_ coat: String) -> Self? {
            // Each pair shares width, top and height. First two values are the left edges.
            func pair(_ left: Int, _ right: Int, _ width: Int, _ top: Int, _ height: Int) -> [CGRect] {
                [left, right].map { CGRect(x: $0, y: top, width: width, height: height) }
            }
            switch coat {
            case "black":
                return Layout(center: 44, chin: 60, tailX: 64, tailTop: 56, tailRoot: 77,
                              eyes: pair(24, 49, 16, 38, 15), pupils: pair(32, 52, 5, 42, 9))
            case "cheese":
                return Layout(center: 40, chin: 59, tailX: 64, tailTop: 57, tailRoot: 80,
                              eyes: pair(19, 45, 16, 38, 15), pupils: pair(27, 48, 5, 41, 10))
            case "cream":
                return Layout(center: 42, chin: 61, tailX: 65, tailTop: 57, tailRoot: 76,
                              eyes: pair(20, 47, 17, 36, 15), pupils: pair(28, 51, 6, 40, 10))
            case "dragon-li":
                return Layout(center: 41, chin: 57, tailX: 64, tailTop: 60, tailRoot: 81,
                              eyes: pair(22, 46, 15, 36, 14), pupils: pair(28, 50, 5, 39, 9))
            case "foxfire":
                return Layout(center: 46, chin: 60, tailX: 66, tailTop: 56, tailRoot: 76,
                              eyes: pair(27, 51, 14, 37, 14), pupils: pair(34, 54, 5, 40, 10))
            case "norwegian":
                return Layout(center: 37, chin: 56, tailX: 64, tailTop: 50, tailRoot: 62,
                              eyes: pair(20, 42, 14, 35, 14), pupils: pair(26, 46, 6, 39, 7))
            case "panda":
                return Layout(center: 41, chin: 59, tailX: 62, tailTop: 59, tailRoot: 82,
                              eyes: pair(24, 46, 14, 37, 13), pupils: pair(31, 50, 3, 41, 7))
            case "siamese":
                return Layout(center: 40, chin: 59, tailX: 64, tailTop: 57, tailRoot: 78,
                              eyes: pair(22, 45, 15, 37, 16), pupils: pair(29, 48, 6, 42, 8))
            case "sphynx":
                return Layout(center: 43, chin: 57, tailX: 69, tailTop: 56, tailRoot: 82,
                              eyes: pair(23, 48, 16, 37, 15), pupils: pair(30, 50, 7, 39, 10))
            case "split":
                return Layout(center: 40, chin: 58, tailX: 66, tailTop: 57, tailRoot: 79,
                              eyes: pair(18, 45, 17, 34, 16), pupils: pair(25, 48, 8, 37, 10))
            case "tabby":
                return Layout(center: 40, chin: 60, tailX: 65, tailTop: 57, tailRoot: 79,
                              eyes: pair(20, 46, 15, 38, 16), pupils: pair(28, 49, 5, 40, 11))
            case "tuxedo":
                return Layout(center: 40, chin: 58, tailX: 65, tailTop: 56, tailRoot: 79,
                              eyes: pair(19, 45, 17, 36, 15), pupils: pair(27, 49, 5, 39, 9))
            case "white":
                return Layout(center: 39, chin: 58, tailX: 65, tailTop: 55, tailRoot: 77,
                              eyes: pair(19, 44, 16, 35, 16), pupils: pair(27, 46, 7, 38, 10))
            default: return nil
            }
        }
    }

    /// Per scanline pupil bounds include the highlight and shaded edge, but exclude the eyelid.
    private struct Pupil {
        let top: Int
        let irisX: Int
        let rows: [ClosedRange<Int>]

        func contains(_ x: Int, _ y: Int) -> Bool {
            rows.indices.contains(y-top) && rows[y-top].contains(x)
        }

        static func pair(for coat: String) -> [Self]? {
            switch coat {
            case "cheese":
                return [
                    Self(top: 41, irisX: 25, rows: [30...31, 29...31, 27...32, 27...32, 27...32, 27...32,
                                                   27...32, 27...32, 27...32, 28...31, 29...30]),
                    Self(top: 41, irisX: 55, rows: [49...50, 49...51, 48...51, 48...52, 48...52, 48...52,
                                                   48...52, 48...52, 48...52, 48...51, 49...50])
                ]
            case "foxfire":
                return [
                    Self(top: 40, irisX: 32, rows: [34...37, 34...37, 34...37, 34...38, 34...38,
                                                   34...38, 34...38, 34...38, 34...37, 37...37]),
                    Self(top: 40, irisX: 60, rows: [55...57, 55...58, 54...58, 54...58, 54...58,
                                                   54...58, 54...58, 54...58, 55...58, 55...57])
                ]
            case "norwegian":
                return [
                    Self(top: 38, irisX: 25, rows: [28...29, 26...30, 26...30, 26...31, 26...31, 26...30,
                                                   26...30, 27...30, 27...30]),
                    Self(top: 38, irisX: 52, rows: [48...50, 47...51, 47...51, 47...51, 47...51, 47...51,
                                                   47...51, 47...50, 48...49])
                ]
            case "siamese":
                return [
                    Self(top: 41, irisX: 27, rows: [30...32, 29...34, 29...34, 29...34, 29...34,
                                                   29...34, 29...34, 29...34, 29...33, 30...32]),
                    Self(top: 41, irisX: 54, rows: [49...51, 48...52, 48...52, 48...52, 48...52,
                                                   48...52, 48...52, 48...52, 49...51, 50...50])
                ]
            case "split":
                return [
                    Self(top: 37, irisX: 24, rows: [27...31, 26...31, 25...32, 25...32, 25...32,
                                                   25...32, 25...32, 25...32, 26...31, 27...30]),
                    Self(top: 37, irisX: 56, rows: [52...54, 48...55, 48...55, 48...55, 48...55,
                                                   48...55, 48...55, 48...55, 49...54, 50...53])
                ]
            case "tuxedo":
                return [
                    Self(top: 40, irisX: 25, rows: [28...31, 27...32, 27...32, 27...32, 26...32,
                                                   26...32, 27...31, 28...31, 28...30]),
                    Self(top: 39, irisX: 56, rows: [50...52, 50...53, 49...54, 49...54, 49...54, 49...54,
                                                   49...54, 49...54, 50...53, 50...51])
                ]
            default: return nil
            }
        }
    }

    private let pupils: [Pupil]?
    private let pupilSource: [UInt32]
    private let layout: Layout
    private let wideEars: Bool
    private let original: CGImage
    private let head: [UInt32]
    private let closed: [UInt32]
    private let blinkBase: [UInt32]?
    private let blinkEyes: [CGRect]
    private let lidInk: UInt32?
    private let torso: CGImage
    private let tail: CGImage
    private var faces: [IdlePose.Eyes: CGImage] = [:]
    private static let format = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
    private static let space = CGColorSpace(name: CGColorSpace.sRGB)!

    static func pixels(_ image: CGImage) -> [UInt32]? {
        guard image.width == 96, image.height == 96 else { return nil }
        var data = [UInt32](repeating: 0, count: 96 * 96)
        let ok = data.withUnsafeMutableBytes { bytes -> Bool in
            guard let ctx = CGContext(data: bytes.baseAddress, width: 96, height: 96, bitsPerComponent: 8,
                                      bytesPerRow: 384, space: space, bitmapInfo: format) else { return false }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: 96, height: 96))
            return true
        }
        return ok ? data : nil
    }

    private static func image(_ pixels: [UInt32]) -> CGImage? {
        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(width: 96, height: 96, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 384,
                       space: space, bitmapInfo: CGBitmapInfo(rawValue: format), provider: provider,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }

    init?(coat: String, idle: CGImage, groom: CGImage) {
        guard let l = Layout.forCoat(coat), let source = Self.pixels(idle), let shut = Self.pixels(groom) else { return nil }
        var face = source, body = source, curl = [UInt32](repeating: 0, count: source.count)
        var boundary = 0
        for i in source.indices {
            let x = i % 96, y = i / 96
            if x == 0 {
                // Follow the transparent gap where the haunch widens toward the tail.
                boundary = (l.tailX-1...l.tailX+7).first { source[i+$0] == 0 } ?? l.tailX
            }
            if coat == "foxfire" && y >= 32 && ((y < 56 && (x < 19 || x >= 74)) || (y >= 56 && x < 25)) {
                face[i] = 0
            } else if y >= l.tailTop && y < l.tailRoot && x >= boundary {
                curl[i] = source[i]
                face[i] = 0
                body[i] = 0
            } else if y < l.chin {
                body[i] = 0
            } else { face[i] = 0 }
        }
        // Continue the whole neckline under the moving head, stopping before detached art or the tail.
        let chin = l.chin * 96
        var left = l.center, right = l.center
        while left > 0 && body[chin + left - 1] != 0 { left -= 1 }
        while right < 95 && body[chin + right + 1] != 0 { right += 1 }
        for y in (l.chin-8)..<l.chin {
            for x in left...right where face[y*96+x] != 0 {
                body[y*96+x] = body[chin+x]
            }
        }
        guard let torso = Self.image(body), let tail = Self.image(curl) else { return nil }
        pupils = Pupil.pair(for: coat)
        var moving = face
        if coat == "norwegian" {
            // Keep the lid and cheek shading out of the moving pupil, leaving idle art intact.
            moving[40*96+30] = face[40*96+29]
            for y in 40...44 { moving[y*96+26] = face[y*96+25] }
            for y in 41...42 { moving[y*96+31] = face[y*96+25] }
            moving[44*96+51] = face[44*96+52]
        }
        pupilSource = moving
        self.layout = l
        wideEars = ["cream", "foxfire", "sphynx", "white"].contains(coat)
        original = idle
        head = face
        var lids = shut
        if coat == "panda" {
            // Grooming shifts the eye patches. Keep the idle patches and borrow only the lashes.
            for rect in l.eyes {
                let fur = source[36*96 + Int(rect.midX)]
                for y in Int(rect.minY)..<Int(rect.maxY) {
                    for x in Int(rect.minX)..<Int(rect.maxX) {
                        let k = y*96+x
                        if (shut[k] >> 8) & 255 >= 27 { lids[k] = fur }
                    }
                }
            }
        }
        let sockets = Self.blinkRegions(coat, layout: l)
        blinkEyes = sockets ?? l.eyes
        lidInk = coat == "dragon-li" ? shut[42*96+27] : nil
        if let sockets {
            // The grooming pose has different cheek markings. Keep idle fur under the lashes.
            var base = face
            lids = face
            for rect in sockets {
                for y in Int(rect.minY)..<Int(rect.maxY) {
                    for x in Int(rect.minX)..<Int(rect.maxX) {
                        let u = (Double(x)+0.5-rect.midX)/rect.width
                        let v = (Double(y)+0.5-rect.midY)/rect.height
                        guard u*u + v*v <= 0.32 else { continue }
                        let k = y*96+x
                        base[k] = Self.fur(coat, x: x, y: y, source: source)
                        let lash = (shut[k] >> 8) & 255 < 60 && abs(v) < 0.32
                        lids[k] = lash ? shut[k] : base[k]
                    }
                }
            }
            blinkBase = base
        } else {
            blinkBase = nil
        }
        closed = lids
        self.torso = torso
        self.tail = tail
    }

    private static func blinkRegions(_ coat: String, layout: Layout) -> [CGRect]? {
        switch coat {
        case "white":
            return [CGRect(x: 19, y: 35, width: 15, height: 16), CGRect(x: 45, y: 35, width: 16, height: 16)]
        case "tabby":
            return [CGRect(x: 20, y: 38, width: 15, height: 16), CGRect(x: 46, y: 38, width: 17, height: 16)]
        case "dragon-li":
            return [CGRect(x: 21, y: 35, width: 17, height: 16), CGRect(x: 45, y: 35, width: 17, height: 16)]
        case "split":
            return [layout.eyes[0], CGRect(x: 44, y: 34, width: 18, height: 16)]
        case "cheese": return layout.eyes
        default: return nil
        }
    }

    private static let liHuaEyes: [(left: ClosedRange<Int>, right: ClosedRange<Int>)] = [
        (25...30, 51...56), (24...33, 49...58), (23...34, 48...59), (22...35, 47...60),
        (22...35, 47...60), (21...35, 47...60), (21...36, 46...60), (21...36, 46...60),
        (21...36, 46...60), (21...36, 46...60), (22...36, 46...60), (23...35, 47...59),
        (24...34, 47...58), (25...34, 48...57)
    ]

    private static func insideLiHuaEye(x: Int, y: Int) -> Bool {
        guard liHuaEyes.indices.contains(y - 36) else { return false }
        let row = liHuaEyes[y - 36]
        return (x < 40 ? row.left : row.right).contains(x)
    }

    private static func fur(_ coat: String, x: Int, y: Int, source: [UInt32]) -> UInt32 {
        let pixel = source[y*96+x]
        switch coat {
        case "split":
            // Continue the two diagonal patches down to the white muzzle.
            if x < 40 { return x + 2*y < 105 ? source[33*96+24] : source[50*96+27] }
            return x - 2*y > -29 ? source[33*96+55] : source[50*96+54]
        case "cheese":
            if y >= 47 && (pixel >> 16) & 255 > 175 { return pixel }
            let cheek = y + (x < 40 ? x-27 : 53-x)/4
            switch cheek {
            case ...44: return source[35*96+27]
            case 45...46: return source[42*96+20]
            case 47...48: return source[48*96+34]
            case 49...51: return source[53*96+24]
            default: return source[53*96+31]
            }
        case "dragon-li":
            // The cream brow and cheek stripes wrap tightly around each asymmetric eye.
            guard insideLiHuaEye(x: x, y: y) else { return pixel }
            let distance = abs(x - (x < 40 ? 29 : 53))
            if y <= 37 { return source[35*96+27] }
            if y <= 39 { return source[39*96+37] }
            if y >= 48 { return source[51*96+28] }
            if distance >= 6 { return source[35*96+35] }
            return source[39*96+40]
        case "tabby": return source[39*96+40]
        default: return source[40*96+41]
        }
    }

    private func face(_ key: IdlePose.Eyes) -> CGImage? {
        if let cached = faces[key] { return cached }
        var data = head
        let center = layout.center
        for (i, rect) in (key.lid > 0 ? blinkEyes : layout.eyes).enumerated() {
            let pupil = layout.pupils[i]
            let towardsNose = i == 0 ? key.x > 0 : key.x < 0
            let dx = towardsNose ? key.x / 2 : key.x
            let dy = key.y
            let iris = head[Int(pupil.midY)*96 + (i == 0 ? Int(pupil.minX)-2 : Int(pupil.maxX)+1)]

            for y in Int(rect.minY)..<Int(rect.maxY) {
                for x in Int(rect.minX)..<Int(rect.maxX) {
                    let k = y*96+x
                    let u = (Double(x) + 0.5 - rect.midX) / rect.width
                    let v = (Double(y) + 0.5 - rect.midY) / rect.height
                    if key.lid > 0 {
                        if let base = blinkBase {
                            let progress = min(1, Double(key.lid) / 5)
                            let arch = rect.midY - 1.0 + 16*u*u
                            let top = rect.minY + (arch - rect.minY) * progress + 12*u*u*(1-progress)
                            let bottom = rect.maxY + (arch - rect.maxY) * progress - 10*u*u*(1-progress)
                            // Li Hua's outer stripes belong to the face, not the moving lid.
                            if let ink = lidInk, abs(u) < 0.415, (0..<2).contains(y - Int(top.rounded())),
                               Self.insideLiHuaEye(x: x, y: y) {
                                data[k] = ink
                                continue
                            }
                            if key.lid >= 5 || Double(y) < top || Double(y) >= bottom {
                                data[k] = key.lid >= 5 && lidInk == nil ? closed[k] : base[k]
                                continue
                            }
                        } else {
                            if u*u + v*v > 0.30 { continue }
                            if key.lid >= 5 {
                                data[k] = closed[k]
                                continue
                            }
                            let progress = Double(key.lid) / 5
                            let arch = rect.midY + (u*u * 9 - 0.5) * progress
                            let opening = rect.height * (1-progress) * (0.54 - u*u)
                            if abs(Double(y) + 0.5 - arch) > opening {
                                let row = Double(y) < arch ? min(y, Int(rect.minY)+2) : max(y, Int(rect.maxY)-2)
                                data[k] = closed[row*96+x]
                                continue
                            }
                        }
                    }
                    if dx != 0 || dy != 0 {
                        if let mask = pupils?[i] {
                            if mask.contains(x, y) {
                                data[k] = head[y*96+mask.irisX]
                            }
                            if mask.contains(x-dx, y-dy), y >= mask.top {
                                let sample = pupilSource[(y-dy)*96+x-dx]
                                // Leave iris gradients in place as the highlight travels with the pupil.
                                let dark = (sample >> 8) & 255 < 145 && (sample >> 16) & 255 < 160
                                let glint = sample & 255 > 170 && (sample >> 16) & 255 > 180
                                guard dark || glint else { continue }
                                let r = Int(data[k] & 255), g = Int(data[k] >> 8 & 255), b = Int(data[k] >> 16 & 255)
                                // Only the yellow or blue iris can receive the moving pupil.
                                if (g >= r-14 && g > b+36) || (b > r+45 && g > r+20) {
                                    data[k] = sample
                                }
                            }
                            continue
                        }
                        // Restore the entire original footprint, including the light and shaded pupil rim.
                        if pupil.contains(CGPoint(x: x, y: y)) { data[k] = iris }
                        if u*u + v*v < 0.20, pupil.contains(CGPoint(x: x-dx, y: y-dy)), (data[k] >> 8) & 255 > 95 {
                            let sample = head[(y-dy)*96+x-dx]
                            // Only carry the pupil and its highlight, never a rectangular strip of iris.
                            if (sample >> 8) & 255 < 115 || (sample >> 16) & 255 > 245 {
                                data[k] = sample
                            }
                        }
                    }
                }
            }
        }
        for (side, amount) in [key.leftEar, key.rightEar].enumerated() where amount != 0 {
            for y in 0..<18 {
                let shift = Double(amount) * (1 + cos(.pi * Double(y) / 18)) / 2
                let dx = Int(shift.rounded()) * (side == 0 ? 1 : -1)
                let row = y - Int((shift * 0.5).rounded())
                let range = side == 0 ? 0..<(center-3) : (center+4)..<96
                for x in range {
                    if range.contains(x+dx) { data[y*96+x] = row >= 0 ? head[row*96+x+dx] : 0 }
                }
            }
        }
        guard let frame = Self.image(data) else { return nil }
        if faces.count >= 48 { faces.removeAll(keepingCapacity: true) }
        faces[key] = frame
        return frame
    }

    func cardLayers(encode: (CGImage) -> Data?) -> CatCoatFrames.Sitting? {
        guard let body = encode(torso), let tailPNG = encode(tail),
              let open = face(.init()).flatMap(encode),
              let half = face(.init(lid: 3)).flatMap(encode),
              let closed = face(.init(lid: 6)).flatMap(encode) else { return nil }
        return .init(body: body, tail: tailPNG, head: open, halfBlink: half, closed: closed,
                     center: layout.center, pivot: layout.chin - 7, root: layout.tailRoot,
                     swing: layout.tailSwingScale)
    }

    /// The context uses a top-left origin, as in SwiftUI Canvas.
    func draw(_ pose: IdlePose, in ctx: CGContext, rect: CGRect) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.interpolationQuality = .none
        ctx.translateBy(x: rect.minX, y: rect.minY)
        ctx.scaleBy(x: rect.width/96, y: rect.height/96)
        func layer(_ image: CGImage, _ x: Double, _ y: Double, _ angle: Double, _ dx: Double, _ dy: Double) {
            ctx.saveGState()
            ctx.translateBy(x: x+dx, y: y+dy)
            ctx.rotate(by: angle * .pi / 180)
            ctx.translateBy(x: -x, y: 96-y)
            ctx.scaleBy(x: 1, y: -1)
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: 96, height: 96))
            ctx.restoreGState()
        }
        guard pose != IdlePose(), let face = face(pose.eyes) else {
            layer(original, 0, 0, 0, 0, 0)
            return
        }
        let x = Double(layout.center), y = Double(layout.chin)
        // Shear around the tail root so the join stays flush, even on narrow tails.
        ctx.saveGState()
        // The tail stays in the lower-right quadrant, even at full swing.
        ctx.clip(to: CGRect(x: 48, y: 48, width: 48, height: 48))
        let swing = min(6, pose.tail) * layout.tailSwingScale
        ctx.concatenate(CGAffineTransform(a: 1, b: 0, c: -swing, d: 1, tx: swing * Double(layout.tailRoot), ty: 0))
        layer(tail, 0, 0, 0, 0, 0)
        ctx.restoreGState()
        ctx.saveGState()
        ctx.clip(to: CGRect(x: 0, y: 56, width: 96, height: 22))
        ctx.translateBy(x: 0, y: 78)
        ctx.scaleBy(x: 1, y: 1 + pose.breath * 0.05)
        ctx.translateBy(x: 0, y: -78)
        layer(torso, 0, 0, 0, 0, 0)
        ctx.restoreGState()
        ctx.saveGState()
        ctx.clip(to: [CGRect(x: 0, y: 0, width: 96, height: 56), CGRect(x: 0, y: 78, width: 96, height: 18)])
        layer(torso, 0, 0, 0, 0, 0)
        ctx.restoreGState()
        let drop = max(pose.drop, abs(pose.tilt)*0.31 - 3.3)
        // Skip the transparent paw rows, allowing headroom for the rotated ears.
        ctx.clip(to: CGRect(x: -8, y: -8, width: 112, height: 88))
        if let progress = pose.greetingHeart {
            let rise = 1 - pow(1 - progress, 2)
            let unit = (wideEars ? 1.25 : 1.5) * min(1, progress / 0.14)
            let left = (wideEars ? 94 : 92) + rise - 7 * unit
            let top = (wideEars ? 13 - 8 * rise : 19 - 12 * rise) - 3 * unit
            ctx.saveGState()
            ctx.setShouldAntialias(false)
            ctx.setFillColor(red: 0.98, green: 0.30, blue: 0.43, alpha: min(1, 2 * (1 - progress)))
            for (row, line) in CatHeartInteraction.rows.enumerated() {
                for (col, bit) in line.enumerated() where bit == "X" {
                    ctx.addRect(CGRect(x: left + Double(col)*unit, y: top + Double(row)*unit, width: unit, height: unit))
                }
            }
            ctx.fillPath()
            ctx.restoreGState()
        }
        layer(face, x, y-7, pose.tilt, pose.lean, drop)
    }
}
