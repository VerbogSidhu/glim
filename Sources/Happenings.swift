import Foundation

// Little surprises out on the desktop that aren't visits or hobbies: friends who wander by, things
// he finds, rare sights, small adventures and plain silliness. A deck picks them by weight, and
// keeps anything that just happened (or anything of the same sort) from coming straight back.

enum Happening: String, CaseIterable {
    case firefly, duckling, kitty, bee, jellyfish, feather, yarn, button, clover, pebble, bubblewrap, golden, whale, meteors, rainbow, aurora, treasure, dustbunny, stare, loaf, knock, mrrp, tail, count, faces
    enum Kind: CaseIterable { case visitor, find, rare, adventure, antic }
    var kind: Kind {
        switch self {
        case .firefly, .duckling, .kitty, .bee: .visitor
        case .feather, .yarn, .button, .clover, .pebble, .bubblewrap: .find
        case .golden, .whale, .meteors, .rainbow, .aurora, .jellyfish: .rare
        case .treasure, .dustbunny: .adventure
        case .stare, .loaf, .knock, .mrrp, .tail, .count, .faces: .antic
        }
    }
    var title: String {
        switch self {
        case .firefly: "A firefly"; case .duckling: "A lost duckling"; case .kitty: "A kitty"; case .bee: "A bee"; case .jellyfish: "A sky jellyfish"
        case .feather: "A feather"; case .yarn: "A ball of yarn"; case .button: "A big red button"; case .clover: "A four-leaf clover"; case .pebble: "A shiny pebble"; case .bubblewrap: "Bubble wrap"
        case .golden: "A golden moment"; case .whale: "A whale"; case .meteors: "A meteor shower"; case .rainbow: "A rainbow"; case .aurora: "The northern lights"
        case .treasure: "A treasure map"; case .dustbunny: "A dust bunny"
        case .stare: "Stare at nothing"; case .loaf: "Loaf"; case .knock: "Knock something over"; case .mrrp: "Mrrp"; case .tail: "Chase his glow"; case .count: "Count to ten"; case .faces: "Practise faces"
        }
    }
    /// How likely next to everything else. Silly things are common, rare things are rare.
    var weight: Double {
        switch self {
        case .stare, .loaf, .mrrp, .tail, .faces: 6; case .knock, .count: 5
        case .feather, .yarn, .pebble, .bubblewrap: 4; case .button: 3.5; case .clover: 1.5
        case .firefly, .duckling, .kitty, .bee: 3.5
        case .treasure, .dustbunny: 2.5
        case .meteors, .rainbow: 1; case .golden: 0.6; case .aurora, .jellyfish: 0.5; case .whale: 0.25
        }
    }
    /// Minutes before the same one can happen again.
    var cooldown: Double {
        switch kind { case .antic: 20; case .find: 40; case .visitor: 60; case .adventure: 90; case .rare: self == .whale ? 720 : 240 }
    }
    /// Night things at night, day things by day. Things that walk or roll in need him down on the floor.
    func fits(night: Bool, low: Bool = true) -> Bool {
        switch self { case .firefly, .meteors, .aurora, .jellyfish: night; case .bee, .rainbow: !night; case .duckling, .kitty, .yarn, .treasure, .dustbunny: low; default: true }
    }
}

/// Picks what happens next. Pure bookkeeping, so it can be tested without a desktop.
struct HappeningDeck {
    /// When each one last happened, in seconds on the pet's clock.
    var last: [Happening: Double] = [:]
    /// The sorts of the last few, newest last.
    var kinds: [Happening.Kind] = []
    /// When something rare last happened. The longer ago, the likelier the next one.
    var rareAt = 0.0

