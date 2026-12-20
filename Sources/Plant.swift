import Foundation

/// Glim's desk plant: a little pot on the floor of your screen that he waters and fusses over. It grows over real days,
/// grows a bit faster with music on, flops when it's been left dry (say Glim wasn't running for a few days), and once
/// it's grown it flowers now and then. Some days something odd turns up in it. It never dies: the worst it gets is
/// very sorry for itself until someone waters it.
/// Rules, lines and drawing only, so the tests can run them; DeskPlant.swift puts it on the screen.
/// Kept in UserDefaults, not the save, like his other settings, so older builds never trip over it.
struct Plant: Codable, Equatable {
    enum Kind: String, Codable, CaseIterable { case leafy, cactus }
    enum Stage: Int, Codable, CaseIterable, Comparable {
        case seed, sprout, seedling, leafy, big, grown
        static func < (a: Stage, b: Stage) -> Bool { a.rawValue < b.rawValue }
        /// Days of good growing it takes to get here.
        var days: Double { switch self { case .seed: 0; case .sprout: 0.6; case .seedling: 2; case .leafy: 5; case .big: 9; case .grown: 14 } }
        var title: String { switch self { case .seed: "A seed"; case .sprout: "A sprout"; case .seedling: "A seedling"; case .leafy: "Leafy"; case .big: "Big"; case .grown: "Fully grown" } }
        static func at(_ g: Double) -> Stage { allCases.last { g >= $0.days } ?? .seed }
    }
    enum Look: String { case perky, fine, droopy, wilted }
    /// The odd things that turn up some days. Each stays a few hours.
    enum Oddity: String, Codable, CaseIterable { case facing, snail, mushroom, noteLeaf, heartLeaf, glow, moved, ladybird }
    enum Event: Equatable { case grew(Stage), bloomed, faded, odd(Oddity), droopy, wilted }

    var kind = Kind.leafy
    var planted = Date(), seen = Date()
    /// 1 is just watered, 0 is bone dry.
    var water = 0.8
    /// Days of good growing so far.
    var growth = 0.0
    /// Hours it has been bone dry, and whether it was flopping last we looked.
    var dry = 0.0, flopped = false
    /// Seconds of music today, for the growing boost and the odd note-shaped leaf.
    var tunes = 0.0, tunesDay = 0.0
    var bloomUntil: Date?, bloomHue = 0, blooms = 0, lastBloom: Date?
    var odd: Oddity?, oddUntil: Date?
    /// The day the daily roll last happened, as the start of that day.
    var rolled = 0.0
    var waterings = 0
    /// Set while his switch is off, so the time away doesn't count against it.
    var paused = false

    init(kind: Kind = .leafy, at now: Date = Date()) { self.kind = kind; planted = now; seen = now }

    var stage: Stage { Stage.at(growth) }
    var blooming: Bool { bloomUntil != nil }
    var thirsty: Bool { water < 0.5 }
    /// Whole days since it went in the pot.
    func age(_ now: Date = Date()) -> Int { max(0, Int(now.timeIntervalSince(planted) / 86400)) }
    func look(music: Bool) -> Look { dry >= 12 ? .wilted : water < 0.2 ? .droopy : music && water >= 0.3 ? .perky : .fine }
    /// How much a day's dryness takes out of it. Cacti barely notice.
    var drain: Double { kind == .cactus ? 0.15 : 0.35 }
    /// The flower colours, picked once per bloom.
    static let hues: [UInt32] = [0xFF8FB8, 0xFFD34F, 0xF7F1E6, 0xFF8A6A, 0xC9A0FF, 0x8FD0FF]

    // MARK: Time passing

