import Foundation

// Little surprises out on the desktop that aren't visits or hobbies: friends who wander by, things
// he finds, rare sights, small adventures and plain silliness. A deck picks them by weight, and
// keeps anything that just happened (or anything of the same sort) from coming straight back.

enum Happening: String, CaseIterable {
    case firefly, duckling, kitty, bee, jellyfish, feather, yarn, button, clover, pebble, bubblewrap, golden, whale, meteors, rainbow, aurora, treasure, dustbunny, stare, loaf, knock, mrrp, tail, count, faces
    case mouse, bubble, fortune, puddle, snowangel, breeze, sunbeam, icecream, cocoa, sunrise, lunch, latenight, weekend, howl, doodle, cloudshapes, paperheart, hiddenhour, tarot, bluedoor, telly, gang, awaken, bondup
    case glitch, comet, rubberduck, lostballoon, doublerainbow
    case sneezes, stretch, echo, hum, statue, zoomies, spin, ponder, sniff, hide, bow, rehearse, sigh, tiptoe, stomp
    case stargaze, raindrops, snowflakes, foghorn, shiver, heatwave, elevenses, bedtime, friday, monday
    case wish, palindrome, mirrortime, leet, countup, sametime, noon, teatime, twosday, devday, doubleday, onrepeat, songmatch, longsong, shortsong, streak, pats, marathon
    enum Kind: CaseIterable { case visitor, find, rare, adventure, antic, moment, nod, chance }
    var kind: Kind {
        switch self {
        case .firefly, .duckling, .kitty, .bee, .mouse: .visitor
        case .feather, .yarn, .button, .clover, .pebble, .bubblewrap, .bubble, .fortune: .find
        case .golden, .whale, .meteors, .rainbow, .aurora, .jellyfish, .glitch, .comet, .rubberduck, .lostballoon, .doublerainbow: .rare
        case .wish, .palindrome, .mirrortime, .leet, .countup, .sametime, .noon, .teatime, .twosday, .devday, .doubleday, .onrepeat, .songmatch, .longsong, .shortsong, .streak, .pats, .marathon: .chance
        case .treasure, .dustbunny: .adventure
        case .stare, .loaf, .knock, .mrrp, .tail, .count, .faces: .antic
        case .sneezes, .stretch, .echo, .hum, .statue, .zoomies, .spin, .ponder, .sniff, .hide, .bow, .rehearse, .sigh, .tiptoe, .stomp: .antic
        case .stargaze, .raindrops, .snowflakes, .foghorn, .shiver, .heatwave, .elevenses, .bedtime, .friday, .monday: .moment
        case .puddle, .snowangel, .breeze, .sunbeam, .icecream, .cocoa, .sunrise, .lunch, .latenight, .weekend, .howl, .doodle, .cloudshapes, .paperheart: .moment
        case .hiddenhour, .tarot, .bluedoor, .telly, .gang, .awaken, .bondup: .nod
        }
    }
    var title: String {
        switch self {
        case .firefly: "A firefly"; case .duckling: "A lost duckling"; case .kitty: "A kitty"; case .bee: "A bee"; case .jellyfish: "A sky jellyfish"
        case .feather: "A feather"; case .yarn: "A ball of yarn"; case .button: "A big red button"; case .clover: "A four-leaf clover"; case .pebble: "A shiny pebble"; case .bubblewrap: "Bubble wrap"
        case .golden: "A golden moment"; case .whale: "A whale"; case .meteors: "A meteor shower"; case .rainbow: "A rainbow"; case .aurora: "The northern lights"
        case .treasure: "A treasure map"; case .dustbunny: "A dust bunny"
        case .stare: "Stare at nothing"; case .loaf: "Loaf"; case .knock: "Knock something over"; case .mrrp: "Mrrp"; case .tail: "Chase his glow"; case .count: "Count to ten"; case .faces: "Practise faces"
        case .mouse: "A snack thief"; case .bubble: "A giant bubble"; case .fortune: "A fortune cookie"
        case .puddle: "Jump in a puddle"; case .snowangel: "Make a snow angel"; case .breeze: "A gust of wind"; case .sunbeam: "A sunbeam"; case .icecream: "An ice cream"; case .cocoa: "Hot cocoa"
        case .sunrise: "Good morning"; case .lunch: "Lunchtime"; case .latenight: "Up too late"; case .weekend: "It's the weekend"; case .howl: "Howl at the full moon"
        case .doodle: "A cheeky doodle"; case .cloudshapes: "Cloud shapes"; case .paperheart: "A paper heart"
        case .hiddenhour: "The hidden hour"; case .tarot: "A tarot card"; case .bluedoor: "A blue door"; case .telly: "A telly at midnight"; case .gang: "A gang of dust bunnies"; case .awaken: "Awaken"; case .bondup: "Our bond grows"
        case .glitch: "A glitch"; case .comet: "A comet"; case .rubberduck: "A flying rubber duck"; case .lostballoon: "A lost balloon"; case .doublerainbow: "A double rainbow"
        case .wish: "11:11"; case .palindrome: "A palindrome time"; case .mirrortime: "A mirror hour"; case .leet: "13:37"; case .countup: "12:34"; case .sametime: "Same digits"; case .noon: "High noon"; case .teatime: "Tea time"
        case .twosday: "Twosday"; case .devday: "Programmers' Day"; case .doubleday: "A double date"; case .onrepeat: "A song on repeat"; case .songmatch: "A song about the moment"; case .longsong: "A very long song"; case .shortsong: "A very short song"
        case .streak: "A streak of days"; case .pats: "A head-pat milestone"; case .marathon: "A long day together"
        case .sneezes: "A sneezing fit"; case .stretch: "A big stretch"; case .echo: "An echo"; case .hum: "Hum a tune"; case .statue: "Be a statue"; case .zoomies: "Zoomies"
        case .spin: "Do a spin"; case .ponder: "Have a think"; case .sniff: "Follow a smell"; case .hide: "Hide"; case .bow: "Take a bow"; case .rehearse: "Practise saying hello"
        case .sigh: "A big sigh"; case .tiptoe: "Tiptoe about"; case .stomp: "Have a stomp"
        case .stargaze: "Count the stars"; case .raindrops: "Count the raindrops"; case .snowflakes: "Catch snowflakes"; case .foghorn: "Be a foghorn"; case .shiver: "A cold snap"
        case .heatwave: "Too hot"; case .elevenses: "Elevenses"; case .bedtime: "Bedtime"; case .friday: "Friday afternoon"; case .monday: "Monday morning"
        }
    }
    /// How likely next to everything else. Silly things are common, rare things are rare.
    var weight: Double {
        switch self {
        case .stare, .loaf, .mrrp, .tail, .faces: 6; case .knock, .count: 5
        case .feather, .yarn, .pebble, .bubblewrap: 4; case .button, .fortune, .bubble: 3.5; case .clover: 1.5
        case .firefly, .duckling, .kitty, .bee, .mouse: 3.5
        case .treasure, .dustbunny: 2.5
        case .meteors, .rainbow: 1; case .golden: 0.6; case .aurora, .jellyfish: 0.5; case .whale: 0.25
        // These only turn up when the moment is right, so they can afford to be keen.
        case .puddle, .snowangel, .breeze, .sunbeam, .icecream, .cocoa, .howl: 7; case .sunrise, .lunch, .latenight, .weekend: 5; case .doodle, .cloudshapes, .paperheart: 4
        // Little things he does with himself, art-free and frequent. A stomp only happens when he's cross, so it can be keen.
        case .hum, .spin, .ponder, .sniff, .stretch, .bow, .zoomies, .tiptoe, .hide, .rehearse: 4; case .sneezes, .echo, .statue, .sigh: 3; case .stomp: 6
        case .raindrops, .snowflakes, .foghorn, .shiver, .heatwave: 6; case .stargaze: 3; case .elevenses, .bedtime, .friday, .monday: 5
        // Little nods, kept rare so they stay a wink.
        case .hiddenhour: 6; case .telly: 4; case .tarot, .bluedoor: 1.2; case .gang: 1; case .bondup: 1.5; case .awaken: 0.3
        // Once-in-a-blue-moon sights.
        case .lostballoon: 0.4; case .comet: 0.3; case .rubberduck: 0.2; case .glitch: 0.15; case .doublerainbow: 0.12
        // These never come from the deck: the clock, the calendar, your music and your streaks set them off.
        case .wish, .palindrome, .mirrortime, .leet, .countup, .sametime, .noon, .teatime, .twosday, .devday, .doubleday, .onrepeat, .songmatch, .longsong, .shortsong, .streak, .pats, .marathon: 0
        }
    }
    /// Minutes before the same one can happen again.
    var cooldown: Double {
        switch self {
        case .whale, .awaken, .glitch, .doublerainbow: return 720
        case .onrepeat, .longsong, .shortsong: return 90; case .songmatch: return 25; case .streak, .pats, .marathon: return 1
        case .sunrise, .lunch, .latenight, .weekend, .hiddenhour, .telly, .bondup, .elevenses, .bedtime, .friday, .monday: return 600 // about once a day
        case .foghorn, .stargaze: return 240
        default: switch kind { case .chance: return 600; case .antic: return 20; case .find: return 40; case .visitor: return 60; case .adventure: return 90; case .moment: return 120; case .nod: return 240; case .rare: return 240 }
        }
    }
    /// Whether it suits right now.
    func fits(_ n: Now) -> Bool {
        let wet = [Sky.drizzle, .rain, .storm].contains(n.sky ?? .clear)
        switch self {
        case .firefly, .meteors, .aurora, .jellyfish, .comet: return n.night
        case .bee, .rainbow, .doublerainbow: return !n.night
        case .duckling, .kitty, .yarn, .treasure, .dustbunny, .mouse, .gang, .puddle, .snowangel: return n.low && fitsWeather(n, wet)
        case .breeze: return n.windy
        case .sunbeam: return n.sky == .clear && (9...17).contains(n.hour)
        case .icecream: return (n.temp ?? 0) >= 26
        case .cocoa: return (n.temp ?? 20) <= 5
        case .sunrise: return (6...9).contains(n.hour)
        case .lunch: return (12...13).contains(n.hour)
        case .latenight: return (1...3).contains(n.hour)
        case .weekend: return n.weekend && (10...18).contains(n.hour)
        case .howl: return n.night && abs(n.moon - 0.5) < 0.04
        case .doodle: return n.feeling == .cheeky
        case .cloudshapes: return n.feeling == .dreamy && !n.night
        case .paperheart: return n.feeling == .cuddly || n.bond >= 70
        case .hiddenhour: return n.hour == 0
        case .telly: return wet && (n.hour == 0 || n.hour == 23)
        case .bondup: return n.bond >= 40
        case .zoomies, .tiptoe: return n.low
        case .stomp: return n.feeling == .grumpy || n.feeling == .pouty
        case .stargaze: return n.night && (n.sky ?? .clear) == .clear
        case .raindrops: return n.sky == .drizzle || n.sky == .rain
        case .snowflakes: return n.sky == .snow
        case .foghorn: return n.sky == .fog
        case .shiver: return (n.temp ?? 20) <= 2
        case .heatwave: return (n.temp ?? 0) >= 29
        case .elevenses: return n.hour == 11
        case .bedtime: return (22...23).contains(n.hour)
        case .friday: return n.weekday == 6 && n.hour >= 15 && n.hour < 20
        case .monday: return n.weekday == 2 && (8...11).contains(n.hour)
        default: return true
        }
    }
    private func fitsWeather(_ n: Now, _ wet: Bool) -> Bool { switch self { case .puddle: wet; case .snowangel: n.sky == .snow; default: true } }
    func fits(night: Bool, low: Bool = true) -> Bool { fits(Now(hour: night ? 22 : 12, low: low)) }
}

