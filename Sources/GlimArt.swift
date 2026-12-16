import Foundation

/// Every life stage a Glim can take. Adults branch on how they were raised.
enum Form: String, Codable, CaseIterable {
    case egg, spark, wick, flicker, beacon, ember, moonmoth, gloam, nova

    var title: String {
        switch self {
        case .egg: "Egg"
        case .spark: "Spark"
        case .wick: "Wick"
        case .flicker: "Flicker"
        case .beacon: "Beacon"
        case .ember: "Ember"
        case .moonmoth: "Moonmoth"
        case .gloam: "Gloam"
        case .nova: "Nova"
        }
    }
    var isAdult: Bool { [.beacon, .ember, .moonmoth, .gloam, .nova].contains(self) }
    var blurb: String {
        switch self {
        case .egg: "Warm to the touch. Something is glowing in there."
        case .spark: "Newly lit. Mostly naps and wobbles."
        case .wick: "Curious about everything, especially crumbs."
        case .flicker: "Long ears, big opinions."
        case .beacon: "Raised with steady care. Bright enough to read by."
        case .ember: "Raised on games. Never quite sits still."
        case .moonmoth: "Raised on quiet focus. Keeps you company late."
        case .gloam: "Raised a little wild. Scruffy, and fond of you anyway."
        case .nova: "Almost nobody has seen one. Raised nearly perfectly."
        }
    }
}

enum Coat: String, Codable, CaseIterable {
    case dusk, fern, petal, tide, soot, aurora
    var title: String { rawValue.capitalized }
    var ramp: Ramp {
        switch self {
        case .dusk: Ramp(hi: 0xA79BF0, mid: 0x7C6FD6, lo: 0x5A4DB0, deep: 0x43388A)
        case .fern: Ramp(hi: 0xA8DE8E, mid: 0x6DB56B, lo: 0x458C58, deep: 0x2F6A48)
        case .petal: Ramp(hi: 0xFFB9CF, mid: 0xEE86AC, lo: 0xC75F8D, deep: 0x97426F)
        case .tide: Ramp(hi: 0x8FE3E6, mid: 0x4DB6C6, lo: 0x318AA6, deep: 0x23647F)
        case .soot: Ramp(hi: 0x8B90A6, mid: 0x5D6178, lo: 0x434659, deep: 0x2F3142)
        case .aurora: Ramp(hi: 0xC8FFE4, mid: 0x7FE0CF, lo: 0x8C8BE8, deep: 0x7152B8)
        }
    }
    var belly: RGB {
        switch self {
        case .dusk: 0xE4DEFF
        case .fern: 0xF1F8CF
        case .petal: 0xFFF0EC
        case .tide: 0xE2FBF3
        case .soot: 0xCFD3E0
        case .aurora: 0xFFF6DA
        }
    }
    var outline: RGB { mix(ramp.deep, 0x120E26, 0.62) }
}

enum Hat: String, Codable, CaseIterable {
    case party, beanie, crown, bow, headphones, flower, wizard, shades, scarf, halo, toadstool, goggles, antlers, topper, bandana
    var title: String { self == .shades ? "Sunglasses" : rawValue.capitalized }
    /// Where it goes. He can wear one thing in each place.
    enum Slot: Int, CaseIterable { case neck, ears, head, face, clip
        var title: String { switch self { case .neck: "neck"; case .ears: "ears"; case .head: "hat"; case .face: "eyes"; case .clip: "clip" } }
    }
    var slot: Slot {
        switch self {
        case .scarf: .neck
        case .headphones: .ears
        case .shades, .goggles: .face
        case .bow, .flower: .clip
        default: .head
        }
    }
    /// Back to front, so each piece sits on top of the one it should.
    static func dressed(_ worn: [Hat]) -> [Hat] { worn.sorted { $0.slot.rawValue < $1.slot.rawValue } }
    var price: Int {
        switch self {
        case .bow: 40
        case .flower: 45
        case .party: 60
        case .bandana: 70
        case .toadstool: 110
        case .goggles: 140
        case .antlers: 180
        case .topper: 260
        case .beanie: 80
        case .scarf: 90
        case .shades: 120
        case .headphones: 160
        case .wizard: 220
        case .halo: 320
        case .crown: 400
        }
    }
}