    /// Catches up to `now`. `music` is seconds of music since last time. Gaps longer than ten days count as ten.
    /// `roll` is a die from 0 to 1, so the tests can load it.
    mutating func advance(to now: Date, music: Double = 0, cal: Calendar = .current, roll: () -> Double = { Double.random(in: 0..<1) }) -> [Event] {
        var out: [Event] = []
        if paused { paused = false; seen = now; return out }
        let hours = min(240, max(0, now.timeIntervalSince(seen) / 3600)), days = hours / 24, was = stage
        seen = now
        let today = cal.startOfDay(for: now).timeIntervalSince1970
        if tunesDay != today { tunesDay = today; tunes = 0 }
        tunes += max(0, music)
        // It grows well while it has a good drink in it, slowly while it's getting low, and not at all once it's dry.
        let w0 = water, full = max(0, w0 - 0.3) / drain, slow = max(0, min(w0, 0.3) - 0.1) / drain, wilting = dry >= 12
        let good = wilting ? 0 : min(days, full) + min(max(0, days - full), slow) * 0.4
        water = max(0, w0 - days * drain)
        growth += good + (!wilting && w0 >= 0.1 ? min(max(0, music), 3 * 3600) / 3600 * 0.25 : 0)
        if water <= 0.02 { dry += max(0, hours - w0 / drain * 24) } else { dry = 0 }
        if stage > was { out.append(.grew(stage)) }
        let flop = water < 0.2
        if flop, !flopped { out.append(dry >= 12 ? .wilted : .droopy) }
        flopped = flop
        if let u = bloomUntil, now >= u || dry >= 12 { bloomUntil = nil; out.append(.faded) }
        if let u = oddUntil, now >= u { odd = nil; oddUntil = nil }
        if today > rolled { rolled = today; out += daily(now, roll) }
        return out
    }
    /// Once a day: maybe a flower, maybe something odd.
    private mutating func daily(_ now: Date, _ roll: () -> Double) -> [Event] {
        var out: [Event] = []
        let rested = lastBloom.map { now.timeIntervalSince($0) > 3 * 86400 } ?? true
        if stage == .grown, !blooming, water >= 0.3, rested, roll() < (tunes >= 1800 ? 0.5 : 0.3) {
            bloomUntil = now + 3600 * (20 + roll() * 16); bloomHue = Int(roll() * Double(Self.hues.count)) % Self.hues.count
            blooms += 1; lastBloom = now; out.append(.bloomed)
        }
        if odd == nil, stage >= .seedling, roll() < 0.18 {
            let can = Oddity.allCases.filter { $0 != .noteLeaf || tunes >= 1200 }.filter { kind == .leafy || ($0 != .heartLeaf && $0 != .noteLeaf && $0 != .facing) }
            let o = can[min(can.count - 1, Int(roll() * Double(can.count)))]
            odd = o; oddUntil = now + 3600 * (4 + roll() * 6); out.append(.odd(o))
        }
        return out
    }
    /// The time away doesn't count. For when his switch goes back on.
    mutating func skip(to now: Date) { seen = now; paused = false }

    enum Watered { case drink, revived, notNeeded }
    /// Glim (or you) waters it.
    mutating func waterIt(_ now: Date = Date()) -> Watered {
        if water > 0.8 { return .notNeeded }
        let back = dry >= 12; water = 1; dry = 0; flopped = false; waterings += 1; seen = now
        return back ? .revived : .drink
    }

    // MARK: Keeping it

    static let key = "deskPlant"
    nonisolated(unsafe) static var keep = true
    static func load(_ ud: UserDefaults = .standard) -> Plant { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(Plant.self, from: $0) } ?? Plant(kind: Bool.random() ? .leafy : .cactus) }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }
}

/// What he says about it. His old voice: short, dry, easily impressed, always counting.
enum PlantTalk {
    static let first = ["A seed. I'm going to grow it. Don't tell it it's a seed.", "I've planted something. It's in the pot. Watch the pot."]
    static let water = ["Watering. Not too much. It said not too much.", "*pours very carefully*", "There. A drink.", "Glug glug. That's the plant, not me.", "Some for you. None for me. I'm a lantern."]
    static let notNeeded = ["Still damp. I'll leave it.", "It's fine. I checked. With my finger.", "Doesn't need any. I'm watering it anyway. *pretends*"]
    static let revived = ["It's coming back. I'm not crying. It's the watering can.", "Sorry, plant. I'm here now.", "It's had a drink. It's thinking about forgiving me."]
    static let checkup = ["I told it about my day. It listened.", "Just checking on it. It's still a plant.", "*measures it with a paw* Taller. Probably.", "I'm keeping an eye on it. Both eyes, actually.", "We had a little chat. It's a good listener.", "*leans in* ...nothing to report."]
    static let music = ["It likes this one. Look at it.", "The plant's dancing. Slowly. Plants dance slowly.", "It's leaning towards the speakers. Good taste.", "It grows better with music on. That's science. Probably."]
    static let poke = ["Gently. It's a plant.", "Don't poke it. Pat it.", "It felt that. It won't say, but it felt that.", "*glares at your pointer*"]
    static let droopy = ["It's flopping. That's my fault.", "The plant needs water. So do you, probably.", "Thirsty plant. I'm on it."]
    static let wilted = ["The plant looks very sorry for itself.", "It's been dry for ages. It's not dead. It's sulking."]
    static let bloomed = ["IT FLOWERED. Come look. Come look right now.", "A flower. On our plant. I didn't even do anything. I did a bit.", "There's a flower. I've been staring at it for an hour."]
    static let faded = ["The flower's gone. It was nice while it lasted.", "Flower's finished. It'll do another one. I'll wait."]
    static let away = ["You went away. The plant missed you. I missed you more.", "I kept the plant alive. Mostly."]

