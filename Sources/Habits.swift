import Foundation

/// The little things Glim does with himself out on the desktop. Each one is a few
/// seconds long, has its own props, and can be asked for by name.
enum Habit: String, CaseIterable {
    case campfire, book, paint, kite, bubbles, tea, ukulele, telescope, raincloud, snowman, box, laptop, juggle, yoyo, butterfly, flower, sign, nap, stretch, sneeze, scratch, sit, fishing, bowl, hiccups
    case wave, yawn, loaf, chase, peekaboo, blep, daydream, mirror, squish

    var title: String {
        switch self {
        case .campfire: "Toast a marshmallow"; case .book: "Read a book"; case .paint: "Paint a picture"; case .kite: "Fly a kite"; case .bubbles: "Blow bubbles"
        case .tea: "Have some tea"; case .ukulele: "Play the ukulele"; case .telescope: "Look at the stars"; case .raincloud: "Get rained on"; case .snowman: "Build a snowman"
        case .box: "Sit in a box"; case .laptop: "Do some work"; case .juggle: "Juggle"; case .yoyo: "Play with a yo-yo"; case .butterfly: "Meet a butterfly"
        case .flower: "Grow you a flower"; case .sign: "Hold up a sign"; case .nap: "Take a nap"; case .stretch: "Stretch"; case .sneeze: "Sneeze"; case .scratch: "Scratch an itch"
        case .sit: "Dangle his legs"; case .fishing: "Go fishing"; case .bowl: "Ask for food"; case .hiccups: "Get the hiccups"
        case .wave: "Wave hello"; case .yawn: "Yawn"; case .loaf: "Be a loaf"; case .chase: "Chase his tail"; case .peekaboo: "Play peekaboo"
        case .blep: "Blep"; case .daydream: "Daydream"; case .mirror: "Admire himself"; case .squish: "Squish his cheeks"
        }
    }
    var length: Double {
        switch self {
        case .stretch: 2.8; case .sneeze: 2.4; case .hiccups: 7.5; case .scratch: 3; case .bowl, .sign: 7; case .yoyo, .juggle, .bubbles: 10
        case .wave, .squish: 3.4; case .yawn: 3.8; case .blep: 6; case .chase: 5; case .peekaboo: 7.2; case .mirror: 7; case .daydream: 9
        case .snowman, .paint, .nap: 16; case .campfire, .fishing, .box, .raincloud, .butterfly: 14; default: 12
        }
    }
    /// These hang over an edge, so they need a window to sit on.
    var needsLedge: Bool { self == .sit || self == .fishing }
    var line: String? {
        switch self {
        case .campfire: "Golden. Not burnt. Golden."; case .book: "Shh. Good bit."; case .paint: "Don't look yet!"; case .kite: "Higher! Higher!"; case .tea: "Pinky out. I have no pinky."
        case .ukulele: "This one's about soup."; case .telescope: "I can see my house from here."; case .raincloud: "Why only me?"; case .snowman: "He needs a hat."; case .box: "It fits. I fit."
        case .laptop: "Very busy. Typing things."; case .butterfly: "Nobody move."; case .flower: "This is for you."; case .sneeze: "Ah... ah..."; case .fishing: "Any bites down there?"; case .bowl: "It's empty. Look. Empty."
        case .sit: "Nice view up here."; case .hiccups: "Hic!"
        case .wave: "Hi hi hi!"; case .loaf: "I am bread now."; case .chase: "I'll get it this time!"; case .peekaboo: "Where did Glim go?"; case .mirror: "Who's this cutie? Oh. Me."; case .daydream: "Mmm..."; default: nil
        }
    }

    // MARK: Acting