enum Eyes { case open, closed, happy, wide, sad, sleepy, dizzy }
enum Mouth { case smile, grin, flat, frown, chew, small }

enum Mood: String {
    case radiant, content, hungry, bored, tired, grubby, sick, lonely, asleep, dim
    var glow: RGB {
        switch self {
        case .radiant: 0xFFE27A
        case .content: 0xFFC65C
        case .hungry: 0xFF8A4A
        case .bored: 0xC9B6FF
        case .tired: 0x7FB2FF
        case .grubby: 0xC2A35A
        case .sick: 0x9CDB5A
        case .lonely: 0x8AA4D6
        case .asleep: 0x5E7BD0
        case .dim: 0x6C6A80
        }
    }
    /// Short enough for the paper name tag.
    func tag(egg: Bool) -> String {
        if egg { return "Keep me warm" }
        return switch self {
        case .radiant: "So happy"
        case .content: "Content"
        case .hungry: "Hungry"
        case .bored: "Play with me"
        case .tired: "Worn out"
        case .grubby: "Needs a bath"
        case .sick: "Feeling ill"
        case .lonely: "Missed you"
        case .asleep: "Asleep"
        case .dim: "Gone dim"
        }
    }
    var label: String {
        switch self {
        case .radiant: "Glowing with joy"
        case .content: "Content"
        case .hungry: "Hungry"
        case .bored: "Wants to play"
        case .tired: "Worn out"
        case .grubby: "Needs a wash"
        case .sick: "Feeling ill"
        case .lonely: "Misses you"
        case .asleep: "Asleep"
        case .dim: "Gone dim. Needs some care"
        }
    }
}

struct Pose {
    var t = 0.0                 // seconds, drives idle sway
    var stride = 0.0            // walk phase in radians, 0 when standing
    var walking = false
    var squash = 0.0            // + is squashed flat, - is stretched tall
    var lift = 0.0              // pixels off the ground
    var eyes = Eyes.open
    var mouth = Mouth.smile
    var lookX = 0.0, lookY = 0.0 // -1...1
    var flip = false
    var blush = false
    var dangling = false        // being carried
    var glow: RGB = 0xFFC65C
    var glowPower = 1.0
    var grime = 0.0
}

enum GlimArt {
    static let size = 76
    static let footY = 68

    /// Bob of the whole body, shared by anything that has to sit on the pet.
    private static func breathe(_ t: Double) -> Double { sin(t * 2.1) * 0.5 }