    static func grew(_ s: Plant.Stage, _ k: Plant.Kind, days: Int) -> [String] {
        switch s {
        case .seed: return first
        case .sprout: return k == .cactus ? ["There's a tiny green bump. That's the cactus. It's begun.", "Something's poking out. It's spiky. Already."] : ["It's up! A little green bit! LOOK.", "A sprout. Day \(days). I'll write it down."]
        case .seedling: return k == .cactus ? ["The cactus is the size of a thumb now. My thumb. I don't have a thumb.", "Spines. It has proper spines now."] : ["It's got a second leaf. TWO.", "Two leaves. I counted. Twice."]
        case .leafy: return k == .cactus ? ["The cactus is getting tall. Taller than my foot.", "It's a proper cactus now. Don't hug it."] : ["Four leaves. It's practically a tree.", "It's getting leafy. Very leafy."]
        case .big: return k == .cactus ? ["It's grown an arm. The cactus. It's waving.", "Cactus has an arm. Next it'll want a hat."] : ["It's taller than me now. I'm fine about it.", "The plant's bigger than the pot looks like it should allow."]
        case .grown: return ["\(days) days and it's all grown up. I'm very proud. Of both of us.", "It's done growing, I think. It might flower now. No pressure."]
        }
    }
    static func odd(_ o: Plant.Oddity) -> [String] {
        switch o {
        case .facing: return ["Every leaf is pointing at me. I didn't ask it to.", "The whole plant's turned to face me. I'm not sure how I feel."]
        case .snail: return ["The snail's on the plant. He says he's not eating it.", "Snail on the pot. He's just visiting. He says."]
        case .mushroom: return ["A mushroom came up in the pot. Nobody planted that. Nobody.", "There's a tiny mushroom. I didn't put it there. I'd remember."]
        case .noteLeaf: return ["A leaf came out shaped like a music note. It's been listening.", "That new leaf is a quaver. I checked."]
        case .heartLeaf: return ["There's a heart-shaped leaf. It's for you. Or me. Unclear.", "One of the leaves is a heart. I'm choosing not to read into it."]
        case .glow: return ["The plant is glowing a bit. Like me. I'm flattered and a bit worried.", "It glows now. Slightly. Don't make it weird."]
        case .moved: return ["The plant's moved. Two pixels to the left. I measured.", "Someone moved the pot. Not much. I noticed."]
        case .ladybird: return ["A ladybird on our plant. Seven spots. I counted.", "There's a ladybird. She's welcome. Seven spots, by the way."]
        }
    }
    /// For the menu: one line on how it's doing.
    static func status(_ p: Plant, _ now: Date = Date()) -> String {
        let d = p.age(now), how = p.dry >= 12 ? "Very sorry for itself" : p.water < 0.2 ? "Thirsty" : p.blooming ? "In flower" : p.water > 0.8 ? "Just watered" : "Doing fine"
        return "\(p.stage.title) \(p.kind == .cactus ? "cactus" : "plant"), \(d == 1 ? "1 day" : "\(d) days") old. \(how)."
    }
    static var all: [String] { first + water + notNeeded + revived + checkup + music + poke + droopy + wilted + bloomed + faded + away + Plant.Stage.allCases.flatMap { s in Plant.Kind.allCases.flatMap { grew(s, $0, days: 3) } } + Plant.Oddity.allCases.flatMap(odd) }
}

