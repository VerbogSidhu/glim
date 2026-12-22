import CoreGraphics
import Foundation

/// A tiny software rasteriser. Everything the pet, its room and its games show
/// is drawn into one of these at low resolution, then scaled up without smoothing.
typealias RGB = UInt32 // 0xRRGGBB

@inline(__always) func mix(_ a: RGB, _ b: RGB, _ t: Double) -> RGB {
    let t = max(0, min(1, t))
    func ch(_ s: UInt32) -> UInt32 {
        let x = Double((a >> s) & 255), y = Double((b >> s) & 255)
        return UInt32(x + (y - x) * t) << s
    }
    return ch(16) | ch(8) | ch(0)
}

final class PixelCanvas {
    let w: Int, h: Int
    /// 0xAARRGGBB, straight alpha.
    var px: [UInt32]

    init(_ w: Int, _ h: Int) {
        self.w = w; self.h = h
        px = [UInt32](repeating: 0, count: w * h)
    }

    func clear(_ c: UInt32 = 0) {
        for i in 0..<px.count { px[i] = c }
    }

    @inline(__always) func set(_ x: Int, _ y: Int, _ c: RGB, _ a: Double = 1) {
        guard x >= 0, y >= 0, x < w, y < h, a > 0 else { return }
        let i = y * w + x
        if a >= 1 { px[i] = 0xFF00_0000 | c; return }
        let dst = px[i]
        let da = Double(dst >> 24) / 255
        let outA = a + da * (1 - a)
        guard outA > 0 else { return }
        let t = a / outA
        px[i] = UInt32(outA * 255) << 24 | mix(dst & 0xFFFFFF, c, t)
    }

    @inline(__always) func alpha(_ x: Int, _ y: Int) -> UInt32 {
        guard x >= 0, y >= 0, x < w, y < h else { return 0 }
        return px[y * w + x] >> 24
    }

    func rect(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: RGB, _ a: Double = 1) {
        guard rw > 0, rh > 0 else { return }
        for yy in y..<(y + rh) { for xx in x..<(x + rw) { set(xx, yy, c, a) } }
    }

    func frame(_ x: Int, _ y: Int, _ rw: Int, _ rh: Int, _ c: RGB) {
        rect(x, y, rw, 1, c); rect(x, y + rh - 1, rw, 1, c)
        rect(x, y, 1, rh, c); rect(x + rw - 1, y, 1, rh, c)
    }