    static func draw(_ form: Form, _ coat: Coat, hat: Hat?, _ p: Pose, custom: PixelCanvas? = nil) -> PixelCanvas { draw(form, coat, wear: hat.map { [$0] } ?? [], p, custom: custom) }
    static func draw(_ form: Form, _ coat: Coat, wear: [Hat], _ p: Pose, custom: PixelCanvas? = nil) -> PixelCanvas {
        let c = PixelCanvas(size, size)
        if let custom, form != .egg { drawCustom(c, custom, wear, p); return finish(c, p) }
        if form == .egg { drawEgg(c, coat, p); return finish(c, p) }

        let r = coat.ramp, ink = coat.outline
        let cx = Double(size) / 2, foot = Double(footY) - p.lift
        // head radius, body radius, ear length
        let (hx, hy, bx, by, ear): (Double, Double, Double, Double, Double) = switch form {
        case .spark: (9, 8, 6, 4, 2)
        case .wick: (11, 9.5, 7.5, 6, 7)
        case .flicker: (11.5, 10, 8, 8, 14)
        case .beacon: (13, 11, 10, 10, 13)
        case .ember: (13, 10.5, 9, 9, 13)
        case .moonmoth: (13, 11, 9, 10, 8)
        case .gloam: (13.5, 11, 10.5, 9.5, 11)
        default: (13, 11, 10, 10, 14)
        }
        let sq = p.squash
        let wide = 1 + sq * 0.22, tall = 1 - sq * 0.25
        let bob = p.walking ? abs(sin(p.stride)) * 1.6 : breathe(p.t)
        let bodyY = foot - 2 - by * tall
        let headY = bodyY - (by * 0.55 + hy * 0.72) * tall - bob
        let HX = hx * wide, HY = hy * tall

        // Wings sit behind everything.
        if form == .moonmoth || form == .nova {
            let flap = sin(p.t * (p.lift > 1 || p.walking ? 16 : 2.4)) * 3
            for s in [-1.0, 1.0] {
                let wx = cx + s * 6, wy = bodyY - 3
                let outer = form == .nova ? RGB(0xFFD98A) : r.hi
                let inner = form == .nova ? RGB(0xFFF4CF) : coat.belly
                c.poly([(wx, wy), (wx + s * 17, wy - 13 - flap), (wx + s * 22, wy - 4 - flap), (wx + s * 13, wy + 4)], outer)
                c.poly([(wx, wy + 1), (wx + s * 13, wy + 4), (wx + s * 14, wy + 11 + flap * 0.5), (wx + s * 5, wy + 8)], r.lo)
                c.ellipse(wx + s * 15, wy - 6 - flap * 0.8, 3.4, 3.4, inner)
                c.ellipse(wx + s * 15, wy - 6 - flap * 0.8, 1.6, 1.6, r.deep)
            }
        }

        // Lantern tail: a curve from the rump, up and over.
        var bulb = (cx - 1, headY - HY - 6)
        if form == .spark {
            let sway = sin(p.t * 2.6) * 1.5
            bulb = (cx + sway, headY - HY - 5)
            c.line(cx, headY - HY + 1, bulb.0, bulb.1, r.lo, width: 2)
        } else {
            let reach = form == .wick ? 13.0 : 20.0
            let rise = form == .wick ? 17.0 : form == .flicker ? 27.0 : 33.0
            let sway = sin(p.t * 1.9) * 2 + (p.walking ? sin(p.stride) * 2 : 0)
            let a = (cx - bx * 0.6, foot - 5), b = (cx - reach - 10, foot - 5), e = (cx - reach + sway, foot - rise)
            var last = a
            for i in 1...18 {
                let t = Double(i) / 18, u = 1 - t
                let pt = (u * u * a.0 + 2 * u * t * b.0 + t * t * e.0, u * u * a.1 + 2 * u * t * b.1 + t * t * e.1)
                c.line(last.0, last.1, pt.0, pt.1, t > 0.55 ? r.lo : r.mid, width: t < 0.4 ? 4 : 3)
                last = pt
            }
            bulb = (e.0, e.1 - 3)
        }

        // Ears.
        let earSway = sin(p.t * 1.7) * 1.2 + (p.walking ? sin(p.stride * 2) * 1.5 : 0) + (p.dangling ? -3 : 0)
        let droop = p.eyes == .sad || p.eyes == .sleepy || p.eyes == .closed ? 5.0 : 0
        for s in [-1.0, 1.0] {
            let ex = cx + s * HX * 0.62, ey = headY - HY * 0.55
            switch form {
            case .spark:
                c.ellipse(ex, ey - 2, 2.5, 3, r.mid)
            case .moonmoth:
                // Feathered antennae.
                let tip = (ex + s * (7 + earSway * 0.4), ey - 13 + droop)
                c.line(ex, ey, tip.0, tip.1, r.lo, width: 2)
                for k in 1...4 {
                    let q = Double(k) / 4
                    let mx = ex + (tip.0 - ex) * q, my = ey + (tip.1 - ey) * q
                    c.line(mx, my, mx + s * 4, my + 1, r.hi)
                    c.line(mx, my, mx - s * 3, my - 2, r.hi)
                }
            case .ember:
                // Flame ears, three licks each.
                let f = sin(p.t * 9 + s) * 1.2
                c.poly([(ex - 5, ey + 4), (ex + s * 2 - 4, ey - 7 + droop), (ex, ey - 4), (ex + s * 5, ey - ear - f + droop), (ex + s * 5 + 2, ey - 5), (ex + s * 8, ey - 7 + f + droop), (ex + 5, ey + 5)], 0xF2703D)
                c.poly([(ex - 2, ey + 3), (ex + s * 4, ey - 7 - f + droop), (ex + 3, ey + 3)], 0xFFCB5E)
            case .gloam:
                // Notched bat ears.
                c.poly([(ex - 5, ey + 4), (ex + s * 8, ey - ear + droop), (ex + s * 7, ey - 5 + droop), (ex + s * 10, ey - 3 + droop), (ex + 5, ey + 5)], r.mid)
                c.poly([(ex - 2, ey + 2), (ex + s * 6, ey - ear + 5 + droop), (ex + 2, ey + 3)], r.deep)
            default:
                // Long soft leaf ears that fold over at the tips.
                let lean = form == .flicker ? 5.0 : 3.0
                let tip = (ex + s * (lean + 4) + earSway * s, ey - ear + droop)
                c.poly([(ex - 4.5, ey + 4), (ex - 4 + s * lean * 0.6, ey - ear * 0.6 + droop * 0.6), tip, (ex + 4 + s * lean * 0.6, ey - ear * 0.45 + droop * 0.6), (ex + 4.5, ey + 4)], r.mid)
                c.poly([(ex - 1.5, ey + 2), (ex + s * lean * 0.8, ey - ear * 0.7 + droop), (ex + 2 + s * 2, ey + 2)], mix(coat.belly, r.hi, 0.3))
            }
        }

        // Feet, then body.
        let step = p.walking ? sin(p.stride) * 3 : 0
        let liftA = p.walking ? max(0, cos(p.stride)) * 2 : 0, liftB = p.walking ? max(0, -cos(p.stride)) * 2 : 0
        let hang = p.dangling ? 3.0 : 0
        if form != .spark || p.dangling || p.walking {
            c.ellipse(cx - bx * 0.5 + step, foot - 1.5 - liftA + hang, 3.6, 2.4, r.lo)
            c.ellipse(cx + bx * 0.5 - step, foot - 1.5 - liftB + hang, 3.6, 2.4, r.lo)
        }
        c.ball(cx, bodyY, bx * wide, by * tall, r)
        c.ellipse(cx + 1, bodyY + 1.5, bx * 0.58 * wide, by * 0.66 * tall, coat.belly)
        if form == .gloam {
            for k in 0..<4 { c.poly([(cx - 7 + Double(k) * 4, bodyY - 3), (cx - 5 + Double(k) * 4, bodyY + 3), (cx - 3 + Double(k) * 4, bodyY - 3)], r.mid) }
        }
        if form == .beacon || form == .nova {
            // Collar bell for the well cared for.
            c.rect(Int(cx - bx * 0.7), Int(bodyY - by * tall * 0.62), Int(bx * 1.4), 2, 0xE9B44C)
            c.ellipse(cx + 1, bodyY - by * tall * 0.62 + 2.5, 2.2, 2.2, 0xFFE08A)
        }

        // Head.
        c.ball(cx, headY, HX, HY, r)
        if form == .ember {
            c.poly([(cx - 3, headY - HY + 2), (cx + sin(p.t * 10) * 1.2, headY - HY - 7), (cx + 4, headY - HY + 2)], 0xF2703D)
        }
        if form == .gloam {
            c.poly([(cx - HX + 2, headY), (cx - HX - 4, headY + 4), (cx - HX + 3, headY + 6)], r.mid)
            c.poly([(cx + HX - 2, headY), (cx + HX + 4, headY + 4), (cx + HX - 3, headY + 6)], r.mid)
            c.poly([(cx - 4, headY - HY + 2), (cx - 1, headY - HY - 4), (cx + 1, headY - HY), (cx + 4, headY - HY - 3), (cx + 5, headY - HY + 3)], r.mid)
        }
        if form == .nova || form == .moonmoth {
            let mark: RGB = form == .nova ? 0xFFF1B8 : coat.belly
            c.ellipse(cx + 1, headY - HY * 0.55, 2.6, 2.6, mark)
            if form == .moonmoth { c.ellipse(cx + 2.4, headY - HY * 0.6, 2.2, 2.2, r.mid) }
        }

        // Paws.
        if form != .spark {
            let wave = p.walking ? sin(p.stride) * 2 : 0
            c.ellipse(cx - bx * 0.82, bodyY - 1 + wave, 2.3, 3, r.mid)
            c.ellipse(cx + bx * 0.82, bodyY - 1 - wave, 2.3, 3, r.mid)
        }

        if p.grime > 0.05 {
            let spots: [(Double, Double)] = [(-7, 2), (5, -5), (-2, 12), (8, 4), (-9, -3), (3, 15)]
            for s in spots.prefix(Int((p.grime * 6).rounded(.up))) { c.ellipse(cx + s.0, headY + s.1, 1.8, 1.3, 0x6B5638, 0.8) }
        }

        c.outline(ink)
        face(c, cx: cx + 2, cy: headY + 1.5, gap: HX * 0.46, big: form != .spark, p, coat)
        for hat in Hat.dressed(wear) { drawHat(c, hat, cx: cx, top: headY - HY, headY: headY, hx: HX, hy: HY, neckY: bodyY - by * tall * 0.7) }

        // The bulb is drawn last so its light lands on the fur.
        let bx0 = bulb.0, by0 = bulb.1
        let pulse = 0.85 + sin(p.t * 2.3) * 0.15
        c.ellipse(bx0, by0, form == .spark ? 3.4 : 4.4, form == .spark ? 3.4 : 4.4, ink)
        c.ellipse(bx0, by0, form == .spark ? 2.6 : 3.5, form == .spark ? 2.6 : 3.5, mix(0x3A3750, p.glow, p.glowPower * pulse))
        c.ellipse(bx0 - 0.8, by0 - 0.9, 1.5, 1.5, mix(0x5A5772, 0xFFFBE6, p.glowPower))
        if p.glowPower > 0.2 { underGlow(c, bx0, by0, form == .spark ? 9 : 13, p.glow, 0.5 * p.glowPower * pulse) }
        return finish(c, p)
    }