/// The plant in its pot, 40 x 48, standing on the bottom row and shown at twice the size.
/// `perk` is 0 to 1 while music plays, `beat` a little bounce on the beat, `wiggle` a shake after a poke, `face` which way
/// Glim is (for the leaves that turn to look at him) and `wet` how freshly watered it is.
enum PlantArt {
    static let pot: UInt32 = 0xC8693F, rim: UInt32 = 0xD9814F, potLo: UInt32 = 0xA9532F, soil: UInt32 = 0x4A3326, soilWet: UInt32 = 0x33241B
    static let leaf: UInt32 = 0x5DB55A, leafLo: UInt32 = 0x3E8E46, leafHi: UInt32 = 0x8FD77F, dead: UInt32 = 0xA89A5A
    static let cactus: UInt32 = 0x5FA866, cactusLo: UInt32 = 0x417F4B, spine: UInt32 = 0xEDE6C8

    static func draw(_ p: Plant, t: Double, perk: Double = 0, beat: Double = 0, wiggle: Double = 0, face: Double = 1, wet: Double = 0, now: Date = Date()) -> PixelCanvas {
        let c = PixelCanvas(40, 48), look = p.look(music: perk > 0.1)
        let sag = look == .wilted ? 1.0 : look == .droopy ? 0.6 : max(0, 0.15 - perk * 0.15)
        let sway = sin(t * (1.1 + perk * 2.2)) * (0.6 + perk * 1.6) + sin(t * 23) * wiggle * 2.2 + beat * 1.2
        let tint = look == .wilted ? 0.55 : look == .droopy ? 0.25 : 0
        func g(_ col: UInt32) -> UInt32 { mix(col, dead, tint) }
        let nudge = p.odd == .moved ? -1.0 : 0
        // The plant first, so the pot sits in front of its base.
        let base = (20.0 + nudge, 34.0)
        let top: (Double, Double)
        switch p.kind {
        case .leafy: top = leafy(c, p, base, sag: sag, sway: sway, face: face, g)
        case .cactus: top = cactusBody(c, p, base, sag: sag, sway: sway, g)
        }
        if let _ = p.bloomUntil, look != .wilted { flower(c, top.0, top.1 - 1, Plant.hues[p.bloomHue % Plant.hues.count], open: p.kind == .cactus ? 3.2 : 4, t: t) }
        // The pot.
        let x0 = 11 + nudge
        c.poly([(x0, 36), (x0 + 18, 36), (x0 + 16, 47), (x0 + 2, 47)], pot)
        c.poly([(x0 + 13, 36), (x0 + 18, 36), (x0 + 16, 47), (x0 + 12, 47)], potLo)
        c.rect(Int(x0) - 1, 33, 20, 4, rim); c.rect(Int(x0) - 1, 36, 20, 1, potLo)
        c.rect(Int(x0), 33, 18, 1, wet > 0.2 ? soilWet : soil)
        if p.stage == .seed { c.ellipse(20 + nudge, 32.6, 2.2, 1.1, wet > 0.2 ? soilWet : soil); c.set(Int(20 + nudge), 31, leafHi) }
        if p.odd == .mushroom { c.rect(Int(x0) + 14, 30, 1, 3, 0xF1E7CC); c.ellipse(x0 + 14.5, 29.5, 2.4, 1.5, 0xD9473B); c.set(Int(x0) + 14, 29, 0xFFFFFF); c.set(Int(x0) + 16, 30, 0xFFFFFF) }
        if p.odd == .snail { snail(c, x0 - 1, 32) }
        if wet > 0 { for k in 0..<3 { let y = 38 + (t * 18 + Double(k) * 4).truncatingRemainder(dividingBy: 9); c.set(Int(x0) + 4 + k * 5, Int(y), 0x8FD0FF, wet * 0.8) } }
        c.outline(Ink.dark)
        if p.odd == .glow { c.glow(20 + nudge, 22, 16, 0xFFE27A, 0.85 + sin(t * 2) * 0.1) }
        if p.odd == .ladybird { let (lx, ly) = (top.0 + 2, top.1 + 6); c.ellipse(lx, ly, 1.6, 1.3, 0xD9473B); c.set(Int(lx), Int(ly), Ink.dark); c.set(Int(lx) - 1, Int(ly) + 1, Ink.dark) }
        return c
    }

