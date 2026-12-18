import Foundation

/// The lantern itself: an enamelled tin case with brass fittings, drawn on the
/// same two point pixel grid as the creature that lives inside it.
enum Ink {
    static let paper: RGB = 0xF1E7CC, paperLo: RGB = 0xDCCDA6, paperEdge: RGB = 0xB29C72
    static let dark: RGB = 0x2B2030, soft: RGB = 0x6B5849, red: RGB = 0x9C3528
    static let brass: RGB = 0xD3A046, brassHi: RGB = 0xF7DE9A, brassLo: RGB = 0x96682B, brassDk: RGB = 0x50331A
    static let wood: RGB = 0x5A3B28, woodLo: RGB = 0x402819, cream: RGB = 0xF7ECCB, ember: RGB = 0xF07A3C
}

enum Tool: String, CaseIterable {
    case feed, play, wash, sleep, heal, closet, focus, talk
    case garden, cook, travel, tricks, wishes, music, ball, finds
    static let care = Array(allCases.prefix(8)), life = Array(allCases.suffix(8))
}

enum LanternArt {
    static let w = 212, h = 389
    static let screenX = 22, screenY = 66

    static func enamel(_ s: Shell) -> (RGB, RGB, RGB) { // light, base, deep
        switch s {
        case .moss: (0x44735F, 0x2F5A4C, 0x1E3F37)
        case .plum: (0x705690, 0x54406E, 0x38294D)
        case .ink: (0x465272, 0x313A57, 0x1F253B)
        case .berry: (0xA9506A, 0x8A3A50, 0x5E2537)
        case .butter: (0xEBCB7C, 0xD3AE57, 0xA07C35)
        }
    }

    private static func plate(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int) {
        c.rect(x, y, w, h, Ink.brass); c.rect(x, y, w, 1, Ink.brassHi); c.rect(x, y + h - 1, w, 1, Ink.brassLo)
        for i in stride(from: 5, to: w, by: 23) { c.rect(x + i, y + 1, 3, max(1, h - 2), mix(Ink.brass, Ink.brassHi, 0.45)) }
    }
    private static func rivet(_ c: PixelCanvas, _ x: Int, _ y: Int) { c.rect(x, y, 3, 3, Ink.brassDk); c.rect(x, y, 2, 2, Ink.brassHi); c.set(x + 1, y + 1, Ink.brass) }