    func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ c: RGB, _ a: Double = 1) {
        guard rx > 0, ry > 0 else { return }
        for y in Int(floor(cy - ry))...Int(ceil(cy + ry)) {
            for x in Int(floor(cx - rx))...Int(ceil(cx + rx)) {
                let dx = (Double(x) + 0.5 - cx) / rx, dy = (Double(y) + 0.5 - cy) / ry
                if dx * dx + dy * dy <= 1 { set(x, y, c, a) }
            }
        }
    }

    /// An ellipse lit from the upper left, in four flat tones with a dithered seam.
    func ball(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ ramp: Ramp) {
        guard rx > 0, ry > 0 else { return }
        for y in Int(floor(cy - ry))...Int(ceil(cy + ry)) {
            for x in Int(floor(cx - rx))...Int(ceil(cx + rx)) {
                let dx = (Double(x) + 0.5 - cx) / rx, dy = (Double(y) + 0.5 - cy) / ry
                if dx * dx + dy * dy > 1 { continue }
                let lit = -dx * 0.45 - dy * 0.8 + ((x + y) & 1 == 0 ? 0.05 : -0.05)
                set(x, y, lit > 0.58 ? ramp.hi : lit > -0.22 ? ramp.mid : lit > -0.62 ? ramp.lo : ramp.deep)
            }
        }
    }

    func line(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ c: RGB, _ a: Double = 1, width: Int = 1) {
        let n = max(1, Int(max(abs(x1 - x0), abs(y1 - y0)).rounded(.up)))
        var last = (Int.min, Int.min)
        for i in 0...n {
            let t = Double(i) / Double(n)
            let x = Int(floor(x0 + (x1 - x0) * t)), y = Int(floor(y0 + (y1 - y0) * t))
            if (x, y) == last { continue }
            last = (x, y)
            if width <= 1 { set(x, y, c, a) } else { rect(x - width / 2, y - width / 2, width, width, c, a) }
        }
    }

    func poly(_ pts: [(Double, Double)], _ c: RGB, _ a: Double = 1) {
        guard pts.count > 2 else { return }
        let minY = Int(floor(pts.map(\.1).min()!)), maxY = Int(ceil(pts.map(\.1).max()!))
        for y in minY...maxY {
            let sy = Double(y) + 0.5
            var xs: [Double] = []
            for i in 0..<pts.count {
                let (ax, ay) = pts[i], (bx, by) = pts[(i + 1) % pts.count]
                if (ay <= sy && by > sy) || (by <= sy && ay > sy) {
                    xs.append(ax + (sy - ay) / (by - ay) * (bx - ax))
                }
            }
            xs.sort()
            var i = 0
            while i + 1 < xs.count {
                let from = Int(ceil(xs[i] - 0.5)), to = Int(floor(xs[i + 1] - 0.5))
                if from <= to { for x in from...to { set(x, y, c, a) } }
                i += 2
            }
        }
    }

    /// Soft radial light, quantised into steps so it still reads as pixel art.
    func glow(_ cx: Double, _ cy: Double, _ r: Double, _ c: RGB, _ strength: Double) {
        guard r > 0, strength > 0 else { return }
        for y in Int(cy - r)...Int(cy + r) {
            for x in Int(cx - r)...Int(cx + r) {
                let dx = Double(x) + 0.5 - cx, dy = Double(y) + 0.5 - cy
                let d = (dx * dx + dy * dy).squareRoot() / r
                if d >= 1 { continue }
                let v = (1 - d) * 5 + ((x + y) & 1 == 0 ? 0.25 : -0.25)
                set(x, y, c, strength * max(0, v.rounded(.down)) / 5)
            }
        }
    }

    /// Wraps everything opaque in a one pixel outline.
    func outline(_ c: RGB) {
        var add: [Int] = []
        px.withUnsafeBufferPointer { q in
            for y in 0..<h { let row = y * w; for x in 0..<w {
                let i = row + x; guard q[i] >> 24 < 128 else { continue }
                if x > 0 && q[i - 1] >> 24 > 200 || x + 1 < w && q[i + 1] >> 24 > 200 || y > 0 && q[i - w] >> 24 > 200 || y + 1 < h && q[i + w] >> 24 > 200 { add.append(i) }
            } }
        }
        for i in add { px[i] = 0xFF00_0000 | c }
    }

    func blit(_ s: PixelCanvas, _ ox: Int, _ oy: Int, alpha a: Double = 1, flip: Bool = false, tint: RGB? = nil, tintAmount: Double = 0) {
        for y in 0..<s.h { for x in 0..<s.w {
            let p = s.px[y * s.w + (flip ? s.w - 1 - x : x)]
            let pa = Double(p >> 24) / 255
            if pa <= 0 { continue }
            var c = p & 0xFFFFFF
            if let tint { c = mix(c, tint, tintAmount) }
            set(ox + x, oy + y, c, pa * a)
        } }
    }

    /// Characters map to colours; spaces and dots are transparent.
    func sprite(_ rows: [String], _ ox: Int, _ oy: Int, _ key: [Character: RGB]) {
        for (y, row) in rows.enumerated() { for (x, ch) in row.enumerated() {
            if let c = key[ch] { set(ox + x, oy + y, c) }
        } }
    }

    // MARK: Text

    func textWidth(_ s: String, scale: Int = 1) -> Int { max(0, s.count * 6 - 1) * scale }

    func text(_ s: String, _ x: Int, _ y: Int, _ c: RGB, scale: Int = 1, shadow: RGB? = nil) {
        if let shadow { text(s, x + scale, y + scale, shadow, scale: scale) }
        var cx = x
        for ch in s.uppercased() {
            let glyph = PixelFont.glyphs[ch] ?? PixelFont.glyphs["?"]!
            for (row, bits) in glyph.enumerated() { for col in 0..<5 where bits & (16 >> col) != 0 {
                rect(cx + col * scale, y + row * scale, scale, scale, c)
            } }
            cx += 6 * scale
        }
    }

    func textCentered(_ s: String, _ y: Int, _ c: RGB, scale: Int = 1, shadow: RGB? = nil) {
        text(s, (w - textWidth(s, scale: scale)) / 2, y, c, scale: scale, shadow: shadow)
    }

    private static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    func image() -> CGImage? {
        let out = [UInt32](unsafeUninitializedCapacity: px.count) { to, n in
            px.withUnsafeBufferPointer { from in
                for i in 0..<from.count {
                    let p = from[i], a = p >> 24
                    if a == 255 { to[i] = p } else if a > 0 {
                        let r = ((p >> 16) & 255) * a / 255, g = ((p >> 8) & 255) * a / 255, b = (p & 255) * a / 255
                        to[i] = a << 24 | r << 16 | g << 8 | b
                    } else { to[i] = 0 }
                }
            }
            n = px.count
        }
        let data = out.withUnsafeBytes { Data($0) } as CFData
        guard let provider = CGDataProvider(data: data) else { return nil }
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                       space: Self.space, bitmapInfo: info, provider: provider,
                       decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
    /// Whether this is pixel for pixel the same picture. Pixel art often is, from one frame to the next,
    /// and a picture that hasn't changed needn't be sent to the screen again.
    func same(as o: PixelCanvas?) -> Bool { o.map { $0 === self || $0.w == w && $0.h == h && $0.px == px } ?? false }

    /// Cropped to whatever is solidly drawn, ignoring soft glows.
    func trimmed() -> PixelCanvas {
        var x0 = w, y0 = h, x1 = -1, y1 = -1
        for y in 0..<h { for x in 0..<w where alpha(x, y) > 200 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
        guard x1 >= x0 else { return self }
        let o = PixelCanvas(x1 - x0 + 1, y1 - y0 + 1); o.blit(self, -x0, -y0); return o
    }

    func upscaled(_ k: Int) -> PixelCanvas {
        let o = PixelCanvas(w * k, h * k)
        for y in 0..<o.h { for x in 0..<o.w { o.px[y * o.w + x] = px[(y / k) * w + x / k] } }
        return o
    }
}

struct Ramp {
    var hi: RGB, mid: RGB, lo: RGB, deep: RGB
}

enum PixelFont {
    static let glyphs: [Character: [UInt8]] = [
        " ": [0, 0, 0, 0, 0, 0, 0],
        "A": [14, 17, 17, 31, 17, 17, 17], "B": [30, 17, 17, 30, 17, 17, 30], "C": [14, 17, 16, 16, 16, 17, 14],
        "D": [30, 17, 17, 17, 17, 17, 30], "E": [31, 16, 16, 30, 16, 16, 31], "F": [31, 16, 16, 30, 16, 16, 16],
        "G": [14, 17, 16, 23, 17, 17, 15], "H": [17, 17, 17, 31, 17, 17, 17], "I": [14, 4, 4, 4, 4, 4, 14],
        "J": [7, 2, 2, 2, 2, 18, 12], "K": [17, 18, 20, 24, 20, 18, 17], "L": [16, 16, 16, 16, 16, 16, 31],
        "M": [17, 27, 21, 21, 17, 17, 17], "N": [17, 25, 21, 19, 17, 17, 17], "O": [14, 17, 17, 17, 17, 17, 14],
        "P": [30, 17, 17, 30, 16, 16, 16], "Q": [14, 17, 17, 17, 21, 18, 13], "R": [30, 17, 17, 30, 20, 18, 17],
        "S": [15, 16, 16, 14, 1, 1, 30], "T": [31, 4, 4, 4, 4, 4, 4], "U": [17, 17, 17, 17, 17, 17, 14],
        "V": [17, 17, 17, 17, 17, 10, 4], "W": [17, 17, 17, 21, 21, 21, 10], "X": [17, 17, 10, 4, 10, 17, 17],
        "Y": [17, 17, 10, 4, 4, 4, 4], "Z": [31, 1, 2, 4, 8, 16, 31],
        "0": [14, 17, 19, 21, 25, 17, 14], "1": [4, 12, 4, 4, 4, 4, 14], "2": [14, 17, 1, 6, 8, 16, 31],
        "3": [30, 1, 1, 14, 1, 1, 30], "4": [2, 6, 10, 18, 31, 2, 2], "5": [31, 16, 30, 1, 1, 17, 14],
        "6": [6, 8, 16, 30, 17, 17, 14], "7": [31, 1, 2, 4, 8, 8, 8], "8": [14, 17, 17, 14, 17, 17, 14],
        "9": [14, 17, 17, 15, 1, 2, 12],
        ".": [0, 0, 0, 0, 0, 12, 12], ",": [0, 0, 0, 0, 12, 4, 8], "!": [4, 4, 4, 4, 4, 0, 4],
        "?": [14, 17, 1, 2, 4, 0, 4], ":": [0, 12, 12, 0, 12, 12, 0], "-": [0, 0, 0, 31, 0, 0, 0],
        "+": [0, 4, 4, 31, 4, 4, 0], "/": [1, 1, 2, 4, 8, 16, 16], "'": [4, 4, 8, 0, 0, 0, 0],
        "(": [2, 4, 8, 8, 8, 4, 2], ")": [8, 4, 2, 2, 2, 4, 8], "%": [24, 25, 2, 4, 8, 19, 3],
        "*": [0, 4, 21, 14, 21, 4, 0], "<": [2, 4, 8, 16, 8, 4, 2], ">": [8, 4, 2, 1, 2, 4, 8],
    ]
}