/// What's going on right now, as far as happenings care: the hour, the weather, the moon and how he feels.
struct Now {
    var hour = 12, weekend = false, low = true, sky: Sky? = nil, temp: Double? = nil, windy = false, moon = 0.0, feeling: Feeling? = nil, bond = 0.0
    /// 1 is Sunday, like Calendar's. 0 when nobody said.
    var weekday = 0
    var night: Bool { hour >= 20 || hour < 6 }
}

/// Picks what happens next. Pure bookkeeping, so it can be tested without a desktop.
struct HappeningDeck {
    /// When each one last happened, in seconds on the pet's clock.
    var last: [Happening: Double] = [:]
    /// The sorts of the last few, newest last.
    var kinds: [Happening.Kind] = []
    /// When something rare last happened. The longer ago, the likelier the next one.
    var rareAt = 0.0

    func odds(_ h: Happening, at clock: Double, now n: Now) -> Double {
        guard h.fits(n) else { return 0 }
        if let t = last[h], clock - t < h.cooldown * 60 { return 0 }
        var w = h.weight
        let recent = kinds.suffix(2)
        if recent.contains(h.kind) { w *= recent.count == 2 && recent.allSatisfy({ $0 == h.kind }) ? 0.1 : 0.45 }
        if h.kind == .rare { w *= 1 + min(4, max(0, clock - rareAt) / 3600) }
        return w
    }
    func odds(_ h: Happening, at clock: Double, night: Bool, low: Bool = true) -> Double { odds(h, at: clock, now: Now(hour: night ? 22 : 12, low: low)) }
    /// Draws one, with `roll` from 0 to 1. Nil if nothing is allowed right now.
    mutating func draw(at clock: Double, now n: Now, roll: Double = .random(in: 0..<1)) -> Happening? {
        let all = Happening.allCases.map { ($0, odds($0, at: clock, now: n)) }.filter { $0.1 > 0 }, total = all.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return nil }
        var left = roll * total
        for (h, w) in all { left -= w; if left < 0 { record(h, at: clock); return h } }
        record(all.last!.0, at: clock); return all.last!.0
    }
    mutating func draw(at clock: Double, night: Bool, low: Bool = true, roll: Double = .random(in: 0..<1)) -> Happening? { draw(at: clock, now: Now(hour: night ? 22 : 12, low: low), roll: roll) }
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