    private static var shells: [Shell: PixelCanvas] = [:]
    static func shell(_ s: Shell) -> PixelCanvas {
        if let done = shells[s] { return done }
        let c = PixelCanvas(w, h), (hi, mid, lo) = enamel(s)
        // Carrying handle, bound in leather where a hand would go.
        for i in 0...140 {
            let a = Double.pi + Double(i) / 140 * .pi, x = 106 + cos(a) * 33, y = 33 + sin(a) * 29, grip = i > 42 && i < 98
            c.ellipse(x, y, grip ? 3.6 : 2.2, grip ? 3.6 : 2.2, grip ? (i % 7 == 0 ? 0x4A2A1C : 0x8A5436) : Ink.brass)
            if !grip { c.set(Int(x), Int(y) - 1, Ink.brassHi) } else if i % 7 == 3 { c.set(Int(x), Int(y) - 2, 0xC48A5A) }
        }
        // Chimney, cap and sloping roof.
        plate(c, 80, 30, 52, 5)
        c.poly([(84, 35), (128, 35), (140, 44), (72, 44)], Ink.brassLo)
        for x in stride(from: 88, to: 128, by: 8) { c.rect(x, 37, 3, 5, Ink.brassDk) }
        plate(c, 62, 43, 88, 7)
        c.poly([(62, 49), (150, 49), (204, 60), (8, 60)], mid); c.line(62, 49, 8, 59, hi, width: 2)
        for x in [38.0, 72, 106, 140, 174] { c.line(106 + (x - 106) * 0.5, 49, x, 59, lo) }
        // Case.
        c.rect(8, 60, 196, 313, mid)
        for y in 60..<373 { for x in 8..<204 {
            let edge = Double(min(x - 8, 203 - x)), d = (x + y) & 1 == 0 ? 0.0 : 3.0
            if edge + d < 12 { c.set(x, y, x < 106 ? hi : lo) } else if y > 359 && (x + y) & 1 == 0 { c.set(x, y, lo) }
        } }
        // A travelled lantern: chips in the enamel down to bare tin.
        for (x, y, n) in [(15, 208, 3), (17, 211, 2), (194, 276, 4), (192, 279, 2), (16, 331, 2), (196, 66, 2)] { c.rect(x, y, n, 2, 0x8C938A); c.rect(x, y + 2, n - 1, 1, lo) }
        for x in [8, 199] { plate(c, x, 58, 5, 317); for y in stride(from: 62, to: 371, by: 36) { rivet(c, x + 1, y) } }
        // Screen frame.
        c.rect(16, 60, 180, 138, Ink.brassDk); plate(c, 17, 61, 178, 136); c.rect(20, 64, 172, 130, Ink.brassDk); c.rect(21, 65, 170, 128, 0x120E1E)
        for (x, y) in [(17, 61), (192, 61), (17, 194), (192, 194)] { rivet(c, x, y) }
        // Candle shelf, then the board the tools hang on.
        c.rect(17, 216, 178, 33, mix(lo, 0x000000, 0.25)); c.rect(17, 216, 178, 1, mix(lo, 0x000000, 0.55))
        c.rect(16, 247, 180, 11, Ink.wood); c.rect(16, 247, 180, 1, 0x8A6142); c.rect(16, 257, 180, 1, Ink.woodLo)
        c.rect(17, 276, 178, 97, mix(lo, 0x000000, 0.25)); c.rect(17, 276, 178, 1, mix(lo, 0x000000, 0.55))
        for y in [279, 325] { c.rect(19, y, 174, 2, Ink.brass); c.rect(19, y, 174, 1, Ink.brassHi); c.rect(19, y + 2, 174, 1, mix(lo, 0x000000, 0.55)); for x in [17, 192] { c.rect(x, y - 1, 3, 5, Ink.brassHi); c.rect(x, y + 2, 3, 2, Ink.brassLo) } }
        // Foot.
        plate(c, 4, 373, 204, 6); c.rect(16, 379, 180, 5, Ink.brassLo); c.rect(16, 379, 180, 1, Ink.brassDk)
        for x in [26, 168] { c.rect(x, 384, 18, 3, Ink.brassDk) }
        c.outline(0x1C1420)
        shells[s] = c
        return c
    }

    static func lanternIcon(_ s: Shell) -> PixelCanvas {
        let c = PixelCanvas(34, 34), (hi, mid, lo) = enamel(s)
        for i in 0...30 { let a = Double.pi + Double(i) / 30 * .pi; c.set(Int(17 + cos(a) * 6), Int(9 + sin(a) * 6), Ink.brass) }
        c.rect(12, 8, 10, 2, Ink.brass); c.poly([(12, 10), (22, 10), (26, 14), (8, 14)], mid)
        c.rect(8, 14, 18, 15, mid); c.rect(8, 14, 2, 15, hi); c.rect(24, 14, 2, 15, lo); c.rect(11, 16, 12, 8, 0x2A2550); c.rect(16, 19, 2, 2, 0xFFD98A); c.rect(7, 29, 20, 2, Ink.brass)
        c.outline(Ink.dark); return c
    }

    // MARK: Candles

    /// A need, burning down. As wide as its name, 41 tall: 31 for the candle, 10 for its name on the shelf.
    static func candle(_ name: String, _ value: Double, _ wax: RGB, t: Double, seed: Double, lit: Bool) -> PixelCanvas {
        let c = PixelCanvas(name.count * 6 + 3, 41), low = value < 28
        let tall = max(2, Int((value / 100 * 21).rounded())), top = 30 - tall, x = c.w / 2 - 4
        c.rect(x - 3, 29, 14, 2, Ink.brass); c.rect(x - 3, 29, 14, 1, Ink.brassHi); c.rect(x - 1, 31, 10, 1, Ink.brassDk)
        // A faint outline shows how tall it was when fresh.
        for y in stride(from: 8, to: top, by: 3) { c.set(x, y, wax, 0.35); c.set(x + 7, y, wax, 0.35) }
        c.rect(x, top, 8, tall - 1, wax); c.rect(x, top, 2, tall - 1, mix(wax, 0xFFFFFF, 0.45)); c.rect(x + 6, top, 2, tall - 1, mix(wax, 0x2B2030, 0.3))
        c.rect(x, top, 8, 1, mix(wax, 0xFFFFFF, 0.6))
        if tall > 8 { c.rect(x - 1, top + 1, 1, 4, wax); c.rect(x + 8, top + 2, 1, 5, mix(wax, 0x2B2030, 0.3)) }
        c.rect(x + 3, top - 2, 1, 2, Ink.dark)
        if lit {
            let f = sin(t * 9 + seed * 2), lean = f > 0.3 ? 1 : 0, hot: RGB = low ? 0xE5483A : 0xFFB13D
            c.glow(Double(x) + 4, Double(top) - 4, low ? 8 + f : 9, hot, low ? 0.5 + f * 0.2 : 0.35)
            c.rect(x + 2, top - 5, 3, 3, hot); c.rect(x + 2 + lean, top - 7, 2, 2, hot); c.rect(x + 3, top - 4, 1, 2, 0xFFF3C4)
        }
        c.text(name, (c.w - c.textWidth(name)) / 2, 33, low && lit ? 0xFFB08A : Ink.cream)
        return c
    }