    /// Stem and leaves; returns where the top is, for a flower.
    private static func leafy(_ c: PixelCanvas, _ p: Plant, _ b: (Double, Double), sag: Double, sway: Double, face: Double, _ g: (UInt32) -> UInt32) -> (Double, Double) {
        let s = p.stage
        guard s > .seed else { return (b.0, b.1 - 1) }
        let h: Double = [0, 4, 8, 13, 18, 22][s.rawValue], pairs = [0, 1, 1, 2, 3, 4][s.rawValue]
        let lean = sway * 0.6 + sag * 7 * (sway >= 0 ? 1 : -1)
        let tx = b.0 + lean, ty = b.1 - h * (1 - sag * 0.35)
        // A gentle curve: base, a bend in the middle, the top.
        let mx = b.0 + lean * 0.35, my = (b.1 + ty) / 2
        c.line(b.0, b.1, mx, my, g(leafLo), width: 2); c.line(mx, my, tx, ty, g(leafLo), width: s >= .big ? 2 : 1)
        let size: Double = s == .sprout ? 2.6 : s == .seedling ? 3.6 : 4.6
        for i in 0..<pairs {
            let k = Double(i + 1) / Double(pairs + (s == .sprout ? 0 : 1)), x = b.0 + (tx - b.0) * k, y = b.1 + (ty - b.1) * k
            for side in [-1.0, 1.0] {
                var dir = side, up = -0.7 + sag * 1.6
                if p.odd == .facing { dir = face; up = -0.2 }
                let sz = size * (0.8 + k * 0.3) * (s == .sprout ? 1 : i == pairs - 1 ? 0.9 : 1)
                if (p.odd == .heartLeaf && side > 0 || p.odd == .noteLeaf && side < 0) && i == pairs / 2 { continue } // that one's drawn on its own, below
                leafAt(c, x, y, dir, up, sz, g)
            }
        }
        if s >= .seedling { leafAt(c, tx, ty, sway >= 0 ? 0.4 : -0.4, -1 + sag * 1.8, size * 0.8, g) } // the new one on top
        let k = Double(pairs / 2 + 1) / Double(pairs + 1), sx = b.0 + (tx - b.0) * k, sy = b.1 + (ty - b.1) * k
        if p.odd == .heartLeaf, s >= .seedling { c.line(sx, sy, sx + 5, sy - 2, g(leafLo)); heart(c, sx + 8, sy - 3, g(0x7BD46C)) }
        if p.odd == .noteLeaf, s >= .seedling { c.line(sx, sy, sx - 4, sy - 1, g(leafLo)); note(c, sx - 9, sy - 6, g(leafLo)) }
        return (tx, ty)
    }
    private static func leafAt(_ c: PixelCanvas, _ x: Double, _ y: Double, _ dx: Double, _ dy: Double, _ len: Double, _ g: (UInt32) -> UInt32) {
        let n = max(0.01, (dx * dx + dy * dy).squareRoot()), ux = dx / n, uy = dy / n, tipX = x + ux * len * 1.6, tipY = y + uy * len * 1.6
        let mx = x + ux * len * 0.8, my = y + uy * len * 0.8, w = len * 0.5
        c.poly([(x, y), (mx - uy * w, my + ux * w), (tipX, tipY), (mx + uy * w, my - ux * w)], g(leaf))
        c.line(x, y, tipX, tipY, g(leafLo)); c.set(Int(mx - uy * w * 0.4), Int(my + ux * w * 0.4), g(leafHi))
    }
    private static func cactusBody(_ c: PixelCanvas, _ p: Plant, _ b: (Double, Double), sag: Double, sway: Double, _ g: (UInt32) -> UInt32) -> (Double, Double) {
        let s = p.stage
        guard s > .seed else { return (b.0, b.1 - 1) }
        let h: Double = [0, 3, 6, 11, 15, 19][s.rawValue], w: Double = [0, 2.4, 3.4, 4.4, 5, 5.6][s.rawValue]
        let lean = sway * 0.25 + sag * 3, tall = h * (1 - sag * 0.2), cx = b.0 + lean * 0.5, cy = b.1 - tall / 2
        if s >= .big { // arms, the second only once it's grown
            c.rect(Int(cx + w - 1), Int(cy), 4, 2, g(cactus)); c.ellipse(cx + w + 3, cy - 3 - sag * 2, 1.8, 3.6, g(cactus))
            if s == .grown { c.rect(Int(cx - w - 3), Int(cy + 3), 4, 2, g(cactus)); c.ellipse(cx - w - 3, cy + 0.5 - sag * 2, 1.8, 3, g(cactus)) }
        }
        c.ellipse(cx, cy, w, tall / 2 + 0.6, g(cactus))
        c.line(cx - w * 0.4, cy - tall / 2 + 2, cx - w * 0.4 + lean * 0.2, b.1 - 1, g(cactusLo)); c.line(cx + w * 0.4, cy - tall / 2 + 2, cx + w * 0.4 + lean * 0.2, b.1 - 1, g(cactusLo))
        if s >= .seedling { for k in stride(from: 0.0, to: tall - 1, by: 3) { c.set(Int(cx - w - 0.5), Int(b.1 - 2 - k), spine); c.set(Int(cx + w + 0.5), Int(b.1 - 3 - k), spine) } }
        return (cx + lean * 0.3, b.1 - tall - 0.5)
    }
    private static func flower(_ c: PixelCanvas, _ x: Double, _ y: Double, _ hue: UInt32, open: Double, t: Double) {
        for k in 0..<5 { let a = Double(k) / 5 * 6.283 + sin(t * 0.7) * 0.15; c.ellipse(x + cos(a) * open * 0.75, y + sin(a) * open * 0.75, open * 0.55, open * 0.55, hue) }
        c.ellipse(x, y, open * 0.4, open * 0.4, 0xFFD34F); c.set(Int(x), Int(y), 0xE59A2E)
    }
    private static func heart(_ c: PixelCanvas, _ x: Double, _ y: Double, _ col: UInt32) {
        c.ellipse(x - 1.8, y - 1.2, 2.2, 2.2, col); c.ellipse(x + 1.8, y - 1.2, 2.2, 2.2, col); c.poly([(x - 4, y - 0.6), (x + 4, y - 0.6), (x, y + 4.2)], col); c.set(Int(x - 2), Int(y - 2), leafHi)
    }
    private static func note(_ c: PixelCanvas, _ x: Double, _ y: Double, _ col: UInt32) {
        c.ellipse(x, y + 5, 2.4, 1.8, col); c.line(x + 2, y + 5, x + 2, y - 2, col, width: 1); c.line(x + 2, y - 2, x + 5, y + 1, col, width: 2)
    }
    /// The snail, sat on the rim. He's been around since 1.0.
    private static func snail(_ c: PixelCanvas, _ x: Double, _ y: Double) {
        c.ellipse(x + 3, y + 1, 3.6, 1.2, 0xD8C6A0); c.ellipse(x + 3.5, y - 1.2, 2.6, 2.4, 0xC98A4B); c.set(Int(x + 3), Int(y - 1), 0x8A5A2B); c.set(Int(x + 4), Int(y - 2), 0x8A5A2B)
        c.line(x + 6, y, x + 7, y - 2.5, 0xD8C6A0)
    }
}