    /// Fills only the empty pixels around a light, so fur colours stay true.
    private static func underGlow(_ c: PixelCanvas, _ gx: Double, _ gy: Double, _ r: Double, _ col: RGB, _ s: Double) {
        let halo = PixelCanvas(c.w, c.h)
        halo.glow(gx, gy, r, col, s)
        for i in 0..<c.px.count where c.px[i] >> 24 == 0 { c.px[i] = halo.px[i] }
    }

    private static func finish(_ c: PixelCanvas, _ p: Pose) -> PixelCanvas {
        guard p.flip else { return c }
        let o = PixelCanvas(c.w, c.h)
        o.blit(c, 0, 0, flip: true)
        return o
    }

    private static func face(_ c: PixelCanvas, cx: Double, cy: Double, gap: Double, big: Bool, _ p: Pose, _ coat: Coat) {
        let ink: RGB = 0x1B1533
        let lx = p.lookX * 1.4, ly = p.lookY * 1.2
        for s in [-1.0, 1.0] {
            let ex = Int((cx + s * gap + lx).rounded()), ey = Int((cy + ly).rounded())
            switch p.eyes {
            case .open, .wide:
                let h = p.eyes == .wide ? 6 : big ? 5 : 4, w = big || p.eyes == .wide ? 4 : 3
                c.rect(ex - w / 2, ey - h / 2 + 1, w, h - 2, ink)
                c.rect(ex - w / 2 + 1, ey - h / 2, max(1, w - 2), h, ink)
                c.set(ex - w / 2 + 1, ey - h / 2 + 1, 0xFFFFFF)
                if w > 3 { c.set(ex + 1 - w / 2 + 1, ey - h / 2 + 1, 0xFFFFFF); c.set(ex + w / 2 - 2, ey + h / 2 - 1, 0x8F83D8) }
            case .closed:
                c.rect(ex - 2, ey + 1, 4, 1, ink); c.set(ex - 3, ey, ink); c.set(ex + 2, ey, ink)
            case .happy:
                c.rect(ex - 1, ey - 1, 2, 1, ink); c.rect(ex - 2, ey, 1, 2, ink); c.rect(ex + 1, ey, 1, 2, ink)
            case .sad:
                c.rect(ex - 1, ey - 1, 3, 4, ink); c.set(ex, ey, 0xFFFFFF)
                c.set(ex - Int(s) * 2, ey - 3, ink); c.set(ex - Int(s), ey - 4, ink)
            case .sleepy:
                c.rect(ex - 2, ey, 4, 1, ink); c.rect(ex - 1, ey + 1, 2, 2, ink)
            case .dizzy:
                for k in -1...1 { c.set(ex + k, ey + k, ink); c.set(ex - k, ey + k, ink) }
            }
            if p.blush || p.eyes == .happy {
                c.rect(Int((cx + s * (gap + 2.5)).rounded()) - 1, Int(cy) + 3, 3, 2, 0xFF8FA8, 0.75)
            }
        }
        let mx = Int((cx + lx * 0.6).rounded()), my = Int((cy + ly * 0.5).rounded()) + (big ? 4 : 3)
        // The :3
        func cat() {
            let dots = big ? [(-3, 0), (-2, 1), (-1, 1), (0, 0), (1, 1), (2, 1), (3, 0)] : [(-2, 0), (-1, 1), (0, 0), (1, 1), (2, 0)]
            for (x, y) in dots { c.set(mx + x, my + y, ink) }
        }
        switch p.mouth {
        case .smile: cat()
        case .grin:
            c.rect(mx - 1, my + 1, 3, 3, 0xE5566D); c.rect(mx - 1, my + 4, 3, 1, ink)
            for y in 2...3 { c.set(mx - 2, my + y, ink); c.set(mx + 2, my + y, ink) }
            cat()
        case .flat: c.rect(mx - 1, my + 1, 3, 1, ink)
        case .frown: c.set(mx - 2, my + 2, ink); c.rect(mx - 1, my + 1, 2, 1, ink); c.set(mx + 1, my + 2, ink)
        case .chew: if Int(p.t * 7) % 2 == 0 { c.rect(mx - 2, my, 4, 3, ink); c.rect(mx - 1, my + 1, 2, 1, 0xE5566D) } else { c.rect(mx - 2, my + 1, 4, 1, ink) }
        case .small: c.rect(mx - 1, my, 2, 2, ink)
        }
        _ = coat
    }