    // MARK: Tools

    /// One tool on its hook. 43 x 46, with a paper name tag along the bottom.
    static func tool(_ k: Tool, label: String, swing: Double, off: Bool, wanted: Bool, hover: Bool, pressed: Bool, t: Double) -> PixelCanvas {
        let c = PixelCanvas(43, 46), s = PixelCanvas(29, 31)
        let steel: RGB = 0xB9C2CC, steelLo: RGB = 0x7C8794
        switch k {
        case .feed: // ladle
            c0(s); s.rect(13, 3, 3, 15, steel); s.rect(15, 3, 1, 15, steelLo); s.ellipse(14.5, 22, 8, 6.5, steel); s.ellipse(14.5, 20.5, 6.5, 3.6, 0xE79A4B); s.ellipse(12.5, 20, 2, 1, 0xFFD08A); s.rect(17, 20, 2, 2, 0x6DB56B); s.rect(8, 25, 6, 1, 0xE6ECF2)
        case .play: // patched ball on a cord
            s.rect(14, 0, 1, 9, 0xE3C79A); s.ellipse(14.5, 18, 9.5, 9.5, 0xD8503F); s.poly([(14.5, 9), (20, 11), (18, 18), (20, 25), (14.5, 27), (11, 18)], 0xF3DFA8); s.ellipse(14.5, 18, 2.6, 2.6, 0x3F6F8F); s.rect(9, 12, 3, 2, 0xF39A86)
        case .wash: // scrubbing brush and suds
            c0(s); s.rect(6, 5, 17, 6, 0xB9794A); s.rect(6, 5, 17, 1, 0xE0A672); s.rect(6, 10, 17, 1, 0x7E4D2B)
            for i in 0..<8 { s.rect(7 + i * 2, 11, 1, 6 + i % 2, 0xF4E6BE); s.rect(8 + i * 2, 11, 1, 6, 0xD3BD86) }
            for (x, y, r) in [(9.0, 21.0, 3.2), (15.5, 23, 3.8), (21, 20.5, 2.8)] { s.ellipse(x, y, r, r, 0xBFE3EA); s.ellipse(x - 0.7, y - 0.8, r * 0.5, r * 0.5, 0xFFFFFF) }
        case .sleep:
            if label == "WAKE" { s.rect(14, 0, 1, 6, 0xE3C79A); for i in 0..<8 { let a = Double(i) * .pi / 4; s.line(14.5 + cos(a) * 7, 16 + sin(a) * 7, 14.5 + cos(a) * 11, 16 + sin(a) * 11, 0xE9A23A, width: 2) }; s.ellipse(14.5, 16, 7, 7, 0xF6C958); s.rect(11, 14, 2, 2, Ink.dark); s.rect(16, 14, 2, 2, Ink.dark); s.rect(13, 18, 3, 1, Ink.dark) }
            else { s.rect(14, 0, 1, 7, 0xE3C79A); s.ellipse(14, 17, 10, 10, 0xE9DCA6); let cut = PixelCanvas(29, 31); cut.ellipse(19, 14, 8.5, 8.5, 1); for i in 0..<s.px.count where cut.px[i] != 0 { s.px[i] = 0 }; s.rect(14, 0, 1, 7, 0xE3C79A); s.rect(7, 18, 3, 1, Ink.dark); s.rect(9, 22, 2, 1, Ink.dark); s.rect(20, 12, 2, 2, 0xF7ECCB); s.rect(24, 17, 1, 1, 0xF7ECCB) }
        case .heal: // corked tonic
            c0(s); s.rect(12, 4, 5, 4, 0xB98550); s.rect(11, 8, 7, 3, 0x9CC7A6); s.rect(7, 11, 15, 16, 0x5E9E77); s.rect(8, 11, 2, 15, 0xA9DDB4); s.rect(20, 12, 2, 15, 0x3F7757); s.rect(9, 15, 11, 9, Ink.paper); s.rect(13, 16, 3, 7, Ink.red); s.rect(11, 18, 7, 3, Ink.red)
        case .closet: // jumper on a hanger
            s.line(14, 2, 14, 5, steel, width: 2); s.line(14, 5, 4, 11, steel, width: 2); s.line(15, 5, 25, 11, steel, width: 2)
            s.poly([(9, 9), (20, 9), (27, 14), (24, 20), (21, 17), (21, 28), (8, 28), (8, 17), (5, 20), (2, 14)], 0x4A7C93); s.rect(8, 17, 13, 3, 0xF1E7CC); s.rect(8, 22, 13, 2, 0xD8503F); s.rect(8, 27, 13, 1, 0x2F5568); s.rect(12, 9, 5, 2, 0x2F5568)
        case .focus: // hourglass
            c0(s); for y in [3, 25] { s.rect(6, y, 17, 3, Ink.brass); s.rect(6, y, 17, 1, Ink.brassHi) }; s.rect(7, 6, 1, 19, Ink.brassLo); s.rect(21, 6, 1, 19, Ink.brassLo)
            s.poly([(9, 6), (20, 6), (20, 9), (15.5, 15.5), (20, 22), (20, 25), (9, 25), (9, 22), (13.5, 15.5), (9, 9)], 0xCFE4E6); s.poly([(11, 9), (18, 9), (14.5, 14)], 0xE9B65A); s.poly([(10, 25), (19, 25), (14.5, 20)], 0xE9B65A); s.rect(14, 14, 1, 7, 0xE9B65A)
        case .talk: // tin can telephone
            for i in 0..<9 { s.set(14 + Int((sin(Double(i) * 0.9) * 1.6).rounded()), i, 0xE3C79A); s.set(15 + Int((sin(Double(i) * 0.9) * 1.6).rounded()), i, 0xE3C79A) }
            s.rect(6, 9, 17, 17, steel); s.rect(6, 9, 3, 17, 0xE6ECF2); s.rect(20, 9, 3, 17, steelLo); s.rect(6, 12, 17, 9, 0xD8503F); s.rect(6, 12, 3, 9, 0xF08A73); s.rect(12, 14, 2, 2, Ink.paper); s.rect(16, 14, 2, 2, Ink.paper); s.rect(13, 17, 4, 1, Ink.paper); s.ellipse(14.5, 26, 8.5, 2.4, steelLo)
        default: LifeArt.tool(k, s)
        }
        s.outline(Ink.dark)
        // The hook, then the tool hung from it. Rows lower down swing further.
        c.rect(21, 4, 2, 3, off ? 0x4A4038 : Ink.brassHi)
        for y in 0..<s.h { let shift = Int((sin(swing) * Double(y) * 0.28).rounded()) + (pressed ? 0 : 0)
            for x in 0..<s.w { let p = s.px[y * s.w + x]; if p >> 24 == 0 { continue }
                var col = p & 0xFFFFFF
                if off { col = mix(col, 0x2A2A30, 0.72) } else if hover { col = mix(col, 0xFFF3D0, 0.14) }
                c.set(7 + x + shift, 5 + y + (pressed ? 1 : 0), col)
            }
        }
        let tw = c.textWidth(label) + 6, tx = (43 - tw) / 2
        c.rect(tx, 36, tw, 10, off ? 0x8D8471 : wanted ? Ink.ember : hover ? 0xFFFBEA : Ink.paper); c.rect(tx, 45, tw, 1, off ? 0x6B6353 : wanted ? 0xB14A1E : Ink.paperEdge)
        for (x, y) in [(tx, 36), (tx + tw - 1, 36), (tx, 45), (tx + tw - 1, 45)] { c.px[y * c.w + x] = 0 }
        c.text(label, tx + 3, 37, off ? 0x3A332B : Ink.dark)
        if off { c.line(Double(tx) + 2, 40, Double(tx + tw) - 2, 40, 0x3A332B) }
        return c
    }
    private static func c0(_ s: PixelCanvas) { s.rect(13, 1, 3, 1, Ink.brass); s.rect(12, 2, 1, 2, Ink.brass); s.rect(16, 2, 1, 2, Ink.brass) }