    func pose(_ p: inout Pose, _ a: Double, _ t: Double) {
        p.walking = false; let L = length
        switch self {
        case .campfire: p.lookX = 1; p.lookY = 0.4; if a > L - 3 { p.eyes = .happy; p.mouth = .chew } else { p.mouth = .smile }
        case .book: p.lookX = sin(a * 1.8) * 0.6 + 0.4; p.lookY = 1; p.mouth = a.truncatingRemainder(dividingBy: 5) > 4 ? .small : .smile
        case .paint: p.lookX = 1; p.lookY = -0.2; p.mouth = .flat; if a > L - 2.5 { p.eyes = .happy; p.mouth = .grin; p.blush = true }
        case .kite: p.lookX = 1; p.lookY = -1; p.mouth = .grin
        case .bubbles: p.lookX = 1; p.lookY = -0.5; p.mouth = a.truncatingRemainder(dividingBy: 2) < 1.1 ? .small : .grin
        case .tea: let sip = a.truncatingRemainder(dividingBy: 4) > 2.6; p.eyes = sip ? .closed : p.eyes; p.mouth = .smile; p.lookX = 0.6; p.lookY = 0.6; p.blush = sip
        case .ukulele: p.eyes = .happy; p.mouth = a.truncatingRemainder(dividingBy: 1.4) < 0.8 ? .grin : .small; p.squash += sin(a * 7) * 0.08; p.blush = true
        case .telescope: p.eyes = a.truncatingRemainder(dividingBy: 5) > 4 ? .wide : .closed; p.mouth = .small; p.lookX = 1; p.lookY = -1
        case .raincloud: p.lookY = -1; p.lookX = 0; if a < 5 { p.eyes = .sad; p.mouth = .frown } else { p.mouth = .smile; p.eyes = a > 6 ? .happy : .open }
        case .snowman: p.lookX = 1; p.lookY = 0.2; p.squash += a < L - 4 ? sin(a * 9) * 0.1 : 0; if a > L - 3.5 { p.eyes = .happy; p.mouth = .grin; p.blush = true }
        case .box: p.mouth = .smile; p.lookY = 0
        case .laptop: p.lookX = 1; p.lookY = 0.6; p.mouth = .flat; p.squash += sin(a * 22) * 0.03; if a > L - 2 { p.eyes = .happy; p.mouth = .grin }
        case .juggle: p.lookX = sin(a * 5) * 0.8; p.lookY = -1; p.mouth = .grin; if a > L - 1.6 { p.eyes = .wide; p.mouth = .small }
        case .yoyo: p.lookX = 1; p.lookY = sin(a * 4); p.mouth = .smile
        case .butterfly: let b = Habits.fly(a); p.lookX = max(-1, min(1, b.0 / 25)); p.lookY = a > 6 && a < 10.5 ? -1 : max(-1, min(1, b.1 / 25)); p.mouth = a > 6 && a < 10.5 ? .small : .smile; if a > 6, a < 10.5 { p.eyes = .wide }; if a > 11 { p.eyes = .happy; p.mouth = .grin }
        case .flower: p.lookX = 1; p.lookY = 0.9; if a > 7 { p.eyes = .happy; p.mouth = .grin; p.blush = true }
        case .sign: p.eyes = a > 1 ? .happy : .open; p.mouth = .grin; p.blush = true
        case .nap: p.eyes = .closed; p.mouth = .smile; p.squash += 0.32 + sin(t * 1.6) * 0.08; p.glowPower = 0.5
        case .stretch: let q = sin(min(1, a / 2.4) * .pi); p.squash -= q * 0.55; p.eyes = .closed; p.mouth = .grin
        case .sneeze: if a < 1.4 { p.eyes = .closed; p.mouth = .small; p.squash -= a * 0.2; p.lookY = -1 } else { p.eyes = a < 1.7 ? .closed : .dizzy; p.mouth = a < 1.7 ? .grin : .small }
        case .scratch: p.eyes = .happy; p.mouth = .smile; p.squash += sin(a * 34) * 0.06
        case .sit: p.mouth = .smile; if a.truncatingRemainder(dividingBy: 6) > 4 { p.eyes = .happy }
        case .fishing: p.lookX = 1; p.lookY = 1; p.mouth = .flat; if a > L - 3 { p.eyes = .happy; p.mouth = .grin; p.lookY = -0.4 }
        case .bowl: p.eyes = .sad; p.mouth = a.truncatingRemainder(dividingBy: 2) < 1 ? .small : .frown
        case .hiccups:
            if a > 5.4 { p.eyes = a > 6.6 ? .happy : .closed; p.mouth = a > 6.6 ? .grin : .flat; p.squash -= a < 6.6 ? 0.18 : 0; p.blush = a < 6.6 } // holding his breath
            else if let h = Habits.hic.last(where: { $0 <= a }), a - h < 0.25 { p.eyes = .wide; p.mouth = .small; p.squash -= 0.25 } else { p.mouth = .flat }
        case .wave: p.paws = .wave; p.eyes = a > 0.4 ? .happy : .open; p.mouth = .grin; p.blush = true; p.lookX = 0; p.lookY = 0; p.perk = 1
        case .yawn:
            if a < 0.6 { p.eyes = .closed; p.mouth = .small }
            else if a < 2.3 { p.eyes = .squint; p.mouth = .yawn; p.paws = .cheer; p.squash -= sin(min(1, (a - 0.6) / 1.7) * .pi) * 0.3; p.perk = -1; p.blush = false }
            else { p.eyes = a < 3 ? .teary : .sleepy; p.mouth = .smile; p.squash += 0.08 }
        case .loaf: p.squash += 0.4 + sin(t * 1.4) * 0.03; p.paws = .hug; p.eyes = a.truncatingRemainder(dividingBy: 6) > 4.5 ? .closed : .smug; p.mouth = .smile; p.lookX = 0; p.lookY = 0.3; p.blush = a > 3
        case .chase:
            if a < L - 1.3 { p.flip = Int(a * 2.6) % 2 == 0 ? p.flip : !p.flip; p.lookX = -1; p.lookY = -0.3; p.eyes = .sparkle; p.mouth = .fang; p.walking = true; p.stride = a * 14 }
            else { p.eyes = .dizzy; p.mouth = .wobble; p.squash += 0.12 }
        case .peekaboo:
            let q = a.truncatingRemainder(dividingBy: 2.4)
            if q < 1.5 { p.paws = .cover; p.mouth = .smile; p.squash += 0.12 } else { p.paws = .cheer; p.eyes = .sparkle; p.mouth = .grin; p.blush = true; p.perk = 1; if q < 1.8 { p.mark = .bang } }
        case .blep:
            if a < L - 1.8 { p.eyes = .dots; p.mouth = .blep; p.lookX = 0; p.lookY = 0 }
            else if a < L - 1 { p.eyes = .wide; p.mouth = .blep; p.mark = .bang; p.perk = 1 }
            else { p.eyes = .squint; p.mouth = .smile; p.blush = true; p.mark = .sweat }
        case .daydream: p.lookX = 0.7; p.lookY = -1; p.eyes = a > L - 3 ? .sparkle : .happy; p.mouth = a > 4 && a < L - 3 ? .blep : .smile; p.blush = true; p.squash += sin(t * 1.5) * 0.04
        case .mirror:
            let k = Int(a / 1.6) % 4; p.lookX = 1; p.lookY = 0.1; p.eyes = [.sparkle, .smug, .heart, .wink][k]; p.mouth = [.smile, .fang, .grin, .smile][k]; p.blush = true; p.mark = k == 1 ? .shine : nil
        case .squish: p.paws = .cheeks; p.eyes = .squint; p.mouth = .smile; p.blush = true; p.squash += abs(sin(a * 6)) * 0.12; p.mark = a > 1.6 ? .love : nil
        }
    }
}