    private static func drawEgg(_ c: PixelCanvas, _ coat: Coat, _ p: Pose) {
        let cx = Double(size) / 2 + sin(p.t * 9) * p.squash * 3
        let cy = Double(footY) - 13 - p.lift, r = coat.ramp
        c.ball(cx, cy, 10.5, 13, Ramp(hi: 0xFFFBEF, mid: mix(coat.belly, 0xFFF4DC, 0.4), lo: mix(coat.belly, r.mid, 0.4), deep: r.lo))
        for (dx, dy, s) in [(-4.0, -5.0, 2.0), (4, -1, 2.6), (-5, 4, 1.8), (1, 7, 2.0), (3, -8, 1.4)] { c.ellipse(cx + dx, cy + dy, s, s, r.mid) }
        c.outline(coat.outline)
        underGlow(c, cx, cy, 19 + sin(p.t * 2) * 1.5, p.glow, 0.4 * p.glowPower)
    }

    private static func drawCustom(_ c: PixelCanvas, _ art: PixelCanvas, _ wear: [Hat], _ p: Pose) {
        let bob = p.walking ? abs(sin(p.stride)) * 3 : breathe(p.t) + 0.5
        let dh = Int(Double(art.h) * (1 - p.squash * 0.25)), dw = Int(Double(art.w) * (1 + p.squash * 0.2))
        guard dw > 0, dh > 0 else { return }
        let left = (size - dw) / 2, top = footY - dh - Int(bob + p.lift)
        for y in 0..<dh { for x in 0..<dw {
            let s = art.px[min(art.h - 1, y * art.h / dh) * art.w + min(art.w - 1, x * art.w / dw)]
            c.set(left + x, top + y, s & 0xFFFFFF, Double(s >> 24) / 255)
        } }
        let hx = Double(dw) * 0.36
        for hat in Hat.dressed(wear) { drawHat(c, hat, cx: Double(size) / 2, top: Double(top), headY: Double(top) + Double(dh) * 0.35, hx: hx, hy: Double(dh) * 0.35, neckY: Double(top) + Double(dh) * 0.62) }
        if p.glowPower > 0.2 { underGlow(c, Double(size) / 2, Double(footY) - Double(dh) / 2, Double(dh) * 0.75, p.glow, 0.35 * p.glowPower) }
    }