// Round two: weather and time-of-day moments, mood moments, and a few winks.
extension HappenArt {
    private static func flipped(_ c: PixelCanvas, _ left: Bool) -> PixelCanvas { guard left else { return c }; let o = PixelCanvas(c.w, c.h); o.blit(c, 0, 0, flip: true); return o }
    static func puddle(_ t: Double, splash: Double = 0) -> PixelCanvas {
        let c = PixelCanvas(40, 40), w = 11 + sin(t * 2) * 0.5; c.ellipse(20, 28, w, 2.6, 0x6FA8DC, 0.85); c.ellipse(17, 27.5, 3, 0.8, 0xCDEFFF, 0.9)
        if splash > 0 { for k in 0..<6 { let q = Double(k) / 5 * .pi, r = splash * 12; c.rect(Int(20 + cos(q) * r * 1.2), Int(26 - sin(q) * r), 2, 2, 0x8FD3FF, 1 - splash * 0.6) } }
        return c
    }
    static func snowangel() -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 28, 13, 2.8, 0xF4F8FF); c.ellipse(11, 26.5, 4, 2, 0xF4F8FF); c.ellipse(29, 26.5, 4, 2, 0xF4F8FF)
        c.ellipse(20, 28, 5, 1.4, 0xD8E6F8); c.set(18, 28, 0xB9C9E0); c.set(22, 28, 0xB9C9E0); return c
    }
    static func leaf(_ t: Double, _ col: RGB) -> PixelCanvas {
        let c = PixelCanvas(40, 40), s = sin(t * 6) * 2.5; c.poly([(14, 20 + s), (20, 15), (27, 20 - s), (20, 25)], col); c.line(15, 20 + s, 26, 20 - s, Ink.dark); c.outline(Ink.dark); return c
    }
    static func sunbeam(_ alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130)
        for y in 0..<130 { let x0 = 40 + Double(y) * 0.25; for x in Int(x0)..<Int(x0 + 46) { let e = min(1, min(Double(x) - x0, x0 + 46 - Double(x)) / 8); c.set(x, y, 0xFFF1B8, alpha * 0.28 * e * Double(y) / 130) } }
        for k in 0..<6 { let y = (Double(k) * 21 + alpha * 40).truncatingRemainder(dividingBy: 120); c.set(Int(52 + y * 0.25 + Double(k * 5)), Int(y), 0xFFFFFF, alpha * 0.6) }
        return c
    }
    static func icecream(_ bites: Int) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.poly([(16, 19), (24, 19), (20, 30)], 0xD9A066); for k in 0..<3 { c.line(17 + Double(k) * 2, 20, 20 + Double(k), 27, 0xB07A44) }
        let scoops: [(RGB, Double)] = [(0xFF9DB4, 17), (0xF4F1E8, 13), (0x8B5A3C, 9)]
        for (i, (col, y)) in scoops.enumerated() where i < 3 - bites { c.ellipse(20, y, 4.6, 3.6, col) }
        if bites < 3 { c.set(21, Int(scoops[2 - bites].1) - 3, 0xE5483A) }
        c.outline(Ink.dark); return c
    }
    static func cocoa(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(15, 19, 10, 10, 0xE5483A); c.rect(15, 19, 10, 2, 0x6B3A22); c.ellipse(26, 23.5, 2.4, 3, 0xE5483A); c.rect(17, 18, 3, 2, 0xFFFDF4); c.outline(Ink.dark)
        for k in 0..<2 { let x = 18 + Double(k) * 4; for j in 0..<6 { let y = 16 - Double(j) - (t * 6).truncatingRemainder(dividingBy: 3); c.set(Int(x + sin(y * 0.8 + t * 3 + Double(k)) * 1.2), Int(y), 0xFFFFFF, 0.5 - Double(j) * 0.07) } }
        return c
    }
    static func sandwich() -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(12, 24, 16, 3, 0xE7B57D); c.rect(12, 22, 16, 2, 0x66B155); c.rect(12, 21, 16, 1, 0xE5483A); c.rect(12, 19, 16, 2, 0xFFD74F); c.rect(12, 16, 16, 3, 0xE7B57D); c.outline(Ink.dark); return c
    }
    /// A full moon. The hidden hour's one is green.
    static func moon(green: Bool, alpha: Double = 1) -> PixelCanvas {
        let c = PixelCanvas(130, 130), col: RGB = green ? 0xB8F07A : 0xFFF4C8
        c.ellipse(65, 65, 30, 30, col, 0.15 * alpha); c.ellipse(65, 65, 22, 22, col, alpha)
        for (x, y, r) in [(58.0, 58.0, 4.0), (72, 70, 5), (62, 75, 2.6), (75, 56, 2.2)] { c.ellipse(x, y, r, r, green ? 0x93CC5C : 0xEADFAE, alpha) }
        return c
    }
    /// A ":3" in marker, the way he'd write it.
    static func doodle(_ drawn: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), ink: RGB = 0x3A3A48; let d = min(1, drawn)
        if d > 0.1 { c.ellipse(13, 15, 1.6, 1.6, ink) }; if d > 0.3 { c.ellipse(13, 24, 1.6, 1.6, ink) }
        let steps = Int(d * 20); for k in 0..<steps { let q = Double(k) / 19 * .pi * 2, y = 13 + Double(k) / 19 * 13; c.rect(Int(22 + abs(sin(q)) * 7), Int(y), 2, 2, ink) }
        return c
    }
    /// A cloud shaped like a fish, a bunny or a cat.
    static func cloud(_ shape: Int, alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130), w: RGB = 0xFFFFFF
        switch shape {
        case 0: c.ellipse(60, 65, 26, 14, w, alpha); c.poly([(84, 65), (100, 52), (100, 78)], w, alpha); c.ellipse(46, 62, 2, 2, 0xB9C9E0, alpha)
        case 1: c.ellipse(65, 72, 22, 15, w, alpha); c.ellipse(52, 58, 10, 9, w, alpha); c.ellipse(48, 40, 3.5, 11, w, alpha); c.ellipse(56, 40, 3.5, 11, w, alpha); c.ellipse(88, 74, 5, 5, w, alpha)
        default: c.ellipse(65, 72, 24, 13, w, alpha); c.ellipse(46, 60, 11, 10, w, alpha); c.poly([(37, 55), (39, 43), (45, 52)], w, alpha); c.poly([(48, 51), (54, 42), (55, 53)], w, alpha); c.line(88, 70, 100, 52, w, alpha, width: 4)
        }
        return c
    }
    static func paperheart(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = 20 + sin(t * 3) * 1.5
        c.ellipse(17, y - 2, 4, 3.6, 0xFF9DB4); c.ellipse(23, y - 2, 4, 3.6, 0xFF9DB4); c.poly([(13, y - 1), (27, y - 1), (20, y + 7)], 0xFF9DB4); c.line(20, y - 4, 20, y + 6, 0xE86A92); c.outline(Ink.dark); return c
    }
    /// The major arcana he can draw: the Fool, the Magician, the Lovers, the Chariot, Strength, the Star, the Moon and the Sun.
    static let arcana = ["0 The Fool", "I The Magician", "VI The Lovers", "VII The Chariot", "VIII Strength", "XVII The Star", "XVIII The Moon", "XIX The Sun"]
    static func tarot(_ face: Int, turn: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), w = max(1, abs(cos(turn * .pi)) * 7), back = cos(turn * .pi) > 0
        c.rect(Int(20 - w), 9, Int(w * 2), 22, back ? 0x2E3A78 : 0xFFF6DE)
        if w > 4 {
            if back { c.rect(Int(20 - w) + 2, 11, Int(w * 2) - 4, 18, 0x3E4E9A); c.ellipse(20, 20, 2.4, 2.4, 0xFFD74F) }
            else { c.rect(14, 11, 12, 18, 0xE9DFC8)
                switch face {
                case 0: c.line(16, 26, 23, 15, 0x8A6A3A); c.ellipse(23.5, 14.5, 2, 2, 0xE5483A)
                case 1: c.line(20, 14, 20, 25, 0x7A5FC0, width: 2); c.ellipse(20, 13, 1.6, 1.6, 0xFFD74F)
                case 2: c.ellipse(17.5, 19, 2, 2, 0xE86A92); c.ellipse(22.5, 21, 2, 2, 0xE86A92)
                case 3: c.ellipse(20, 20, 4, 4, 0x8A6A3A); c.ellipse(20, 20, 2, 2, 0xE9DFC8); c.line(16, 20, 24, 20, 0x8A6A3A)
                case 4: c.ellipse(20, 21, 3.4, 3, 0xF2A24B); c.ellipse(18, 17.5, 1.2, 1.2, 0xF2A24B); c.ellipse(22, 17.5, 1.2, 1.2, 0xF2A24B)
                case 5: c.line(20, 14, 20, 26, 0xFFD74F); c.line(14, 20, 26, 20, 0xFFD74F); c.line(16, 16, 24, 24, 0xFFD74F, 0.7); c.line(24, 16, 16, 24, 0xFFD74F, 0.7)
                case 6: c.ellipse(20, 20, 4.5, 4.5, 0xC9D7F0); c.ellipse(22, 18.5, 4, 4, 0xE9DFC8)
                default: c.ellipse(20, 20, 3.6, 3.6, 0xFFB347); for k in 0..<8 { let q = Double(k) * .pi / 4; c.set(Int(20 + cos(q) * 5.5), Int(20 + sin(q) * 5.5), 0xFFB347) }
                } }
        }
        c.outline(Ink.dark); return c
    }
    /// A small blue door, standing on nothing. Opens a crack.
    static func door(open: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(12, 5, 16, 24, 0x1E2A5C)
        if open > 0 { c.rect(14, 7, 12, 22, 0x0D1230); c.rect(14, 7, Int(12 * open * 0.6), 22, 0x9DB8FF, 0.5) }
        c.rect(14 + Int(open * 7), 7, 12 - Int(open * 7), 22, 0x2F4AA8); c.rect(16 + Int(open * 7), 9, max(1, 8 - Int(open * 7)), 8, 0x3E5CC0); c.set(23, 18, 0xFFD74F); c.set(24, 18, 0xFFD74F)
        c.outline(Ink.dark); return c
    }
    static func butterfly(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), f = abs(sin(t * 12)); c.ellipse(20 - 3 * f, 19, 3 * f + 0.5, 3, 0x4F7BFF); c.ellipse(20 + 3 * f, 19, 3 * f + 0.5, 3, 0x4F7BFF)
        c.ellipse(20 - 2 * f, 22, 2 * f + 0.5, 2, 0x8FB0FF); c.ellipse(20 + 2 * f, 22, 2 * f + 0.5, 2, 0x8FB0FF); c.line(20, 17, 20, 23, Ink.dark); return c
    }
    /// An old telly on little legs: 0 static, 1 a little silhouette that looks a lot like him.
    static func telly(_ t: Double, showing: Int) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(9, 9, 22, 17, 0x6B5849); c.rect(11, 11, 15, 13, 0x22222A); c.line(13, 26, 11, 29, Ink.dark); c.line(27, 26, 29, 29, Ink.dark); c.line(17, 9, 14, 4, Ink.dark); c.line(23, 9, 26, 4, Ink.dark)
        c.set(28, 13, 0xFFD74F); c.set(28, 16, 0xB9C2CC)
        for y in 11..<24 { for x in 11..<26 { let n = sin(Double(x * 13 + y * 7) + t * 40) > 0.2; c.set(x, y, n ? 0xD8D8E0 : 0x55555F, showing == 1 ? 0.35 : 0.9) } }
        if showing == 1 { c.ellipse(18.5, 19, 3.6, 3.6, 0xFFE27A, 0.9); c.rect(16, 21, 6, 3, 0xFFE27A, 0.9); c.set(17, 18, 0x22222A); c.set(20, 18, 0x22222A) }
        c.outline(Ink.dark); return c
    }
    static func mouse(_ t: Double, left: Bool, crumb: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), b = abs(sin(t * 16)); c.ellipse(19, 26 - b, 5, 3, 0xA8A4B4); c.ellipse(24, 24.5 - b, 2.6, 2.2, 0xA8A4B4); c.ellipse(23, 22 - b, 1.6, 1.6, 0xF4A3B8)
        c.set(26, Int(24 - b), Ink.dark); c.set(27, Int(25 - b), 0xF4A3B8); c.line(14, 26, 8, 24 + sin(t * 9), 0xF4A3B8); if crumb { c.rect(27, Int(25 - b), 3, 2, 0xE7B57D) }
        c.outline(Ink.dark); return flipped(c, left)
    }
    static func bubble(_ t: Double, r: Double = 16) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        for k in 0..<64 { let q = Double(k) / 64 * .pi * 2; c.set(Int(20 + cos(q) * r), Int(20 + sin(q) * r), [0xCDEFFF, 0xFFC8F0, 0xC8FFE0][Int(q * 1.5 + t * 2) % 3], 0.8) }
        c.ellipse(20, 20, r - 1, r - 1, 0xEAF6FF, 0.12); c.ellipse(20 - r * 0.45, 20 - r * 0.45, 2, 1.4, 0xFFFFFF, 0.9); return c
    }
    static func fortune(open: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        if open { c.ellipse(14, 25, 5, 3.4, 0xE8B866); c.ellipse(27, 25, 5, 3.4, 0xE8B866); c.rect(15, 18, 11, 3, 0xFFFDF4); c.line(17, 19.5, 24, 19.5, 0xE5483A) }
        else { c.ellipse(20, 24, 8, 5, 0xE8B866); c.line(13, 24, 27, 24, 0xC9933F); c.rect(24, 21, 4, 1, 0xFFFDF4) }
        c.outline(Ink.dark); return c
    }
    /// What answers when he calls: a tall flame-spirit in his own shape, mostly glow.
    static func spirit(_ t: Double, alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130), a = alpha
        for k in 0..<76 { let y = 112 - Double(k), q = Double(k) / 76, w = 20 * sin(q * .pi) + 4 + sin(t * 6 + q * 12) * 2; c.line(65 - w, y, 65 + w, y, q > 0.8 ? 0x8FB0FF : 0x3E6CE0, a * (0.2 + q * 0.25)) }
        for k in 0..<6 { let x = 50 + Double(k) * 6, h = 14 + sin(t * 5 + Double(k)) * 5; c.poly([(x - 3, 40), (x, 40 - h), (x + 3, 40)], 0x8FB0FF, a * 0.6) }
        c.ellipse(65, 50, 16, 14, 0xCFE0FF, a * 0.5); c.rect(56, 47, 5, 3, 0x1E2A5C, a); c.rect(69, 47, 5, 3, 0x1E2A5C, a)
        c.set(63, 56, 0x1E2A5C, a); c.set(64, 57, 0x1E2A5C, a); c.set(65, 56, 0x1E2A5C, a); c.set(66, 57, 0x1E2A5C, a); c.set(67, 56, 0x1E2A5C, a) // :3, naturally
        return c
    }
    /// A little card with as many stars as the bond has grown.
    static func bondcard(_ stars: Int, t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(9, 13, 22, 14, 0x2E3A78); c.rect(10, 14, 20, 12, 0x3E4E9A)
        for k in 0..<5 { let x = 12 + k * 4, on = k < stars; c.set(x + 1, 19, on ? 0xFFD74F : 0x6B78B8); c.set(x, 20, on ? 0xFFD74F : 0x6B78B8); c.set(x + 1, 20, on ? 0xFFF6B0 : 0x6B78B8); c.set(x + 2, 20, on ? 0xFFD74F : 0x6B78B8); c.set(x + 1, 21, on ? 0xFFD74F : 0x6B78B8) }
        if sin(t * 5) > 0.5 { c.set(28, 15, 0xFFFFFF) }
        c.outline(Ink.dark); return c
    }
}