    // MARK: Small parts

    enum Glyph { case journal, photo, settings, coin, close, minimise, back, star, starOff }
    static func glyph(_ g: Glyph, hover: Bool = false) -> PixelCanvas {
        let c = PixelCanvas(16, 16)
        switch g {
        case .journal: c.rect(3, 2, 10, 12, 0xA8443A); c.rect(3, 2, 2, 12, 0x6F2A25); c.rect(12, 3, 1, 10, Ink.paper); c.rect(7, 5, 4, 3, Ink.paper); c.rect(10, 11, 2, 4, Ink.brass)
        case .photo: c.rect(2, 5, 12, 8, 0x55504E); c.rect(2, 5, 12, 2, 0xB9C2CC); c.rect(5, 3, 4, 2, 0xB9C2CC); c.ellipse(8, 9, 3.2, 3.2, 0xE6ECF2); c.ellipse(8, 9, 2, 2, 0x2F5568); c.set(7, 8, 0xFFFFFF); c.rect(11, 6, 2, 1, Ink.ember)
        case .settings: for i in 0..<8 { let a = Double(i) * .pi / 4; c.rect(Int(7.5 + cos(a) * 5.2), Int(7.5 + sin(a) * 5.2), 2, 2, Ink.brass) }; c.ellipse(8, 8, 4.6, 4.6, Ink.brass); c.ellipse(7.4, 7.2, 2.6, 2.2, Ink.brassHi); c.ellipse(8, 8, 1.8, 1.8, Ink.brassDk)
        case .coin: c.ellipse(8, 8, 5, 5, Ink.brass); c.ellipse(7.5, 7.5, 3.8, 3.8, Ink.brassHi); c.rect(7, 5, 2, 6, Ink.brassLo); c.rect(6, 7, 4, 2, Ink.brassLo)
        case .close: for i in 0..<5 { c.rect(5 + i, 5 + i, 2, 1, Ink.brassDk); c.rect(9 - i, 5 + i, 2, 1, Ink.brassDk) }; return c
        case .minimise: c.rect(5, 7, 6, 2, Ink.brassDk); return c
        case .back: c.poly([(3, 8), (9, 3), (9, 13)], Ink.dark); c.rect(8, 6, 5, 4, Ink.dark); return c
        case .star, .starOff: c.blit(SceneArt.icon(.starcandy), 1, 1); if g == .starOff { for i in 0..<c.px.count where c.px[i] >> 24 > 0 { c.px[i] = 0xFF000000 | mix(Ink.paperLo, Ink.paperEdge, (c.px[i] & 0xFF) < 0x50 ? 0.9 : 0.35) } }; return c
        }
        c.outline(Ink.dark)
        if hover { for i in 0..<c.px.count where c.px[i] >> 24 > 0 { c.px[i] = 0xFF000000 | mix(c.px[i] & 0xFFFFFF, 0xFFF3D0, 0.3) } }
        return c
    }