enum Habits {
    /// When each hiccup lands.
    static let hic = [0.6, 1.7, 2.4, 3.7, 4.5]
    /// Where the butterfly is, relative to the top of his head.
    static func fly(_ a: Double) -> (Double, Double) {
        let free = (sin(a * 1.7) * 34 + 6, -8 + sin(a * 2.9) * 14), k = a < 6 ? max(0, (a - 4.5) / 1.5) : a < 10.5 ? 1 : max(0, 1 - (a - 10.5) / 1.5)
        let up = a > 10.5 ? (a - 10.5) * 10 : 0
        return (free.0 * (1 - k) + 3 * k, free.1 * (1 - k) - 1 * k - up)
    }

    /// Draws him and everything he's holding. Props are drawn facing right, then mirrored if he isn't.
    static func draw(_ h: Habit, _ pet: Puppet, _ c: PixelCanvas, _ img: PixelCanvas, _ s: Save, _ fx: Double, _ fy: Double, _ tall: Double) {
        let a = pet.actAge, t = pet.t, L = h.length, r = s.coat.ramp, dark = Ink.dark
        let back = PixelCanvas(c.w, c.h), front = PixelCanvas(c.w, c.h), light = PixelCanvas(c.w, c.h), top = fy - tall
        var dy = 0.0, dx = 0.0, angle = 0.0
        func paw(_ l: PixelCanvas, _ x: Double, _ y: Double) { l.ellipse(fx + x, fy + y, 3.2, 3, s.coat.outline); l.ellipse(fx + x, fy + y, 2.2, 2, r.mid) }
        func I(_ v: Double) -> Int { Int(v.rounded()) }

        switch h {
        case .campfire:
            let x = fx + 33, f = sin(t * 13) * 1.5
            front.line(x - 8, fy - 1, x + 7, fy - 4, 0x7E4D2B, width: 3); front.line(x - 7, fy - 4, x + 8, fy - 1, 0x9A6238, width: 3)
            front.poly([(x - 6, fy - 4), (x - 5 + f, fy - 11), (x - 2, fy - 9), (x + f, fy - 18), (x + 3, fy - 9), (x + 6 - f, fy - 12), (x + 6, fy - 4)], 0xF2703D)
            front.poly([(x - 3, fy - 4), (x - f, fy - 12), (x + 4, fy - 4)], 0xFFD35E)
            let q = min(1, a / (L - 3)); if a < L - 3 { front.line(fx + 10, fy - 13, x - 6, fy - 19, 0xB98550); front.rect(I(x) - 8, I(fy) - 22, 6, 5, mix(0xFFFDF4, 0xC98645, q)); front.rect(I(x) - 8, I(fy) - 22, 6, 1, mix(0xFFFFFF, 0xE9B468, q)) }
            light.glow(x, fy - 9, 26 + f, 0xFFA84A, 0.4)
        case .book:
            let y = fy - 12, x = fx + 8, turn = a.truncatingRemainder(dividingBy: 2.6) / 0.5
            front.poly([(x - 11, y - 5), (x, y - 2), (x + 11, y - 5), (x + 11, y + 6), (x, y + 9), (x - 11, y + 6)], 0xA8443A)
            front.poly([(x - 9, y - 6), (x, y - 3), (x, y + 7), (x - 9, y + 4)], 0xFFF8E6); front.poly([(x, y - 3), (x + 9, y - 6), (x + 9, y + 4), (x, y + 7)], 0xF1E7CC)
            for k in 0..<3 { front.rect(I(x) - 7, I(y) - 2 + k * 3, 5, 1, 0xB9A98A); front.rect(I(x) + 2, I(y) - 2 + k * 3, 5, 1, 0xB9A98A) }
            if turn < 1 { let w = cos(turn * .pi) * 9; front.poly([(x, y - 3), (x + w, y - 8), (x + w, y + 3), (x, y + 7)], 0xFFFFFF) }
        case .paint:
            let x = I(fx) + 24, y = I(fy) - 38
            front.line(fx + 28, fy - 16, fx + 25, fy, 0x8A6142, width: 2); front.line(fx + 42, fy - 16, fx + 46, fy, 0x8A6142, width: 2); front.rect(x - 1, y + 19, 24, 2, 0x8A6142)
            front.rect(x, y, 22, 19, 0xFFFDF4)
            let pic = picture(Int(pet.actSeed * 4), s, t), done = Int(min(1, a / (L - 3)) * 20 * 17)
            for k in 0..<done { let j = (k * 197) % 340; front.set(x + 1 + j % 20, y + 1 + j / 20, pic.px[j] & 0xFFFFFF) }
            if a < L - 3 { let bx = fx + 19 + sin(a * 6) * 5, by = fy - 24 + cos(a * 4.3) * 7; front.line(fx + 11, fy - 13, bx, by, 0xB98550, width: 2); front.ellipse(bx + 1, by, 1.6, 1.6, [0xE5483A, 0xFFD74F, 0x4FA3D9][Int(a) % 3]) }
        case .kite:
            let x = fx + 34 + sin(a * 1.3) * 12, y = fy - 86 + sin(a * 2.1) * 8
            light.line(fx + 11, fy - 14, x, y + 4, 0xFFF8E6)
            front.poly([(x, y - 10), (x + 8, y - 1), (x, y + 12), (x - 8, y - 1)], 0xE5483A); front.poly([(x, y - 10), (x + 8, y - 1), (x, y - 1)], 0xFFD74F); front.poly([(x, y + 12), (x - 8, y - 1), (x, y - 1)], 0x4FA3D9)
            for k in 1...3 { let kx = x - Double(k) * 4 + sin(a * 6 + Double(k)) * 2, ky = y + 12 + Double(k) * 4; front.rect(I(kx), I(ky), 3, 2, k % 2 == 0 ? 0xFFD74F : 0xE5483A) }
        case .bubbles:
            front.line(fx + 11, fy - 12, fx + 17, fy - 20, 0xF2A3B8, width: 2); light.ellipse(fx + 19, fy - 23, 3.6, 3.6, 0xF2A3B8); light.ellipse(fx + 19, fy - 23, 2.2, 2.2, 0xCDEFFF)
            for k in 0..<5 { let q = (a * 0.22 + Double(k) * 0.2).truncatingRemainder(dividingBy: 1); guard a > Double(k) * 0.9 else { continue }
                let R = 3 + Double((k * 7) % 4), bx = fx + 22 + q * 28 + sin(q * 9 + Double(k)) * 4, by = fy - 24 - q * 55
                for i in 0..<24 { let w = Double(i) * 0.2618; light.set(I(bx + cos(w) * R), I(by + sin(w) * R), i % 8 < 3 ? 0xFFD2EC : 0xBFEFFF, 1 - q * 0.6) }; light.rect(I(bx - R * 0.5), I(by - R * 0.5), 2, 1, 0xFFFFFF, 1 - q * 0.5) }
        case .tea:
            let sip = a.truncatingRemainder(dividingBy: 4) > 2.6, x = fx + (sip ? 8 : 13), y = fy - (sip ? 20 : 11)
            front.poly([(x - 5, y - 4), (x + 5, y - 4), (x + 3, y + 3), (x - 3, y + 3)], 0xFFF8E6); front.rect(I(x) - 5, I(y) - 2, 10, 1, 0x4FA38C); front.frame(I(x) + 5, I(y) - 3, 3, 4, 0xFFF8E6); paw(front, x - fx - 4, y - fy + 2)
            if !sip { for k in 0..<3 { let q = (a * 0.7 + Double(k) / 3).truncatingRemainder(dividingBy: 1); light.rect(I(x - 2 + sin(q * 8 + Double(k)) * 2), I(y - 7 - q * 11), 2, 2, 0xFFFFFF, 0.8 * (1 - q)) } }
        case .ukulele:
            let y = fy - 10; angle = sin(a * 3.5) * 0.07
            front.line(fx + 6, y - 1, fx + 24, y - 12, 0x7E4D2B, width: 3); front.rect(I(fx) + 23, I(y) - 16, 5, 5, 0x5A3B28)
            front.ellipse(fx - 1, y + 2, 7, 5.6, 0xD98A45); front.ellipse(fx + 6, y - 1, 5, 4.4, 0xD98A45); front.ellipse(fx + 3, y, 2, 2, 0x5A3B28); front.line(fx - 3, y + 2, fx + 23, y - 12, 0xFFF1DC)
            paw(light, 3 + sin(a * 14) * 2, -9); paw(light, 17, -17)
        case .telescope:
            let x = fx + 24, y = fy - 24
            front.line(x, y + 4, x - 7, fy, 0x7E4D2B, width: 2); front.line(x, y + 4, x + 8, fy, 0x7E4D2B, width: 2); front.line(x, y + 4, x + 1, fy, 0x5A3B28, width: 2)
            front.line(fx + 12, fy - 20, x + 14, y - 16, Ink.brassLo, width: 5); front.line(x, y - 4, x + 15, y - 17, Ink.brass, width: 7); front.ellipse(x + 17, y - 18, 3.4, 3.4, 0xBFE3EA)
            for k in 0..<4 { if sin(t * 2 + Double(k) * 1.9) > 0.2 { let sx = I(fx) + [-30, 10, 34, 48][k], sy = I(fy) - [78, 90, 80, 62][k]; light.set(sx, sy, 0xFFF3B0); for d in [(1, 0), (-1, 0), (0, 1), (0, -1)] { light.set(sx + d.0, sy + d.1, 0xFFE27A, 0.8) } } }
        case .raincloud:
            let y = max(12, top - 22), open = min(1, max(0, (a - 4.6) / 0.4)), wet = a < L - 2
            if wet { for k in 0..<9 { let q = (a * 1.9 + SceneArt.noise(k) * 3).truncatingRemainder(dividingBy: 1), x = fx - 16 + Double(k) * 4, floor = open > 0 ? top - 8 : fy; light.rect(I(x), I(y + 6 + q * (floor - y - 6)), 1, 3, 0x8FD3FF) } }
            front.ellipse(fx - 9, y, 9, 6, 0x8E97AE); front.ellipse(fx + 9, y + 1, 9, 5, 0x8E97AE); front.ellipse(fx, y - 4, 10, 7, 0xA9B2C6); front.rect(I(fx) - 14, I(y) + 1, 28, 4, 0x8E97AE)
            if open > 0 { let u = top - 3; back.rect(I(fx) + 11, I(u) - 2, 2, I(tall) - 8, 0x7E4D2B); let w = 23 * open; front.ellipse(fx + 3, u, w, 8, 0xE5483A); for yy in I(u) + 1..<I(u) + 10 where yy < c.h { for xx in 0..<c.w { front.px[yy * c.w + xx] = 0 } }; for k in 0..<5 { front.ellipse(fx + 3 - w * 0.8 + Double(k) * w * 0.4, u, w * 0.2, 2.4, k % 2 == 0 ? 0xE5483A : 0xFFF1DC) } }
        case .snowman:
            let x = fx + 33, q = min(1, a / 5), q2 = min(1, max(0, (a - 5) / 3.5)), q3 = a > 9.5
            front.ellipse(x, fy - 9 * q, 10 * q + 1, 9 * q + 1, 0xF4F8FF); front.ellipse(x + 3, fy - 6 * q, 6 * q, 5 * q, 0xD5E2F2)
            if q2 > 0 { front.ellipse(x, fy - 17 - 7 * q2, 7.5 * q2, 7 * q2, 0xF4F8FF) }
            if q3 { front.rect(I(x) - 4, I(fy) - 27, 2, 2, dark); front.rect(I(x) + 1, I(fy) - 27, 2, 2, dark); front.poly([(x - 1, fy - 24), (x - 7, fy - 23), (x - 1, fy - 22)], 0xF28A3C); front.rect(I(x), I(fy) - 13, 2, 2, dark); front.rect(I(x), I(fy) - 8, 2, 2, dark); front.line(x + 9, fy - 14, x + 17, fy - 20, 0x7E4D2B) }
            if a > 11 { front.rect(I(x) - 7, I(fy) - 32, 14, 2, 0x3B3F5C); front.rect(I(x) - 5, I(fy) - 40, 10, 8, 0x3B3F5C); front.rect(I(x) - 5, I(fy) - 34, 10, 2, 0xD8503F) }
            for k in 0..<10 { let z = (a * 0.25 + SceneArt.noise(k + 3)).truncatingRemainder(dividingBy: 1); light.rect(I(fx - 35 + SceneArt.noise(k) * 90 + sin(z * 9 + Double(k)) * 3), I(fy - 85 + z * 84), 2, 2, 0xFFFFFF, 0.9) }
        case .box:
            let duck = a.truncatingRemainder(dividingBy: 5); dy = duck > 3.4 && duck < 4.5 ? tall - 14 : tall < 42 ? -6 : 0
            let w = 23.0, y = fy - 19
            back.poly([(fx - w, y), (fx - w - 8, y + 5), (fx - w - 5, y + 7), (fx - w, y + 3)], 0xB98550); back.rect(I(fx - w), I(y) - 3, I(w * 2), 6, 0x8A5F38)
            front.rect(I(fx - w), I(y), I(w * 2), 19, 0xD3A066); front.rect(I(fx - w), I(y), I(w * 2), 2, 0xE9BE88); front.rect(I(fx) - 3, I(y), 6, 19, 0xE3CFA0); front.poly([(fx + w, y), (fx + w + 8, y + 5), (fx + w + 5, y + 8), (fx + w, y + 3)], 0xC08E58)
        case .laptop:
            let x = I(fx) + 12, y = I(fy)
            front.rect(x, y - 3, 22, 3, 0xB9C2CC); front.poly([(fx + 33, fy - 3), (fx + 39, fy - 20), (fx + 41, fy - 20), (fx + 36, fy - 3)], 0x7C8794)
            light.glow(fx + 30, fy - 12, 13, 0x8FD3FF, 0.35); paw(light, 17, -5 - abs(sin(a * 17)) * 3); paw(light, 25, -5 - abs(cos(a * 17)) * 3)
            for k in 0..<3 { let q = (a * 0.6 + Double(k) / 3).truncatingRemainder(dividingBy: 1); light.text(["0", "1", "?"][(Int(a * 0.6 + Double(k) / 3) + k) % 3], x + 12 + k * 7, y - 24 - I(q * 18), 0x7FE0CF) }
        case .juggle:
            let lost = a > L - 1.6
            for k in 0..<3 { let col: RGB = [0xE5483A, 0xFFD74F, 0x4FA3D9][k]
                if lost { let z = a - (L - 1.6), y = min(fy - 3, top - 18 + z * z * 160); front.ellipse(fx - 18 + Double(k) * 20 + z * Double(k - 1) * 8, y, 3.6, 3.6, col) }
                else { let q = (a * 0.75 + Double(k) / 3).truncatingRemainder(dividingBy: 1), up = q < 0.8 ? sin(q / 0.8 * .pi) : 0, x = q < 0.8 ? -17 + q / 0.8 * 34 : 17 - (q - 0.8) / 0.2 * 34; front.ellipse(fx + x, fy - 14 - up * (tall + 6), 3.6, 3.6, col) } }
        case .yoyo:
            let q = abs(sin(a * 2.1)), y = fy - 22 + q * 17; light.line(fx + 15, fy - 23, fx + 17, y, 0xFFF8E6); front.ellipse(fx + 17, y, 4.4, 4.4, 0xE5483A); front.ellipse(fx + 17, y, 2, 2, 0xFFE27A); front.set(I(fx + 17 + cos(a * 20) * 3), I(y + sin(a * 20) * 3), 0xFFFFFF); paw(light, 14, -23)
        case .butterfly:
            let b = fly(a), x = fx + b.0, y = top + b.1, w = 1.2 + abs(sin(a * (a > 6 && a < 10.5 ? 3 : 13))) * 4.4
            for s in [-1.0, 1.0] { front.ellipse(x + s * w, y - 2, w, 3.6, 0xFF9DB4); front.ellipse(x + s * w * 0.8, y + 2, w * 0.7, 2.2, 0xFFD74F) }; front.rect(I(x), I(y) - 4, 1, 8, dark)
        case .flower:
            let x = fx + 24, q = min(1, a / 6), give = a > 7, off = give ? min(1, (a - 7) / 0.8) : 0, bx = x - off * 8, by = fy - off * 16
            if !give { front.ellipse(x, fy - 1, 6, 2.4, 0x7A5638) }
            front.line(bx, by, bx + sin(a * 2), by - 16 * q, 0x4E8A4D, width: 2); if q > 0.4 { front.ellipse(bx + 4, by - 6, 3, 1.6, 0x66B155) }
            if q > 0.75 { let R = (q - 0.75) / 0.25 * 3.4, cx = bx + sin(a * 2), cy = by - 18 * q; for k in 0..<6 { let w = Double(k) * 1.047 + 0.3; front.ellipse(cx + cos(w) * R * 1.25, cy + sin(w) * R * 1.25, R * 0.8, R * 0.8, 0xFF9DB4) }; front.ellipse(cx, cy, R * 0.8, R * 0.8, 0xFFE27A) }
            if a < 3 { let w = fx + 15; front.rect(I(w), I(fy) - 21, 8, 7, 0x52A38C); front.line(w + 7, fy - 17, w + 13, fy - 20, 0x52A38C, width: 2); for k in 0..<3 { let z = (a * 2 + Double(k) / 3).truncatingRemainder(dividingBy: 1); light.rect(I(w) + 13, I(fy - 18 + z * 16), 1, 2, 0x8FD3FF) } }
            if give { paw(light, 15, -14) }
        case .nap:
            back.ellipse(fx, fy - 2, 25, 5, 0xB5533C); back.ellipse(fx, fy - 4, 24, 4, 0xE08A6C); dy = -2
            front.poly([(fx - 17, fy - 12), (fx + 16, fy - 13), (fx + 20, fy - 2), (fx - 20, fy - 2)], 0x4A7C93); for k in 0..<4 { front.rect(I(fx) - 15 + k * 9, I(fy) - 11, 3, 9, 0x86B4C6) }; front.rect(I(fx) - 17, I(fy) - 13, 33, 3, 0xFFF8E6)
            if pet.once(Int(a / 1.3)) { pet.particles.append(Particle(kind: .zed, x: 10, y: -32, vx: 5, vy: -9, life: 2, color: 0xC9D6FF)) }
        case .hiccups:
            if let i = hic.lastIndex(where: { $0 <= a }), a - hic[i] < 0.25 { dy = -sin((a - hic[i]) / 0.25 * .pi) * 7; if pet.once(i + 1) { pet.particles.append(Particle(kind: .bubble, x: pet.flip ? -8 : 8, y: -tall * 0.6, vx: pet.flip ? -8 : 8, vy: -22, life: 1.3)) } }
        case .stretch: angle = sin(min(1, a / 2.4) * .pi) * 0.12
        case .sneeze: if a < 1.4 { angle = -a * 0.16 } else { let q = a - 1.4; angle = max(0, 0.5 - q); dx = -min(6, q * 40); if pet.once(1) { pet.squashV += 9; for _ in 0..<8 { pet.particles.append(Particle(kind: .drop, x: pet.flip ? -14 : 14, y: -26, vx: (pet.flip ? -1 : 1) * .random(in: 30...80), vy: .random(in: -20...14), life: 0.7)) } } }
        case .scratch: angle = -0.16 + sin(a * 30) * 0.03; for k in 0..<3 where Int(a * 10) % 3 == k { light.line(fx + 15 + Double(k) * 2, top + 10, fx + 19 + Double(k) * 2, top + 6, 0xFFF8E6) }
        case .sit, .fishing:
            dy = 4
            for (k, x) in [-6.0, 6].enumerated() { let w = sin(t * 2.6 + Double(k) * 2.4) * 2.5; light.line(fx + x, fy + 1, fx + x + w, fy + 8, s.coat.outline, width: 5); light.line(fx + x, fy, fx + x + w, fy + 8, r.lo, width: 3); light.ellipse(fx + x + w + 1, fy + 9, 3.6, 2.6, s.coat.outline); light.ellipse(fx + x + w + 1, fy + 9, 2.6, 1.6, r.lo) }
            if h == .fishing {
                let caught = a > L - 3, pull = caught ? min(1, (a - L + 3) / 0.7) : 0, nib = a > L - 4.5 && !caught ? sin(a * 30) * 2 : 0, ex = fx + 34, ey = fy - 26 + nib, ly = fy + 30 - pull * 38 + nib
                front.line(fx + 10, fy - 9, ex, ey, 0xB98550, width: 2); light.line(ex, ey, ex, ly, 0xFFF8E6)
                if caught { switch Int(pet.actSeed * 4) { case 0: front.rect(I(ex) - 4, I(ly), 5, 8, 0x7E4D2B); front.rect(I(ex) - 4, I(ly) + 6, 10, 4, 0x7E4D2B); case 1: front.blit(SceneArt.icon(.starcandy), I(ex) - 7, I(ly) - 1); case 2: front.ellipse(ex, ly + 5, 4, 6, 0x4FA3D9); front.poly([(ex, ly + 9), (ex - 5, ly + 14), (ex + 5, ly + 14)], 0x4FA3D9); front.set(I(ex) - 2, I(ly) + 2, dark); default: front.blit(SceneArt.hatIcon(.bow).trimmed(), I(ex) - 8, I(ly)) } }
                else { front.rect(I(ex) - 1, I(ly), 3, 2, 0xE5483A); front.rect(I(ex) - 1, I(ly) + 2, 3, 2, 0xFFFFFF) }
            }
        case .bowl:
            let y = fy - 12 + (a.truncatingRemainder(dividingBy: 2) < 0.4 ? -2 : 0)
            front.rect(I(fx) - 2, I(y) - 4, 20, 3, 0x86B4C6); front.poly([(fx - 1, y - 1), (fx + 17, y - 1), (fx + 13, y + 5), (fx + 3, y + 5)], 0x4A7C93); front.rect(I(fx), I(y) - 3, 16, 1, 0x2B3D4A); paw(light, -2, -11); paw(light, 18, -11)
        case .sign, .wave, .yawn, .loaf, .peekaboo, .blep, .squish: break
        case .chase:
            if a < L - 1.3 { dx = sin(a * 8.2) * 7; dy = -abs(sin(a * 8.2)) * 2 }
            else { for k in 0..<3 { let w = a * 5 + Double(k) * 2.094; Particle(kind: .spark, x: cos(w) * 15, y: -tall - 1 + sin(w) * 4, vx: 0, vy: 0, color: 0xFFE27A).draw(light, fx, fy) } }
        case .daydream: // a little thought bubble, and what he's thinking about
            let bx = fx + 22, by = top - 16, grow = min(1, a / 1.5)
            for (k, (dx, dy, r)) in [(-12.0, 12.0, 1.6), (-7, 6, 2.4)].enumerated() where grow > Double(k) * 0.3 { front.ellipse(bx + dx, by + dy, r, r, 0xFFFDF4) }
            if grow > 0.7 {
                for (dx, dy, r) in [(-6.0, -2.0, 6.0), (2, -5, 7), (9, -1, 6), (2, 2, 6)] { front.ellipse(bx + dx, by + dy, r, r, 0xFFFDF4) }
                let foods = Food.allCases, f = foods[Int(pet.actSeed * Double(foods.count)) % foods.count]
                switch Int(pet.actSeed * 3) { case 0: light.blit(SceneArt.icon(f), I(bx) - 6, I(by) - 9); case 1: Particle(kind: .heart, x: 2, y: -3, vx: 0, vy: 0).draw(light, bx, by); default: Particle(kind: .note, x: -1, y: -6, vx: 0, vy: 0, color: 0x7C6FD6).draw(light, bx, by); Particle(kind: .note, x: 5, y: -8, vx: 0, vy: 0, color: 0xF2527D).draw(light, bx, by) }
            }
        case .mirror: // a hand mirror, held up to his face
            let x = fx + 17, y = fy - 26 + sin(a * 2) * 1.2
            front.line(x - 3, y + 6, x - 7, fy - 11, 0xC9A04A, width: 2); front.ellipse(x, y, 5.6, 6.6, 0xE9B44C); front.ellipse(x, y, 4.2, 5.2, 0xBFE3EA)
            front.line(x - 2, y - 3, x + 1, y - 5, 0xFFFFFF); front.set(I(x) + 2, I(y) + 2, 0xFFFFFF); paw(light, 10, -11)
        }
        // A fresh prop drops in from just above.
        let drop = a < 0.18 ? Int((0.18 - a) * 60) : 0
        func lay(_ l: PixelCanvas, ink: Bool) { if ink { l.outline(dark) }; c.blit(pet.flip ? mirrored(l) : l, 0, -drop) }
        lay(back, ink: true)
        let ox = pet.flip ? -dx : dx
        if angle != 0 { Puppet.turn(c, img, angle: pet.flip ? -angle : angle, fx + ox, fy + dy, pivot: 4) } else { c.blit(img, I(fx + ox) - GlimArt.size / 2, I(fy + dy) - GlimArt.footY) }
        if h == .box { for y in I(fy)..<c.h { for x in 0..<c.w { c.px[y * c.w + x] = 0 } } }
        lay(front, ink: true); lay(light, ink: false)

        if h == .box { c.text(":3", I(fx) + 7, I(fy) - 11 - drop, 0x7E4D2B) }
        if h == .sign { // lettering can't be mirrored
            let f = DateFormatter(); f.dateFormat = "h:mm"
            let words = [":3", "HI!", f.string(from: Date()), "YOU ROCK", "HUG?", "SNACK?"][Int(pet.actSeed * 6) % 6], w = c.textWidth(words) + 10, x = I(fx) - w / 2, y = I(top) - 22 - drop + I(sin(a * 4) * 1.5)
            let l = PixelCanvas(c.w, c.h); l.rect(I(fx) + 11, y + 14, 3, I(fy) - y - 24, 0x8A6142); l.rect(x, y, w, 16, 0xD3A066); l.rect(x, y, w, 2, 0xE9BE88); l.outline(dark); l.text(words, x + 5, y + 5, dark); c.blit(l, 0, 0); paw(c, 12, -12)
        }
    }