/// The hyper-specific stuff: exact minutes, odd dates, what your music is called, and streaks.
/// Each function says whether this moment is one of them. Whether it actually happens is up to chance and cooldowns.
enum Chances {
    /// A clock reading worth noticing, and how likely he is to notice.
    static func time(hour h: Int, minute m: Int) -> (Happening, Double)? {
        let h12 = h % 12 == 0 ? 12 : h % 12, four = String(format: "%02d%02d", h, m)
        if h12 == 11 && m == 11 { return (.wish, 0.85) }
        if h == 13 && m == 37 { return (.leet, 0.7) }
        if h12 == 12 && m == 34 { return (.countup, 0.6) }
        if h == 12 && m == 0 { return (.noon, 0.5) }
        if (1...5).contains(h12) && m == h12 * 11 { return (.sametime, 0.45) }
        if h >= 10 && h == m { return (.mirrortime, 0.35) }
        if h >= 10 && four == String(four.reversed()) { return (.palindrome, 0.35) }
        if h == 16 && m == 0 { return (.teatime, 0.4) }
        return nil
    }
    /// A date worth a mention, once that day.
    static func date(month: Int, day: Int, dayOfYear: Int) -> Happening? {
        if month == 2 && day == 22 { return .twosday }
        if dayOfYear == 256 { return .devday }
        if month == day { return .doubleday }
        return nil
    }
    /// Words in a song title that suit the moment, and what they mean to him.
    static let words: [(String, [String])] = [("moon", ["moon", "lunar"]), ("rain", ["rain", "raining", "storm", "thunder"]), ("cat", ["cat", "cats", "kitty", "meow", "kitten"]), ("star", ["star", "stars", "starlight"]),
        ("dance", ["dance", "dancing", "disco", "party"]), ("sleep", ["sleep", "lullaby", "dream", "dreams", "dreaming"]), ("light", ["light", "glow", "lantern", "fire", "flame", "candle"]), ("snow", ["snow", "winter", "cold"])]
    /// What a song's title has to do with right now, if anything.
    static func song(_ title: String, night: Bool, wet: Bool) -> String? {
        let t = Set(title.lowercased().split { !$0.isLetter }.map(String.init))
        for (key, list) in words where !t.isDisjoint(with: list) {
            if (key == "moon" || key == "sleep") && !night { continue }
            return key == "rain" && wet ? "rain+" : key
        }
        return nil
    }
    /// Days in a row worth celebrating.
    static let streaks = [3, 7, 14, 30, 50, 100, 200, 365, 500, 1000]
    /// The head-pat milestone crossed going from `a` to `b`, if any.
    static func pats(from a: Int, to b: Int) -> Int? { [100, 250, 500, 1000, 2500, 5000, 10000, 25000].first { a < $0 && b >= $0 } }
    /// Days in a row he's been seen, given the last day ("yyyy-MM-dd") and the count then.
    static func streak(last: String, count: Int, today: Date, cal: Calendar = .current) -> Int {
        let f = DateFormatter(); f.calendar = cal; f.timeZone = cal.timeZone; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: last) else { return 1 }
        let gap = cal.dateComponents([.day], from: cal.startOfDay(for: d), to: cal.startOfDay(for: today)).day ?? 99
        return gap == 0 ? max(1, count) : gap == 1 ? count + 1 : 1
    }
}