extension PlantArt {
    /// A little green watering can, 40 x 40. `tilt` 0 is upright, 1 is pouring; `pour` is how long it's been pouring.
    static func can(tilt: Double, flip: Bool, pour: Double?) -> PixelCanvas {
        let c = PixelCanvas(40, 40), a = tilt * 0.7, s: Double = flip ? -1 : 1
        func r(_ x: Double, _ y: Double) -> (Double, Double) { let dx = (x - 20) * s, dy = y - 22; return (20 + (dx * cos(a) - dy * sin(a)) * s, 22 + dx * sin(a) + dy * cos(a)) }
        let body = [r(13, 17), r(24, 17), r(24, 27), r(13, 27)], spout = [r(24, 24), r(32, 16), r(33, 17), r(25, 26)]
        c.poly(spout, 0x4F9A6A); c.poly(body, 0x6FC08A); c.line(r(14, 17).0, r(14, 17).1, r(23, 17).0, r(23, 17).1, 0x8FD7A3)
        let h0 = r(15, 17), h1 = r(18.5, 12), h2 = r(22, 17); c.line(h0.0, h0.1, h1.0, h1.1, 0x4F9A6A); c.line(h1.0, h1.1, h2.0, h2.1, 0x4F9A6A)
        c.outline(Ink.dark)
        if let t = pour { let tip = r(33, 16.5); for k in 0..<5 { let y = tip.1 + 2 + (t * 40 + Double(k) * 3).truncatingRemainder(dividingBy: 15); c.set(Int(tip.0 + s * Double(k % 2)), Int(y), 0x8FD0FF, 0.9) } }
        return c
    }
}