    func odds(_ h: Happening, at clock: Double, night: Bool, low: Bool = true) -> Double {
        guard h.fits(night: night, low: low) else { return 0 }
        if let t = last[h], clock - t < h.cooldown * 60 { return 0 }
        var w = h.weight
        let recent = kinds.suffix(2)
        if recent.contains(h.kind) { w *= recent.count == 2 && recent.allSatisfy({ $0 == h.kind }) ? 0.1 : 0.45 }
        if h.kind == .rare { w *= 1 + min(4, max(0, clock - rareAt) / 3600) }
        return w
    }
    /// Draws one, with `roll` from 0 to 1. Nil if nothing is allowed right now.
    mutating func draw(at clock: Double, night: Bool, low: Bool = true, roll: Double = .random(in: 0..<1)) -> Happening? {
        let all = Happening.allCases.map { ($0, odds($0, at: clock, night: night, low: low)) }.filter { $0.1 > 0 }, total = all.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return nil }
        var left = roll * total
        for (h, w) in all { left -= w; if left < 0 { record(h, at: clock); return h } }
        record(all.last!.0, at: clock); return all.last!.0
    }
    mutating func record(_ h: Happening, at clock: Double) { last[h] = clock; kinds = Array((kinds + [h.kind]).suffix(4)); if h.kind == .rare { rareAt = clock } }
}

/// Pictures for the happenings. Small ones are 40 x 40 and sit on y 28, like the visitors;
/// the whale, the rainbow and the lights are 130 x 130.
enum HappenArt {
    private static func facing(_ c: PixelCanvas, _ left: Bool) -> PixelCanvas { guard left else { return c }; let o = PixelCanvas(c.w, c.h); o.blit(c, 0, 0, flip: true); return o }
    static let gold: RGB = 0xFFD74F