    static func drawHat(_ c: PixelCanvas, _ hat: Hat?, cx: Double, top: Double, headY: Double, hx: Double, hy: Double, neckY: Double) {
        guard let hat else { return }
        let x = Int(cx), y = Int(top), ink: RGB = 0x1B1533, under = c.px
        switch hat {
        case .party:
            c.poly([(cx - 7, top + 3), (cx + 1, top - 13), (cx + 8, top + 3)], ink)
            c.poly([(cx - 5, top + 2), (cx + 1, top - 10), (cx + 6, top + 2)], 0xF25C8A)
            c.line(cx - 3, top, cx + 4, top - 2, 0xFFE27A, width: 2); c.line(cx - 1, top - 5, cx + 3, top - 6, 0x7FE0CF)
            c.ellipse(cx + 1, top - 12, 2.5, 2.5, 0xFFE27A)
        case .beanie:
            c.ellipse(cx, top + 2, hx * 0.82 + 1, 8, ink); c.ellipse(cx, top + 2, hx * 0.82, 7, 0xD8484F)
            c.rect(x - Int(hx * 0.85), y + 3, Int(hx * 1.7), 4, ink); c.rect(x - Int(hx * 0.85) + 1, y + 4, Int(hx * 1.7) - 2, 2, 0xFFF1DC)
            c.ellipse(cx, top - 6, 3, 3, 0xFFF1DC)
        case .crown:
            c.poly([(cx - 8, top + 4), (cx - 9, top - 7), (cx - 4, top - 2), (cx, top - 10), (cx + 4, top - 2), (cx + 9, top - 7), (cx + 8, top + 4)], ink)
            c.poly([(cx - 7, top + 3), (cx - 7, top - 4), (cx - 4, top), (cx, top - 7), (cx + 4, top), (cx + 7, top - 4), (cx + 7, top + 3)], 0xFFCB45)
            c.rect(x - 1, y, 2, 2, 0xE5566D); c.rect(x - 5, y + 1, 1, 1, 0x7FE0CF); c.rect(x + 4, y + 1, 1, 1, 0x7FE0CF)
        case .bow:
            let bx = cx + hx * 0.5, by = top + 2
            c.poly([(bx, by), (bx - 8, by - 5), (bx - 8, by + 5)], ink); c.poly([(bx, by), (bx + 8, by - 5), (bx + 8, by + 5)], ink)
            c.poly([(bx, by), (bx - 7, by - 4), (bx - 7, by + 4)], 0xF2527D); c.poly([(bx, by), (bx + 7, by - 4), (bx + 7, by + 4)], 0xF2527D)
            c.ellipse(bx, by, 2.2, 2.2, 0xFFB3C7)
        case .headphones:
            for k in -Int(hx)...Int(hx) {
                let q = Double(k) / hx, yy = top - 2 + (1 - (1 - q * q).squareRoot()) * hy
                c.rect(x + k, Int(yy) - 1, 1, 3, 0x2B2B3D)
            }
            for s in [-1.0, 1.0] { c.ellipse(cx + s * hx, headY + 1, 3.6, 5, ink); c.ellipse(cx + s * hx, headY + 1, 2.4, 3.8, 0x4FC3D9) }
        case .flower:
            let fx = cx + hx * 0.55, fy = top + 2
            c.ellipse(fx, fy, 6, 6, ink)
            for k in 0..<5 { let a = Double(k) * 1.2566 - 1.57; c.ellipse(fx + cos(a) * 3, fy + sin(a) * 3, 2.3, 2.3, 0xFFF1F5) }
            c.ellipse(fx, fy, 1.9, 1.9, 0xFFC240)
        case .wizard:
            c.poly([(cx - 9, top + 2), (cx - 1, top - 12), (cx + 7, top - 17), (cx + 4, top - 9), (cx + 9, top + 2)], ink)
            c.poly([(cx - 7, top + 1), (cx, top - 11), (cx + 5, top - 15), (cx + 3, top - 8), (cx + 7, top + 1)], 0x3D4FA8)
            c.ellipse(cx, top + 3, hx + 2, 3.2, ink); c.ellipse(cx, top + 2.6, hx + 1, 2.2, 0x3D4FA8)
            c.rect(x - 2, y - 4, 2, 2, 0xFFE27A); c.rect(x + 2, y - 8, 1, 1, 0xFFE27A); c.rect(x + 3, y - 2, 1, 1, 0xFFE27A)
        case .shades:
            let ey = Int(headY) + 1
            c.rect(x - Int(hx) + 2, ey - 2, Int(hx * 2) - 2, 1, ink)
            for s in [-1, 1] {
                let ex = x + 2 + s * Int(hx * 0.46)
                c.rect(ex - 4, ey - 2, 8, 5, ink); c.rect(ex - 3, ey + 3, 6, 1, ink); c.line(Double(ex) - 2, Double(ey) + 1, Double(ex), Double(ey) - 1, 0x7C88C8)
            }
        case .scarf:
            let sy = Int(neckY) + 3
            c.rect(x - Int(hx * 0.72) - 1, sy - 2, Int(hx * 1.44) + 2, 6, ink)
            c.rect(x - Int(hx * 0.72), sy - 1, Int(hx * 1.44), 4, 0x2FA58C)
            for k in stride(from: -Int(hx * 0.72) + 1, to: Int(hx * 0.72), by: 5) { c.rect(x + k, sy - 1, 2, 4, 0xF6E7C1) }
            c.rect(x + 4, sy + 3, 6, 8, ink); c.rect(x + 5, sy + 3, 4, 7, 0x2FA58C); c.rect(x + 5, sy + 7, 4, 2, 0xF6E7C1)
        case .toadstool:
            c.ellipse(cx, top + 2, hx * 0.95 + 1, 9, ink); c.ellipse(cx, top + 2, hx * 0.95, 8, 0xE5483A); for yy in (y + 4)..<(y + 13) { for xx in (x - Int(hx) - 2)..<(x + Int(hx) + 3) where yy >= 0 && yy < c.h && xx >= 0 && xx < c.w { c.px[yy * c.w + xx] = under[yy * c.w + xx] } }
            c.rect(x - Int(hx * 0.9), y + 3, Int(hx * 1.8), 2, ink); c.rect(x - Int(hx * 0.8), y + 3, Int(hx * 1.6), 1, 0xF7ECCB)
            for (dx, dy, r) in [(-6.0, 0.0, 1.8), (0, -3, 2.2), (6, 0, 1.6)] { c.ellipse(cx + dx, top + dy, r, r, 0xFFFDF4) }
        case .goggles:
            c.rect(x - Int(hx * 0.9), y + 2, Int(hx * 1.8), 3, 0x5A3B28)
            for s in [-1.0, 1.0] { c.ellipse(cx + s * 5, top + 3, 5, 4.6, ink); c.ellipse(cx + s * 5, top + 3, 4, 3.6, Ink.brass); c.ellipse(cx + s * 5, top + 3, 2.8, 2.5, 0x8FD3E0); c.set(Int(cx + s * 5) - 1, y + 1, 0xFFFFFF) }
        case .antlers:
            for s in [-1.0, 1.0] { for (w, col) in [(4, ink), (2, RGB(0xC99A6B))] { c.line(cx + s * 4, top + 2, cx + s * 8, top - 10, col, width: w); c.line(cx + s * 6, top - 4, cx + s * 12, top - 7, col, width: w); c.line(cx + s * 8, top - 10, cx + s * 5, top - 14, col, width: w) } }
            c.ellipse(cx + 8, top - 10, 1.6, 1.6, 0xE5483A)
        case .topper:
            c.rect(x - 7, y - 13, 15, 16, ink); c.rect(x - 6, y - 12, 13, 14, 0x3B3F5C); c.rect(x - 5, y - 12, 2, 12, 0x6A70A0); c.rect(x - 6, y - 3, 13, 3, 0xD8503F); c.ellipse(cx, top + 3, hx * 0.85 + 1, 2.8, ink); c.ellipse(cx, top + 2.6, hx * 0.85, 1.8, 0x3B3F5C)
        case .bandana:
            for yy in y..<(y + 7) { for xx in 0..<c.w where c.alpha(xx, yy) > 200 && abs(Double(xx) - cx) < hx * 0.98 { c.set(xx, yy, yy == y + 6 ? ink : (xx + yy * 2) % 7 == 0 ? 0xFFF1DC : 0x2F7F9A) } }
            c.poly([(cx + hx * 0.8, top + 4), (cx + hx * 0.8 + 8, top), (cx + hx * 0.8 + 7, top + 9)], ink); c.poly([(cx + hx * 0.8 + 1, top + 4), (cx + hx * 0.8 + 7, top + 2), (cx + hx * 0.8 + 6, top + 7)], 0x2F7F9A)
        case .halo:
            for k in 0..<40 {
                let a = Double(k) / 40 * 6.283
                c.rect(Int(cx + cos(a) * 9), Int(top - 8 + sin(a) * 2.6), 2, 1, 0xFFEFA8)
            }
        }
    }
}