    /// A brass lever in a slot, for settings.
    static func lever(_ on: Bool) -> PixelCanvas {
        let c = PixelCanvas(27, 13)
        c.rect(2, 3, 23, 7, on ? 0xC9622E : 0x6B5849); c.rect(2, 3, 23, 2, on ? 0x8A3C18 : 0x463A30); let x = on ? 15 : 3
        c.rect(x, 1, 9, 11, Ink.brass); c.rect(x, 1, 9, 2, Ink.brassHi); c.rect(x, 10, 9, 2, Ink.brassLo); for i in 0..<3 { c.rect(x + 2 + i * 2, 4, 1, 5, Ink.brassDk) }
        c.outline(Ink.dark); return c
    }

    /// The focus hourglass, big enough to watch. `left` runs from 1 to 0.
    static func hourglass(_ left: Double, t: Double) -> PixelCanvas {
        let c = PixelCanvas(60, 78), cx = 30.0
        func half(_ y: Int) -> Double { let d = abs(Double(y) - 38.5) / 30; return 2 + 18 * min(1, pow(d, 0.75)) }
        for y in 9..<69 { let r = half(y); c.rect(Int(cx - r), y, Int(r * 2), 1, 0xDCE9E4) ; c.rect(Int(cx - r) + 2, y, 2, 1, 0xFFFFFF) }
        let sand: RGB = 0xE0A346, sandHi: RGB = 0xF6CC7C
        let topLevel = 14 + Int((1 - left) * 22)
        if left > 0.01 { for y in topLevel..<38 { let r = half(y) - 2; if r > 0 { c.rect(Int(cx - r), y, Int(r * 2), 1, y == topLevel ? sandHi : sand) } } }
        let pile = 67 - Int((1 - left) * 24)
        for y in pile..<69 { let r = min(half(y) - 2, Double(y - pile) * 2.2 + 2); if r > 0 { c.rect(Int(cx - r), y, Int(r * 2), 1, y < pile + 2 ? sandHi : sand) } }
        if left > 0 { for y in 37..<pile where (y + Int(t * 22)) % 3 != 0 { c.rect(29, y, 2, 1, sand) } }
        for y in [3, 69] { plate(c, 5, y, 50, 6) }; for x in [7, 50] { c.rect(x, 9, 3, 60, Ink.brassLo); c.rect(x, 9, 1, 60, Ink.brassHi) }
        c.outline(Ink.dark); return c
    }