    static func firefly(_ t: Double, lit: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = 20 + sin(t * 5) * 1.5, w = sin(t * 40) > 0
        c.ellipse(16, y + 1, 5, 5, 0xFFF27A, 0.25 * lit); c.ellipse(16, y + 1, 2.6, 2.2, 0xFFF27A, 0.4 + 0.6 * lit)
        c.ellipse(20, y, 3, 2, 0x4A3B52); c.set(23, Int(y) - 1, 0x4A3B52); c.set(24, Int(y) - 2, 0x4A3B52)
        c.rect(18, Int(y) - (w ? 4 : 3), 3, 2, 0xDDEEFF, 0.8); return c
    }
    static func duckling(_ t: Double, walking: Bool, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), bob = walking ? abs(sin(t * 10)) * 1.5 : 0, y = 23 - bob
        c.ellipse(18, y, 5.5, 4.2, 0xFFD84A); c.ellipse(23, y - 5, 3.4, 3.2, 0xFFD84A); c.poly([(14, y - 1), (11, y - 3), (13, y + 1)], 0xF2C230)
        c.poly([(26, y - 5), (29, y - 4), (26, y - 3)], 0xF2A53D); c.set(24, Int(y) - 6, Ink.dark)
        let k = walking ? sin(t * 10) * 1.5 : 0; c.line(17 + k, y + 4, 17 + k, 28, 0xF2A53D); c.line(20 - k, y + 4, 20 - k, 28, 0xF2A53D)
        c.outline(Ink.dark); return facing(c, left)
    }
    /// A ginger kitty: 0 walking, 1 sitting, 2 curled up asleep.
    static func kitty(_ t: Double, pose: Int, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), fur: RGB = 0xF2A65A, dark: RGB = 0xD9813A
        if pose == 2 {
            c.ellipse(20, 25, 9, 4.5, fur); c.ellipse(25, 24, 4, 3.5, fur); c.poly([(23, 21), (24, 18), (26, 21)], fur); c.poly([(26, 21), (28, 18), (29, 22)], fur)
            c.line(11, 26, 16, 28, dark, width: 2); c.line(24, 24, 25, 24, Ink.dark); c.line(27, 24, 28, 24, Ink.dark); c.rect(17, 22, 2, 1, dark); c.rect(20, 22, 2, 1, dark)
            c.outline(Ink.dark); return facing(c, left)
        }
        let sit = pose == 1, step = sit ? 0 : sin(t * 9) * 1.5, by = sit ? 23.0 : 22.0
        if sit { c.ellipse(19, by, 5.5, 6, fur) } else { c.ellipse(18, by, 8, 4.5, fur); c.line(13 + step, by + 3, 13 + step, 28, fur, width: 2); c.line(22 - step, by + 3, 22 - step, 28, fur, width: 2) }
        let tw = sin(t * 2.5) * 2; c.line(sit ? 14 : 10, by, (sit ? 9 : 6) + tw, by - 7, fur, width: 2)
        let hx = sit ? 21.0 : 26.0, hy = sit ? 15.0 : 18.0
        c.ellipse(hx, hy, 4.6, 4, fur); c.poly([(hx - 4, hy - 2), (hx - 3, hy - 7), (hx - 1, hy - 3)], fur); c.poly([(hx + 1, hy - 3), (hx + 3, hy - 7), (hx + 4, hy - 2)], fur)
        c.rect(Int(hx) - 4, Int(hy) - 4, 2, 1, dark); c.set(Int(hx) - 2, Int(hy) - 1, Ink.dark); c.set(Int(hx) + 2, Int(hy) - 1, Ink.dark)
        c.set(Int(hx) - 1, Int(hy) + 1, Ink.dark); c.set(Int(hx), Int(hy) + 2, Ink.dark); c.set(Int(hx) + 1, Int(hy) + 1, Ink.dark) // :3
        c.outline(Ink.dark); return facing(c, left)
    }
    static func bee(_ t: Double, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = 20 + sin(t * 7) * 1.2, w = sin(t * 50) > 0
        c.ellipse(20, y, 4.5, 3.2, 0xFFD23F); c.rect(18, Int(y) - 3, 1, 6, Ink.dark); c.rect(21, Int(y) - 3, 1, 6, Ink.dark); c.set(15, Int(y), Ink.dark); c.set(23, Int(y) - 1, Ink.dark)
        c.ellipse(19, y - (w ? 5 : 4), 2.4, 1.6, 0xEAF6FF, 0.85); c.ellipse(22, y - (w ? 5 : 4), 2.4, 1.6, 0xEAF6FF, 0.85); return facing(c, left)
    }
    static func jellyfish(_ t: Double, alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), pulse = sin(t * 2.4) * 1.2
        c.ellipse(20, 16, 10, 9, 0xF7A8E0, 0.15 * alpha)
        for k in 0..<5 { let x = 14 + Double(k) * 3; for j in 0..<10 { let yy = 18 + Double(j), xx = x + sin(t * 3 + Double(j) * 0.6 + Double(k)) * 1.2; c.set(Int(xx), Int(yy), 0xE58CCB, alpha * (1 - Double(j) / 12)) } }
        for yy in 9..<19 { let r = (7 + pulse) * sqrt(max(0, 1 - pow(Double(18 - yy) / 9, 2))); c.line(20 - r, Double(yy), 20 + r, Double(yy), yy < 12 ? 0xFFD2F2 : 0xF7A8E0, alpha * 0.85) }
        c.set(18, 13, 0xFFFFFF, alpha); return c
    }
    static func feather(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), s = sin(t * 2.2) * 3
        for k in 0..<10 { let x = 15 + Double(k) + s * Double(k) / 10, y = 26 - Double(k); c.line(x - 3, y - 1, x, y, 0xEAF4FF); c.line(x, y, x + 1, y - 3, 0xC9DDF5) }
        c.line(14, 27, 25 + s, 16, 0xB9C2CC); return c
    }
    static func yarn(_ spin: Double, trail: Double = 0) -> PixelCanvas {
        let c = PixelCanvas(40, 40); if trail > 0 { c.line(0, 27, 20 - 6, 27, 0xE86A92) }
        c.ellipse(20, 22, 6, 6, 0xE86A92)
        for k in 0..<3 { let q = spin + Double(k) * 1.05; c.line(20 + cos(q) * 5, 22 + sin(q) * 5, 20 - cos(q) * 5, 22 - sin(q) * 5, 0xC94B78) }
        c.outline(Ink.dark); c.line(25, 25, 29, 28, 0xE86A92); return c
    }
    static func button(pressed: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(11, 24, 18, 5, 0x8A8F9C); c.rect(11, 24, 18, 1, 0xB4B9C4)
        c.ellipse(20, pressed ? 24 : 22, 6, pressed ? 2 : 3.5, 0xE5483A); if !pressed { c.ellipse(18, 21, 2, 1, 0xFF8A7A) }
        c.outline(Ink.dark); return c
    }
    static func clover(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), s = sin(t * 2) * 0.6; c.line(20, 28, 20 + s, 20, 0x3E8E4A)
        for (dx, dy) in [(-3.5, 0.0), (3.5, 0), (0, -3.5), (0, 3.5)] { c.ellipse(20 + s + dx, 17 + dy, 2.4, 2.4, 0x5DBB63); c.set(Int(20 + s + dx * 0.6), Int(17 + dy * 0.6), 0x3E8E4A) }
        c.outline(Ink.dark); c.set(Int(19 + s), 13, 0xB8F0A0); return c
    }
    static func pebble(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 25, 4.5, 3, 0x8FD3E8); c.ellipse(19, 24, 2, 1.2, 0xD6F4FF); c.outline(Ink.dark)
        if sin(t * 3) > 0.6 { c.set(23, 21, 0xFFFFFF); c.set(22, 21, 0xFFFFFF, 0.6); c.set(24, 21, 0xFFFFFF, 0.6); c.set(23, 20, 0xFFFFFF, 0.6); c.set(23, 22, 0xFFFFFF, 0.6) }
        return c
    }
    /// A sheet of eight bubbles, `popped` of them flat.
    static func bubblewrap(popped: Int) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(9, 21, 22, 8, 0xE8F6FF, 0.75)
        for i in 0..<8 { let x = 12 + Double(i % 4) * 5.2, y = 23.5 + Double(i / 4) * 3.5; if i < popped { c.rect(Int(x) - 1, Int(y), 3, 1, 0xB9D3F0) } else { c.ellipse(x, y, 2, 1.6, 0xFFFFFF); c.set(Int(x) - 1, Int(y) - 1, 0xB9D3F0) } }
        c.outline(0x8FA9C8); return c
    }
    static func whale(_ t: Double, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(130, 130), y = 65 + sin(t * 0.8) * 3, flick = sin(t * 1.6) * 4
        c.poly([(28, y - 2), (12, y - 12 + flick), (16, y), (12, y + 10 + flick)], 0x4E6FA6)
        c.ellipse(66, y, 40, 17, 0x5B7FB8); c.ellipse(70, y + 7, 33, 8, 0xC4DAF2)
        for k in 0..<5 { let x = 52 + Double(k) * 7; c.line(x, y + 4, x + 2, y + 12, 0x9DB8DC) }
        c.poly([(62, y + 8), (54, y + 20), (70, y + 11)], 0x4E6FA6); c.set(94, Int(y) - 3, Ink.dark); c.set(95, Int(y) - 3, Ink.dark); c.ellipse(91, y + 1, 2.4, 1.2, 0xF4A3B8, 0.7)
        c.line(97, y + 4, 99, y + 5, Ink.dark) // a small smile
        if sin(t * 0.7) > 0.5 { for k in 0..<5 { let q = Double(k) / 4; c.set(Int(78 + (q - 0.5) * 10), Int(y - 20 - sin(q * .pi) * 8), 0xBFE6FF) } }
        c.outline(Ink.dark); return facing(c, left)
    }
    static func rainbow(_ alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130), bands: [RGB] = [0xE5483A, 0xF2A24B, 0xFFD74F, 0x66B155, 0x3E7CC9, 0x7A5FC0]
        for (i, col) in bands.enumerated() { for w in 0..<3 { let r = 58 - Double(i * 3 + w); for k in 0...360 { let q = Double(k) * .pi / 360; c.set(Int(65 + cos(q) * r), Int(110 - sin(q) * r), col, alpha * 0.8) } } }
        return c
    }
    static func aurora(_ t: Double, alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130)
        for x in 0..<130 {
            let fx = Double(x), top = 30 + sin(fx * 0.06 + t * 0.7) * 10 + sin(fx * 0.15 - t * 1.1) * 4, len = 26 + sin(fx * 0.09 + t) * 8, mix = max(0, min(1, sin(fx * 0.04 + t * 0.3) + 0.5)), col: RGB = mix > 0.66 ? 0xB88CFF : mix > 0.33 ? 0x8FD8E0 : 0x7CFFB2
            let edge = min(1, min(fx, 129 - fx) / 20)
            for j in 0..<Int(len) { c.set(x, Int(top) + j, col, alpha * edge * 0.55 * (1 - Double(j) / len)) }
        }
        return c
    }
    static func map(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = Int(sin(t * 4) * 1.5)
        c.rect(12, 14 + y, 16, 12, 0xF1E1B0); c.rect(12, 14 + y, 2, 12, 0xD9C38A); c.rect(26, 14 + y, 2, 12, 0xD9C38A)
        for k in 0..<4 { c.set(15 + k * 2, 22 + y - k, 0x8A6A3A) }
        c.line(22, Double(16 + y), 25, Double(19 + y), 0xE5483A); c.line(25, Double(16 + y), 22, Double(19 + y), 0xE5483A); c.outline(Ink.dark); return c
    }
    static func xMark() -> PixelCanvas { let c = PixelCanvas(40, 40); c.line(16, 24, 24, 29, 0xE5483A, width: 2); c.line(24, 24, 16, 29, 0xE5483A, width: 2); return c }
    static func chest(open: Bool, t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(12, 20, 16, 9, 0x9C6B3A); c.rect(12, 23, 16, 1, 0x6E4A26); c.rect(19, 22, 2, 3, gold)
        if open { c.ellipse(20, 19, 6, 2.5, gold); c.poly([(12, 19), (13, 11), (27, 11), (28, 19)], 0x8A5A2E); for k in 0..<3 where sin(t * 6 + Double(k) * 2) > 0.3 { c.set(15 + k * 5, 15 - k % 2, 0xFFFFFF) } }
        else { c.rect(12, 16, 16, 5, 0xB07A44); c.rect(12, 16, 16, 1, 0xC99A5E) }
        c.outline(Ink.dark); return c
    }
    static func dustbunny(_ t: Double, left: Bool, poof: Double = 0) -> PixelCanvas {
        let c = PixelCanvas(40, 40), bob = abs(sin(t * 14)) * 2, y = 24 - bob
        if poof > 0 { for k in 0..<10 { let q = Double(k) * 0.63; c.ellipse(20 + cos(q) * poof * 10, 23 + sin(q) * poof * 6, 1.6, 1.6, 0xB9B5CC, max(0, 1 - poof)) }; return c }
        for k in 0..<12 { let q = Double(k) * 0.52; c.line(20, y, 20 + cos(q) * 6.5, y + sin(q) * 4.5, 0x9C98AE) }
        c.ellipse(20, y, 5, 3.8, 0xB9B5CC); c.poly([(21, y - 3), (22, y - 8), (23, y - 3)], 0xB9B5CC); c.poly([(23, y - 3), (25, y - 7), (25, y - 2)], 0xB9B5CC)
        c.set(22, Int(y) - 1, Ink.dark); c.set(24, Int(y) - 1, Ink.dark); return facing(c, left)
    }
    /// A mug, upright or knocked on its side.
    static func cup(tipped: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        if tipped { c.rect(14, 24, 10, 5, 0xF4F1E8); c.rect(24, 25, 1, 3, 0x6FA8DC); c.line(15, 29, 13, 29, 0xF4F1E8); c.rect(14, 24, 10, 1, 0x6FA8DC) }
        else { c.rect(16, 19, 8, 10, 0xF4F1E8); c.rect(16, 19, 8, 2, 0x6FA8DC); c.ellipse(25, 23, 2, 2.5, 0xF4F1E8) }
        c.outline(Ink.dark); return c
    }
}
