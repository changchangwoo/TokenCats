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

        static func forCoat(_ coat: String) -> Self? {
            guard coat == "black" else { return nil }
            return Layout(center: 44, chin: 60, tailX: 64, tailTop: 56, tailRoot: 80,
                          eyes: [CGRect(x: 24,y: 38,width: 16,height: 15), CGRect(x: 49,y: 38,width: 15,height: 15)],
                          pupils: [CGRect(x: 32,y: 42,width: 5,height: 9), CGRect(x: 52,y: 42,width: 5,height: 9)])
        }
    }

    private let layout: Layout
    private let original: CGImage
    private let head: [UInt32]
    private let closed: [UInt32]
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
        for i in source.indices {
            let x = i % 96, y = i / 96
            if y >= l.tailTop && x >= l.tailX && y < l.tailRoot && (y >= l.chin || x > l.tailX + 3) {
                curl[i] = source[i]
                face[i] = 0
                body[i] = 0
            } else if y < l.chin {
                body[i] = 0
            } else { face[i] = 0 }
        }
        guard let torso = Self.image(body), let tail = Self.image(curl) else { return nil }
        self.layout = l
        original = idle
        head = face
        closed = shut
        self.torso = torso
        self.tail = tail
    }

    private func face(_ key: IdlePose.Eyes) -> CGImage? {
        if let cached = faces[key] { return cached }
        var data = head
        let center = layout.center
        for (i, rect) in layout.eyes.enumerated() {
            let pupil = layout.pupils[i]
            let towardsNose = i == 0 ? key.x > 0 : key.x < 0
            let dx = towardsNose ? key.x / 2 : key.x
            let dy = key.y
            let green = head[Int(pupil.midY)*96 + (i == 0 ? Int(pupil.minX)-2 : Int(pupil.maxX)+1)]
            let fur = head[(Int(rect.minY)-2)*96 + center]
            for y in Int(rect.minY)..<Int(rect.maxY) {
                for x in Int(rect.minX)..<Int(rect.maxX) {
                    let k = y*96+x
                    if key.lid >= 6 {
                        data[k] = closed[k]
                    } else if y < Int(rect.minY) + key.lid * 3 / 2 || y >= Int(rect.maxY) - key.lid {
                        data[k] = fur
                    } else if dx != 0 || dy != 0 {
                        // Restore the entire original footprint, including the light and shaded pupil rim.
                        if pupil.contains(CGPoint(x: x, y: y)) { data[k] = green }
                        if pupil.contains(CGPoint(x: x-dx, y: y-dy)), data[k] & 255 > 100 {
                            data[k] = head[(y-dy)*96+x-dx]
                        }
                    }
                }
            }
        }
        for (side, amount) in [key.leftEar, key.rightEar].enumerated() where amount != 0 {
            for y in 0..<26 {
                let shift = Double(amount) * (1 + cos(.pi * Double(y) / 26)) / 2
                let dx = Int(shift.rounded()) * (side == 0 ? 1 : -1)
                let row = y - max(0, Int((shift * 0.5).rounded()))
                let range = side == 0 ? 0..<(center-3) : (center+4)..<96
                for x in range {
                    data[y*96+x] = row >= 0 && range.contains(x+dx) ? head[row*96+x+dx] : 0
                }
            }
        }
        guard let frame = Self.image(data) else { return nil }
        if faces.count >= 48 { faces.removeAll(keepingCapacity: true) }
        faces[key] = frame
        return frame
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
        layer(tail, Double(layout.tailX+9), Double(layout.tailRoot-2), pose.tail * 1.65, 0, 0)
        // The head can uncover the neck. Only fill behind the chin, leaving the paws fixed.
        ctx.setFillColor(gray: 0.14, alpha: 1)
        ctx.fill(CGRect(x: x-11, y: y-6, width: 22, height: 9))
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 94)
        ctx.scaleBy(x: 1, y: 1 + pose.breath * 0.035)
        ctx.translateBy(x: 0, y: -94)
        layer(torso, 0, 0, 0, 0, 0)
        ctx.restoreGState()
        let drop = max(pose.drop, abs(pose.tilt)*0.31 - 3.3)
        layer(face, x, y-7, pose.tilt, pose.lean, drop)
    }
}