    static func ticket(_ g: GameKind) -> PixelCanvas {
        let c = PixelCanvas(44, 34)
        switch g {
        case .crumbRain: SceneArt.sky(c, 0, 0, 44, 34, hour: 17.6, weather: .clear, t: 1); for (f, x, y) in [(Food.starcandy, 2, 2), (.noodles, 17, 11), (.moonberry, 29, 1)] { c.blit(SceneArt.icon(f), x, y) }; c.rect(0, 29, 44, 5, 0x3A3468)
        case .echoLanterns: SceneArt.sky(c, 0, 0, 44, 34, hour: 22.5, weather: .clear, t: 1); for (i, col) in [RGB(0xFF7A6B), 0xFFD257, 0x6FDDB8].enumerated() { let x = Double(8 + i * 14); c.line(x, 0, x, 10, 0xC9A36B); if i == 1 { c.glow(x, 17, 13, col, 0.7) }; c.ellipse(x, 17, 5.5, 7, Ink.dark); c.ellipse(x, 17, 4.5, 6, i == 1 ? mix(col, 0xFFFFFF, 0.3) : mix(col, 0x1B1533, 0.35)) }
        case .rolyHill: SceneArt.sky(c, 0, 0, 44, 34, hour: 10, weather: .clear, t: 1); for x in 0..<44 { c.rect(x, 16 + x / 4, 1, 34, 0x4F8A5B); c.rect(x, 16 + x / 4, 1, 2, 0x8FD07A) }; c.ellipse(16, 13, 7.5, 7.5, Coat.dusk.outline); c.ball(16, 13, 6.5, 6.5, Coat.dusk.ramp); c.rect(17, 11, 2, 2, Ink.dark); c.rect(12, 11, 2, 2, Ink.dark); c.ellipse(33, 23, 4, 3, 0x8B8FA8)
        case .starFishing: SceneArt.sky(c, 0, 0, 44, 34, hour: 22, weather: .clear, t: 1); c.ellipse(8, 5, 9, 4, 0xDCE3F5); c.line(17, 4, 24, 4, 0xB98550); c.line(24, 4, 24, 22, 0xF1E7CC); c.blit(SceneArt.icon(.starcandy), 18, 18); c.ellipse(35, 14, 4, 2, 0xA79BF0); c.poly([(32, 14), (28, 12), (28, 16)], 0xA79BF0); c.set(37, 13, Ink.dark)
        case .snackTower: SceneArt.sky(c, 0, 0, 44, 34, hour: 12, weather: .clear, t: 1); for (i, col) in [RGB(0xE3B06B), 0xF2A3B8, 0x9CDBC0, 0xF6D27A].enumerated() { let x = 11 + [0, 2, 1, 3][i], y = 27 - i * 6; c.rect(x, y, 20, 6, Ink.dark); c.rect(x + 1, y + 1, 18, 4, col); c.rect(x + 1, y + 1, 18, 1, mix(col, 0xFFFFFF, 0.45)) }
        default: ArcadeArt.ticket(g, c)
        }
        c.frame(0, 0, 44, 34, Ink.dark); return c
    }
}