    private static func mirrored(_ l: PixelCanvas) -> PixelCanvas { let o = PixelCanvas(l.w, l.h); for y in 0..<l.h { for x in 0..<l.w { o.px[y * l.w + x] = l.px[y * l.w + l.w - 1 - x] } }; return o }

    /// What ends up on the easel, 20 x 17.
    private static func picture(_ n: Int, _ s: Save, _ t: Double) -> PixelCanvas {
        let c = PixelCanvas(20, 17)
        switch n {
        case 0: c.rect(0, 0, 20, 17, 0x23285A); c.ellipse(13, 5, 3.4, 3.4, 0xFFF3C9); c.ellipse(11.5, 4, 3, 3, 0x23285A); c.ellipse(10, 18, 14, 6, 0x3F8F72); for (x, y) in [(3, 3), (7, 6), (17, 9)] { c.set(x, y, 0xFFFFFF) }
        case 1: c.rect(0, 0, 20, 17, 0xBFE6F7); c.rect(0, 12, 20, 5, 0x66B155); c.rect(9, 8, 2, 6, 0x4E8A4D); for (x, y) in [(10.0, 3.0), (7, 5), (13, 5), (8, 8), (12, 8)] { c.ellipse(x, y, 2, 2, 0xE5566D) }; c.ellipse(10, 6, 1.8, 1.8, 0xFFE27A)
        case 2: c.rect(0, 0, 20, 17, 0xFFE9C4); c.blit(SceneArt.icon(.moonberry), 3, 1)
        default: c.rect(0, 0, 20, 17, 0xF6C6D0); let g = s.coat.ramp; c.poly([(3, 1), (8, 6), (3, 9)], g.mid); c.poly([(17, 1), (12, 6), (17, 9)], g.mid); c.ellipse(10, 10, 7, 6, g.mid); c.rect(6, 9, 2, 2, Ink.dark); c.rect(12, 9, 2, 2, Ink.dark); c.set(9, 12, Ink.dark); c.set(10, 11, Ink.dark); c.set(11, 12, Ink.dark)
        }
        return c
    }
}