extension HappenArt {
    /// A little digital clock, or any short sign, in a 130 x 130 sky.
    static func lcd(_ text: String, t: Double, color: RGB = 0x9CFF9C) -> PixelCanvas {
        let c = PixelCanvas(130, 130), w = text.count * 6 + 7
        c.rect(65 - w / 2, 58, w, 15, 0x22222A); c.rect(65 - w / 2 + 1, 59, w - 2, 13, 0x101418)
        c.text(text, 65 - w / 2 + 4, 62, sin(t * 6) > -0.6 ? color : 0x2E5A2E); c.outline(Ink.dark); return c
    }
    /// A calendar page with a number on it.
    static func calendar(_ n: Int) -> PixelCanvas {
        let c = PixelCanvas(130, 130), s = "\(n)", w = max(26, s.count * 6 + 10)
        c.rect(65 - w / 2, 52, w, 24, 0xFFFDF4); c.rect(65 - w / 2, 52, w, 6, 0xE5483A); c.set(65 - w / 2 + 4, 51, Ink.dark); c.set(65 + w / 2 - 5, 51, Ink.dark)
        c.text(s, 65 - (s.count * 6 - 1) / 2, 62, Ink.dark); c.outline(Ink.dark); return c
    }
    /// Pixels going wrong.
    static func glitch(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130), k = Int(t * 20), cols: [RGB] = [0xFF2D6F, 0x2DFFF0, 0xFFFFFF, 0x7A5FC0]
        for i in 0..<9 { let y = (i * 37 + k * 13) % 110 + 10, x = (i * 53 + k * 29) % 90 + 5, w = 10 + (i * 17 + k) % 30; c.rect(x, y, w, 2 + i % 3, cols[(i + k) % 4], 0.85) }
        return c
    }
    static func comet(_ t: Double, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(130, 130), dx = left ? 1.0 : -1
        for k in 0..<60 { let q = Double(k), a = 1 - q / 60; c.ellipse(65 + dx * q * 1.1, 65 - q * 0.35 + sin(q * 0.3 + t * 4) * q * 0.04, 2.5 * a + 0.5, 2.5 * a + 0.5, k < 6 ? 0xFFFFFF : 0x9FE8FF, a * 0.6) }
        c.ellipse(65, 65, 3, 3, 0xFFFFFF); return c
    }
    static func rubberduck(_ t: Double, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = 22 + sin(t * 2) * 1.5
        c.ellipse(19, y, 7, 4.5, 0xFFD23F); c.ellipse(24, y - 6, 4, 3.8, 0xFFD23F); c.poly([(27, y - 6), (31, y - 5), (27, y - 4)], 0xF27A2E); c.set(25, Int(y) - 7, Ink.dark)
        c.ellipse(17, y - 1, 3, 2, 0xF2C230); c.outline(Ink.dark)
        guard left else { return c }; let o = PixelCanvas(40, 40); o.blit(c, 0, 0, flip: true); return o
    }
    static func balloon(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), s = sin(t * 1.5) * 1.5
        c.ellipse(20 + s, 14, 6, 7.5, 0xE5483A); c.ellipse(18 + s, 11, 1.6, 2.4, 0xFF9C8C); c.poly([(19 + s, 21), (21 + s, 21), (20 + s, 23)], 0xC23A2E)
        for k in 0..<12 { let y = 23 + Double(k); c.set(Int(20 + s + sin(y * 0.6 + t * 3) * 1.2), Int(y), 0xB9C2CC) }; c.outline(Ink.dark); return c
    }
}
