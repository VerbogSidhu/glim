import Foundation

/// Five more little games for the handheld: boop the dust bunnies, sing along, match socks, pounce on a moth and find the toy mouse.
/// Everything that only these games need lives here and in ArcadeRules.swift, so the shared files just hand off with a `default:`.

// MARK: Shared bits

extension GameKind {
    /// Buttons on the lantern while the game runs.
    var pads: [(String, GameKey)] {
        switch self {
        case .boopPatrol: [("1", .n1), ("2", .n2), ("3", .n3), ("4", .n4)]
        case .mrrpMelody: [("Sing!", .action)]
        case .sockDrawer: [("<", .left), ("Flip", .action), (">", .right)]
        case .wigglePounce: [("Hold", .action)]
        case .wheresSqueak: [("1", .n1), ("2", .n2), ("3", .n3)]
        case .nameThatSong: [("1", .n1), ("2", .n2), ("3", .n3), ("Clue", .action)]
        default: []
        }
    }
}


extension MiniGame {
    static func makeArcade(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) -> MiniGame {
        switch k { case .mrrpMelody: MrrpMelody(k, s, c); case .sockDrawer: SockDrawer(k, s, c); case .wigglePounce: WigglePounce(k, s, c); case .wheresSqueak: WheresSqueak(k, s, c); case .nameThatSong: NameThatSong(k, s, c); default: BoopPatrol(k, s, c) }
    }
    func drawGlim(_ c: PixelCanvas, _ p: Pose, _ x: Double, _ foot: Double) { c.blit(GlimArt.draw(form, save.coat, wear: save.worn, p, custom: custom), Int(x) - GlimArt.size / 2, Int(foot) - GlimArt.footY) }
    var best: Int { max(score, save.best[kind.rawValue] ?? 0) }
}

/// What Glim says mid-game: a little bubble that never repeats the line it just said.
struct GameChatter {
    private(set) var text = "", left = 0.0
    private var last: [String] = []
    mutating func say(_ pool: [String], _ time: Double = 1.1) {
        let fresh = pool.filter { !last.contains($0) }, line = (fresh.isEmpty ? pool : fresh).randomElement() ?? ""
        text = line; left = time; last = Array((last + [line]).suffix(max(1, pool.count / 2)))
    }
    mutating func tick(_ dt: Double) { left -= dt }
    func draw(_ c: PixelCanvas, _ x: Double, _ y: Double) {
        guard left > 0, !text.isEmpty else { return }
        let w = c.textWidth(text) + 6, bx = max(1, min(c.w - w - 1, Int(x) - w / 2)), by = Int(y)
        c.rect(bx, by, w, 11, Ink.dark); c.rect(bx + 1, by + 1, w - 2, 9, Ink.cream)
        let tail = max(bx + 3, min(bx + w - 5, Int(x))); c.rect(tail, by + 10, 3, 2, Ink.cream); c.rect(tail + 1, by + 12, 1, 1, Ink.dark)
        c.text(text, bx + 3, by + 2, Ink.dark)
    }
}

/// Little floating words and sparkles that drift up and fade.
struct Pops {
    private var items: [(x: Double, y: Double, text: String, col: RGB, age: Double)] = []
    mutating func add(_ text: String, _ x: Double, _ y: Double, _ col: RGB = 0xFFE27A) { items.append((x, y, text, col, 0)) }
    mutating func tick(_ dt: Double) { for i in items.indices { items[i].age += dt; items[i].y -= 18 * dt }; items.removeAll { $0.age > 0.8 } }
    func draw(_ c: PixelCanvas) { for p in items where p.age < 0.8 { c.text(p.text, Int(p.x) - c.textWidth(p.text) / 2, Int(p.y), p.col, shadow: Ink.dark) } }
}

// MARK: Boop Patrol

/// Dust bunnies pop out of four flowerpots. Boop them! The snail is just napping, leave him be.
final class BoopPatrol: MiniGame {
    private struct Pop { var hole: Int, kind: Int, age = 0.0, stay: Double, booped: Double? = nil } // kind 0 dust bunny, 1 golden bunny, 2 napping snail
    private var up: [Pop] = [], next = 0.7, lives = 3, combo = 0, paw: (hole: Int, left: Double)?, oops = 0.0, cheer = 0.0, words = Pops(), chat = GameChatter()
    private let length = 40.0
    private func hx(_ i: Int) -> Double { Double(21 + i * 42) }
    private func rise(_ m: Pop) -> Double {
        if let b = m.booped { return max(0, 1 - b / 0.3) }
        if m.age > m.stay { return max(0, 1 - (m.age - m.stay) / 0.2) }
        return min(1, m.age / 0.14)
    }
    override func update(_ dt: Double) {
        super.update(dt); next -= dt; oops -= dt; cheer -= dt; words.tick(dt); chat.tick(dt)
        if let p = paw { paw = p.left > dt ? (p.hole, p.left - dt) : nil }
        if next <= 0 {
            next = max(0.38, 0.95 - t * 0.016)
            let free = (0..<4).filter { h in !up.contains { $0.hole == h } }
            if let h = free.randomElement() {
                let roll = Double.random(in: 0...1), kind = roll < 0.08 ? 1 : roll < 0.08 + min(0.3, 0.12 + t * 0.005) ? 2 : 0
                up.append(Pop(hole: h, kind: kind, stay: kind == 2 ? 1.9 : max(0.62, 1.35 - t * 0.018)))
            }
        }
        for i in up.indices { up[i].age += dt; if up[i].booped != nil { up[i].booped! += dt } }
        up.removeAll { m in
            if let b = m.booped { return b > 0.3 }
            if m.age > m.stay + 0.2 { if m.kind != 2 { combo = 0 }; return true }
            return false
        }
        if lives <= 0 || t >= length { over = true }
    }
    private func boop(_ h: Int) {
        guard !over else { return }
        paw = (h, 0.16)
        guard let i = up.firstIndex(where: { $0.hole == h && $0.booped == nil && $0.age < $0.stay + 0.05 }) else { combo = 0; sound(.tap); return }
        up[i].booped = 0
        if up[i].kind == 2 { lives -= 1; combo = 0; oops = 0.8; sound(.eek); words.add("ZZ?!", hx(h), 70, 0xC9C6F2); chat.say(["eep! sorry snail", "he was napping :<", "oh no", "shh shh shh"]); return }
        let gain = (up[i].kind == 1 ? 3 : 1) + min(2, combo / 10)
        score += gain; combo += 1; cheer = 0.3; sound(up[i].kind == 1 ? .coin : .boop)
        words.add(up[i].kind == 1 ? "+\(gain)!" : "BOOP", hx(h), 72, up[i].kind == 1 ? 0xFFE27A : 0xFFFFFF)
        if combo > 0, combo % 8 == 0 { chat.say(["boop boop boop", "bap bap", "unstoppable", "hehe", "paws of justice"]) }
    }
    override func press(_ k: GameKey) { switch k { case .n1: boop(0); case .n2: boop(1); case .n3: boop(2); case .n4: boop(3); default: break } }
    override func click(_ x: Double, _ y: Double) { if y > 60 { boop(max(0, min(3, Int(x / 42)))) } }
    private func critter(_ c: PixelCanvas, _ m: Pop, _ x: Double, _ y: Double) {
        let hit = m.booped != nil
        switch m.kind {
        case 2: // a lilac snail asleep in a little nightcap
            c.ellipse(x - 3, y + 6, 11, 4, Ink.dark); c.ellipse(x - 3, y + 6, 10, 3, 0xD9C7A3)
            c.ellipse(x + 2, y - 1, 8, 8, Ink.dark); c.ellipse(x + 2, y - 1, 7, 7, 0xC9A2E8); c.ellipse(x + 2, y - 1, 4, 4, 0xA77FD0); c.ellipse(x + 2, y - 1, 1.5, 1.5, 0xE8D8FA)
            c.ellipse(x - 9, y + 1, 4, 4, Ink.dark); c.ellipse(x - 9, y + 1, 3, 3, 0xD9C7A3)
            c.rect(Int(x) - 11, Int(y), 2, 1, Ink.dark); c.rect(Int(x) - 8, Int(y), 2, 1, Ink.dark)
            c.poly([(x - 12, y - 2), (x - 6, y - 2), (x - 13, y - 9)], 0x6F8FE0); c.ellipse(x - 13, y - 9, 1.5, 1.5, 0xFFFFFF)
            if !hit { c.text("z", Int(x) + 8, Int(y - 16 - (t * 6).truncatingRemainder(dividingBy: 5)), 0xFFFFFF) }
        default: // a round dust bunny, or a golden one
            let gold = m.kind == 1, fur: RGB = gold ? 0xFFD257 : 0x9C9FB6, fluff: RGB = gold ? 0xFFF0A8 : 0xC7CADA, sq = hit ? 3.0 : 0
            if gold { c.glow(x, y, 15, 0xFFE27A, 0.45) }
            for (ex, tilt) in [(-4.0, -2.0), (4, 2)] { c.ellipse(x + ex + tilt, y - 10 + sq, 2.5, 5, Ink.dark); c.ellipse(x + ex + tilt, y - 10 + sq, 1.5, 4, fur) }
            c.ellipse(x, y + sq / 2, 10, 9 - sq, Ink.dark); c.ellipse(x, y + sq / 2, 9, 8 - sq, fur)
            for k in 0..<6 { let a = Double(k) * 1.05 + 0.3; c.ellipse(x + cos(a) * 8, y + sin(a) * 7 + sq / 2, 2.2, 2, fluff) }
            if hit { c.text(">", Int(x) - 6, Int(y) - 2, Ink.dark); c.text("<", Int(x) + 2, Int(y) - 2, Ink.dark) } else {
                c.rect(Int(x) - 4, Int(y) - 2, 2, 2, Ink.dark); c.rect(Int(x) + 3, Int(y) - 2, 2, 2, Ink.dark)
                c.set(Int(x) - 1, Int(y) + 2, Ink.dark); c.set(Int(x), Int(y) + 3, Ink.dark); c.set(Int(x) + 1, Int(y) + 2, Ink.dark); c.set(Int(x) + 2, Int(y) + 3, Ink.dark); c.set(Int(x) + 3, Int(y) + 2, Ink.dark)
                c.rect(Int(x) - 7, Int(y) + 1, 2, 1, 0xF2A3B8); c.rect(Int(x) + 6, Int(y) + 1, 2, 1, 0xF2A3B8)
            }
        }
    }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 14.5, weather: .clear, t: t)
        for i in 0..<8 { c.ellipse(Double(i) * 24 + 6, 84, 16, 8 + SceneArt.noise(i + 40) * 6, 0x7CB86E) }
        c.rect(0, 84, c.w, 42, 0x5F9E5A); c.rect(0, 84, c.w, 1, 0x9AD47F)
        var p = Pose(t: t); p.lookY = 0.6
        if let a = paw { p.lookX = (hx(a.hole) - 84) / 63; p.paws = .cheer; p.mouth = .grin }
        if oops > 0 { p.eyes = .wide; p.mouth = .gasp; p.mark = .sweat; p.paws = .cheeks } else if combo >= 8 { p.eyes = .sparkle; p.mark = .shine } else if cheer > 0 { p.eyes = .happy }
        if paw == nil, oops <= 0 { p.mouth = combo >= 3 ? .blep : .smile }
        drawGlim(c, p, 84, 86)
        for i in 0..<4 {
            let x = hx(i)
            c.ellipse(x, 104, 15, 4.5, Ink.dark); c.ellipse(x, 104, 14, 3.5, 0x2B1D16)
            if let m = up.first(where: { $0.hole == i }) { let r = rise(m); if r > 0 { critter(c, m, x, 104 - r * 14) } }
            // The pot's front rim hides whatever is still below ground.
            c.poly([(x - 16, 106), (x + 16, 106), (x + 12, 124), (x - 12, 124)], 0xC0663F); c.rect(Int(x) - 17, 104, 34, 5, Ink.dark); c.rect(Int(x) - 16, 105, 32, 3, 0xE08A5C)
            c.rect(Int(x) - 12, 112, 24, 1, 0xA2532F); c.text("\(i + 1)", Int(x) - 2, 114, 0xFFE2C8)
        }
        if let a = paw { pawPrint(c, hx(a.hole), 86 + a.left * 30, save.coat, size: 7) }
        words.draw(c); chat.draw(c, 84, 14)
        hud(c, String(repeating: "*", count: max(0, lives)) + " \(max(0, Int((length - t).rounded(.up))))")
    }
}

// MARK: Mrrp Melody

/// Paw-print notes slide in along a little staff; tap as each reaches the ring and Glim sings it.
final class MrrpMelody: MiniGame {
    private struct Note { var at: Double, pitch: Int, hit = false }
    private var notes: [Note] = [], lastAt = 1.6, misses = 0, combo = 0, sing = 0.0, flash = 0.0, sour = 0.0, words = Pops(), chat = GameChatter()
    private let ring = 62.0, speed = 62.0, length = 60.0, colors: [RGB] = [0xFF7A6B, 0xFFD257, 0x6FDDB8, 0xA79BF0]
    private var beat: Double { 60 / (92 + min(44, t * 0.9)) }
    private func y(_ pitch: Int) -> Double { Double(78 - pitch * 10) }
    override func update(_ dt: Double) {
        super.update(dt); sing -= dt; flash -= dt; sour -= dt; words.tick(dt); chat.tick(dt)
        while lastAt < t + 2.4, lastAt < length - 1 {
            let gap: [Double] = t < 12 ? [1, 1, 2] : [0.5, 1, 1, 1, 1.5, 2]
            lastAt += beat * gap.randomElement()!
            let prev = notes.last?.pitch ?? 1
            notes.append(Note(at: lastAt, pitch: max(0, min(3, prev + Int.random(in: -1...1) * (Bool.random() ? 1 : 2)))))
        }
        for i in notes.indices where !notes[i].hit && notes[i].at < t - 0.16 { notes[i].hit = true; miss() }
        notes.removeAll { $0.at < t - 1 }
        if misses >= 8 || t >= length { over = true }
    }
    private func miss() {
        misses += 1; combo = 0; sour = 0.4; sound(.thud)
        if misses == 4 { chat.say(["oops a sour note", "la la... la?", "mrrp??"]) }
    }
    private func tap() {
        guard !over else { return }
        guard let i = notes.indices.filter({ !notes[$0].hit }).min(by: { abs(notes[$0].at - t) < abs(notes[$1].at - t) }), abs(notes[i].at - t) < 0.2 else { combo = 0; sound(.tap); return }
        let off = abs(notes[i].at - t), pitch = notes[i].pitch
        notes[i].hit = true; combo += 1; sing = 0.25; flash = 0.18
        let perfect = off < 0.065, gain = (perfect ? 3 : 1) + combo / 20
        score += gain; words.add(perfect ? "PURRFECT" : "NYA", ring, y(pitch) - 12, perfect ? 0xFFE27A : 0xFFFFFF)
        sound(combo % 6 == 0 ? (Bool.random() ? .mrrp : .nya) : .tone(pitch))
        if combo > 0, combo % 12 == 0 { chat.say(["la la la", "mrrrrp!", "encore!!", "i'm a star", "purr purr"]) }
    }
    override func press(_ k: GameKey) { if k == .action { tap() } }
    override func click(_ x: Double, _ y: Double) { tap() }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 20.8, weather: .clear, t: t)
        // A little stage with footlights.
        c.rect(0, 104, c.w, 22, 0x4A2E3A); c.rect(0, 104, c.w, 2, 0x8A5A6A)
        for i in 0..<8 { let x = Double(10 + i * 21); c.glow(x, 106, 7, colors[i % 4], 0.25 + (sing > 0 ? 0.2 : 0)); c.rect(Int(x) - 2, 105, 4, 2, 0xFFE9A0) }
        for k in 0..<4 { c.rect(Int(ring) - 10, Int(y(k)), c.w, 1, 0xD8D2F5, 0.35) }
        c.glow(ring, 63, flash > 0 ? 30 : 18, flash > 0 ? 0xFFE27A : 0xA79BF0, flash > 0 ? 0.6 : 0.25)
        c.frame(Int(ring) - 7, 42, 15, 44, sour > 0 ? 0xFF7A6B : Ink.brassHi); c.frame(Int(ring) - 6, 43, 13, 42, Ink.dark)
        for n in notes where !n.hit {
            let x = ring + (n.at - t) * speed
            guard x < Double(c.w) + 10 else { continue }
            let col = colors[n.pitch], yy = y(n.pitch)
            c.ellipse(x, yy, 6, 5, Ink.dark); c.ellipse(x, yy, 5, 4, col); c.ellipse(x, yy + 1, 2, 1.6, mix(col, 0xFFFFFF, 0.5))
            for k in [-1.0, 0, 1] { c.ellipse(x + k * 3.5, yy - 5 - (k == 0 ? 1 : 0), 1.6, 1.6, col) }
        }
        let bob = abs(sin(t * .pi / beat)) * 2
        var p = Pose(t: t); p.lift = bob; p.lookX = 0.7; p.lookY = -0.3; p.paws = .hug
        if sing > 0 { p.eyes = .closed; p.mouth = .gasp; p.blush = true; p.paws = .cheer } else if sour > 0 { p.eyes = .squint; p.mouth = .wobble } else if combo >= 12 { p.eyes = .sparkle; p.mouth = .blep; p.mark = .shine }
        drawGlim(c, p, 24, 116)
        words.draw(c); chat.draw(c, 30, 30)
        hud(c, "COMBO \(combo)  " + String(repeating: "*", count: max(0, 8 - misses)))
    }
}

// MARK: Sock Drawer

/// A drawer full of loose socks. Flip two at a time and pair them up before the drawer shuts.
final class SockDrawer: MiniGame {
    private var cards: [Int] = [], open: [Int] = [], done: Set<Int> = [], cursor = 0, wait = 0.0, clock = 50.0, peek = 1.4, streak = 0, round = 0, deal = 0.0, cheer = 0.0, huh = 0.0, words = Pops(), chat = GameChatter()
    private let socks: [(RGB, RGB, Int)] = [(0xFF7A6B, 0xFFFFFF, 0), (0x6FDDB8, 0x2F6A48, 1), (0xFFD257, 0xE5566D, 2), (0xA79BF0, 0xFFFFFF, 3), (0x8FD3FF, 0x23647F, 0), (0xF2A3B8, 0x97426F, 1), (0xC98645, 0xF3CF8E, 3), (0x7C6FD6, 0xFFE27A, 2), (0xE5E1F2, 0x5D6178, 4), (0x9AD47F, 0xFF7A6B, 4)]
    override init(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) { super.init(k, s, c); shuffle() }
    private func shuffle() { let kinds = Array(socks.indices.shuffled().prefix(6)); cards = (kinds + kinds).shuffled(); done = []; open = []; peek = max(0.6, 1.4 - Double(round) * 0.2) }
    private func cell(_ i: Int) -> (x: Int, y: Int) { (60 + (i % 4) * 27, 16 + (i / 4) * 33) }
    override func update(_ dt: Double) {
        super.update(dt); words.tick(dt); chat.tick(dt); cheer -= dt; huh -= dt
        if peek > 0 { peek -= dt; return }
        if deal > 0 { deal -= dt; if deal <= 0 { round += 1; clock += 16; shuffle() }; return }
        clock -= dt
        if wait > 0 { wait -= dt; if wait <= 0 { open = [] } }
        if clock <= 0 { over = true }
    }
    private func flip(_ i: Int) {
        guard !over, peek <= 0, deal <= 0, wait <= 0, !done.contains(i), !open.contains(i), open.count < 2 else { return }
        open.append(i); cursor = i; sound(.tap)
        guard open.count == 2 else { return }
        let a = open[0], b = open[1]
        if cards[a] == cards[b] {
            done.formUnion([a, b]); open = []; streak += 1; score += streak; cheer = 0.6; sound(.coin)
            let at = cell(b); words.add(streak > 1 ? "+\(streak)" : "+1", Double(at.x + 12), Double(at.y))
            if streak >= 3 { chat.say(["a pair", "matchy matchy", "socks!!", "sniff sniff... yes", "toasty toes"]) }
            if done.count == cards.count { score += 5; deal = 1; sound(.done); chat.say(["all paired!", "drawer: tidy", "more socks pls", "i love laundry day"]) }
        } else { wait = 0.75; streak = 0; huh = 0.75; sound(.boing); if Int.random(in: 0..<3) == 0 { chat.say(["hmm..", "not twins", "close!", "that one's a liar"]) } }
    }
    override func press(_ k: GameKey) {
        switch k { case .left: cursor = (cursor + cards.count - 1) % cards.count; case .right: cursor = (cursor + 1) % cards.count; case .action: flip(cursor); default: break }
    }
    override func click(_ x: Double, _ y: Double) {
        for i in cards.indices { let at = cell(i); if x >= Double(at.x), x < Double(at.x + 24), y >= Double(at.y), y < Double(at.y + 30) { flip(i); return } }
    }
    private func sock(_ c: PixelCanvas, _ kind: Int, _ x: Int, _ y: Int) {
        let (body, trim, pattern) = socks[kind]
        c.rect(x + 7, y + 3, 9, 15, Ink.dark); c.ellipse(Double(x) + 13, Double(y) + 20, 8, 5, Ink.dark)
        c.rect(x + 8, y + 4, 7, 15, body); c.ellipse(Double(x) + 13, Double(y) + 20, 7, 4, body)
        c.rect(x + 8, y + 4, 7, 3, trim); c.ellipse(Double(x) + 18, Double(y) + 21, 2.5, 2.5, trim)
        switch pattern {
        case 0: for k in [9, 13] { c.rect(x + 8, y + k, 7, 2, trim) }
        case 1: for (dx, dy) in [(9, 9), (12, 12), (10, 15), (14, 19)] { c.rect(x + dx, y + dy, 2, 2, trim) }
        case 2: c.rect(x + 10, y + 11, 2, 2, trim); c.rect(x + 13, y + 11, 2, 2, trim); c.rect(x + 10, y + 13, 5, 2, trim); c.rect(x + 11, y + 15, 3, 1, trim)
        case 3: c.rect(x + 11, y + 10, 1, 5, trim); c.rect(x + 9, y + 12, 5, 1, trim)
        default: for k in stride(from: 8, to: 15, by: 2) { c.rect(x + k, y + 8, 1, 10, trim) }
        }
    }
    override func draw(_ c: PixelCanvas) {
        c.rect(0, 0, c.w, c.h, 0x3B3160); for i in 0..<30 { c.rect(Int(SceneArt.noise(i) * 168), Int(SceneArt.noise(i + 90) * 126), 2, 2, 0x4C4178) }
        c.rect(56, 12, 110, 104, Ink.woodLo); c.rect(57, 13, 108, 102, Ink.wood)
        for i in cards.indices {
            let at = cell(i), shown = peek > 0 || open.contains(i) || done.contains(i)
            if done.contains(i) { c.rect(at.x, at.y, 24, 30, 0x6B4A33) } else { c.rect(at.x, at.y, 24, 30, Ink.dark); c.rect(at.x + 1, at.y + 1, 22, 28, shown ? Ink.cream : 0x8A6142) }
            if shown { sock(c, cards[i], at.x, at.y + 2) } else { pawPrint(c, Double(at.x + 12), Double(at.y + 16), save.coat, size: 4); c.rect(at.x + 1, at.y + 1, 22, 1, 0xA87E5B) }
            if i == cursor, peek <= 0 { c.frame(at.x - 1, at.y - 1, 26, 32, Ink.brassHi) }
        }
        let look = cell(cursor)
        var p = Pose(t: t); p.lookX = min(1, Double(look.x - 28) / 90); p.lookY = Double(look.y - 50) / 50
        if cheer > 0 { p.eyes = .happy; p.mouth = .blep; p.paws = .cheer; p.blush = true } else if huh > 0 { p.eyes = .squint; p.mouth = .flat; p.mark = .what } else if peek > 0 { p.eyes = .wide; p.perk = 1 }
        drawGlim(c, p, 28, 122)
        words.draw(c); chat.draw(c, 30, 40)
        hud(c, peek > 0 ? "LOOK!" : "\(max(0, Int(clock.rounded(.up))))")
    }
}

// MARK: Wiggle Pounce

/// A fluffy moth flutters over the grass. Wiggle (hold), then pounce (let go). The longer the wiggle, the further the leap, but it swings back.
final class WigglePounce: MiniGame {
    private enum Phase { case ready, wiggle, leap, land }
    private var phase = Phase.ready, charge = 0.0, power = 0.0, from = 26.0, to = 0.0, air = 0.0, rest = 0.0, x = 26.0
    private var moth = 110.0, home = 110.0, drift = 1.0, misses = 0, got = false, words = Pops(), chat = GameChatter()
    private let ground = 108.0, length = 75.0
    private var reach: Double { from + 14 + power * 124 }
    override func update(_ dt: Double) {
        super.update(dt); words.tick(dt); chat.tick(dt)
        let wander = 6 + min(26, Double(score) * 2.4)
        moth += drift * (12 + Double(score) * 1.6) * dt; if abs(moth - home) > wander { drift = moth > home ? -1 : 1 }
        switch phase {
        case .ready: if held.contains(.action) { phase = .wiggle; charge = 0 }
        case .wiggle:
            charge += dt; power = (1 - cos(charge * (2.4 + Double(score) * 0.08))) / 2
            if !held.contains(.action) { phase = .leap; air = 0; to = reach; sound(.jump) }
        case .leap:
            air += dt / 0.5; x = from + (to - from) * min(1, air)
            if air >= 1 { land() }
        case .land:
            rest -= dt
            if rest <= 0 { x = from; phase = .ready; if got { home = .random(in: 62...150); moth = home } }
        }
        if misses >= 3 || t >= length { over = true }
    }
    private func land() {
        phase = .land; rest = 0.9; x = to
        let off = abs(to - moth)
        got = off < 9
        if got {
            let perfect = off < 3.5; score += perfect ? 2 : 1; sound(.coin); words.add(perfect ? "PERFECT" : "GOT IT", to, 70)
            chat.say(["got it", "mine!!", "gentle paws", "friend caught", "hehe wiggle power"])
        } else {
            misses += 1; sound(.boing); home = .random(in: 62...150)
            chat.say(["hm?", "where'd it go", "i meant that", "it cheated", "too much wiggle"])
        }
    }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 18.6, weather: .clear, t: t)
        for i in 0..<9 { c.ellipse(Double(i) * 22, ground - 2, 14, 6 + SceneArt.noise(i + 7) * 5, 0x4F7D4F) }
        c.rect(0, Int(ground), c.w, c.h - Int(ground), 0x5F9E5A); c.rect(0, Int(ground), c.w, 1, 0x9AD47F)
        for i in 0..<28 { let gx = Int(SceneArt.noise(i + 300) * 168); c.rect(gx, Int(ground) - 2, 1, 3, 0x9AD47F) }
        // The moth: round and fluffy, more snack-sized friend than bug.
        let caught = phase == .land && got, mx = caught ? to : moth, my = caught ? ground - 22 : ground - 16 + sin(t * 3) * 4, flap = caught ? 0.2 : abs(sin(t * 14))
        if !caught || Int(t * 6) % 2 == 0 {
            for s in [-1.0, 1] { c.ellipse(mx + s * 5, my - 2, 4.5, 2 + flap * 3, Ink.dark); c.ellipse(mx + s * 5, my - 2, 3.5, 1.5 + flap * 3, 0xF1E7FF); c.set(Int(mx + s * 5), Int(my - 2), 0xC9A2E8) }
            c.ellipse(mx, my, 3.5, 4, Ink.dark); c.ellipse(mx, my, 2.6, 3, 0xFFF4E0)
            c.set(Int(mx) - 1, Int(my) - 1, Ink.dark); c.set(Int(mx) + 1, Int(my) - 1, Ink.dark); c.line(mx - 1, my - 4, mx - 3, my - 7, Ink.dark); c.line(mx + 1, my - 4, mx + 3, my - 7, Ink.dark)
        }
        // A faint guide for the first few pounces.
        if phase == .wiggle, score < 3, Int(t * 10) % 2 == 0 { c.ellipse(reach, ground + 2, 5, 1.5, 0xFFFFFF, 0.5) }
        var p = Pose(t: t); p.lookX = 1; p.lookY = 0.3
        var gx = x
        switch phase {
        case .ready: p.eyes = .wide; p.perk = 0.6; p.mouth = .small
        case .wiggle: p.eyes = .wide; p.perk = 1; p.squash = 0.18 + power * 0.18; p.mouth = .small; gx += sin(t * 34) * (0.8 + power)
        case .leap: p.lift = sin(min(1, air) * .pi) * (26 + power * 20); p.squash = -0.25; p.paws = .cheer; p.mouth = .gasp
        case .land: if got { p.eyes = .happy; p.mouth = .blep; p.paws = .hug; p.mark = .love; p.blush = true } else { p.eyes = .dots; p.mark = .what; p.mouth = .flat }
        }
        drawGlim(c, p, gx, ground + 2)
        // Power swing: a little bar that fills and empties while he wiggles.
        if phase == .wiggle || phase == .leap { c.rect(6, 16, 42, 6, Ink.dark); c.rect(7, 17, Int(40 * power), 4, mix(0x6FDDB8, 0xFF7A6B, power)) }
        words.draw(c); chat.draw(c, gx, 22)
        hud(c, String(repeating: "*", count: max(0, 3 - misses)) + " BEST \(best)")
    }
}

// MARK: Where's Squeak?

/// Squeak the toy mouse hides under one of three teacups, then the cups shuffle. Glim helps watch... at first.
final class WheresSqueak: MiniGame {
    private enum Phase { case show, shuffle, pick, reveal }
    private var phase = Phase.show, clock = 1.4, slot = [0, 1, 2], swap: (a: Int, b: Int, k: Double)?, swapsLeft = 0, lives = 3, chosen: Int?, right = false, words = Pops(), chat = GameChatter()
    private let xs = [38.0, 84, 130], cupColors: [RGB] = [0xF2A3B8, 0x8FD3FF, 0xFFD257]
    private var squeakCup = 0
    private var round: Int { score }
    private var swapTime: Double { max(0.17, 0.46 - Double(round) * 0.03) }
    private func cupX(_ cup: Int) -> (x: Double, y: Double) {
        guard let s = swap, cup == s.a || cup == s.b else { return (xs[slot[cup]], 0) }
        let e = (1 - cos(s.k * .pi)) / 2, other = cup == s.a ? s.b : s.a, fromX = xs[slot[cup]], toX = xs[slot[other]]
        return (fromX + (toX - fromX) * e, sin(s.k * .pi) * (cup == s.a ? -6 : 4))
    }
    override init(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) { super.init(k, s, c); squeakCup = Int.random(in: 0..<3) }
    override func update(_ dt: Double) {
        super.update(dt); words.tick(dt); chat.tick(dt); clock -= dt
        switch phase {
        case .show: if clock <= 0 { phase = .shuffle; swapsLeft = 3 + round + round / 3; nextSwap() }
        case .shuffle:
            if var s = swap { s.k += dt / swapTime; if s.k >= 1 { let a = slot[s.a]; slot[s.a] = slot[s.b]; slot[s.b] = a; swap = nil; nextSwap() } else { swap = s } }
        case .pick: break
        case .reveal:
            if clock <= 0 {
                if lives <= 0 { over = true; return }
                phase = .show; clock = 1.1; chosen = nil; if right { squeakCup = Int.random(in: 0..<3) }
            }
        }
    }
    private func nextSwap() {
        guard swapsLeft > 0 else { phase = .pick; return }
        swapsLeft -= 1; let a = Int.random(in: 0..<3), b = (a + Int.random(in: 1...2)) % 3; swap = (a, b, 0); sound(.tick)
    }
    private func pick(_ s: Int) {
        guard phase == .pick, !over, let cup = slot.firstIndex(of: s) else { return }
        chosen = cup; right = cup == squeakCup; phase = .reveal; clock = 1.3
        if right { score += 1; sound(.coin); words.add("SQUEAK!", xs[s], 56); if round % 3 == 0 || round > 6 { chat.say(["found you", "squeak squeak", "hehe gotcha", "best friend", "boop the mouse"]) } }
        else { lives -= 1; sound(.eek); chat.say(["empty..", "sneaky mouse", ":<", "he was right there", "cups are liars"]) }
    }
    override func press(_ k: GameKey) { switch k { case .n1: pick(0); case .n2: pick(1); case .n3: pick(2); default: break } }
    override func click(_ x: Double, _ y: Double) { if y > 50 { pick(max(0, min(2, Int((x - 15) / 46)))) } }
    private func squeak(_ c: PixelCanvas, _ x: Double, _ y: Double) {
        c.line(x + 7, y + 2, x + 13, y - 2 + sin(t * 9) * 2, 0xF2A3B8)
        c.ellipse(x, y, 8, 5.5, Ink.dark); c.ellipse(x, y, 7, 4.5, 0xB8BCD0); c.ellipse(x - 5, y - 5, 3.5, 3.5, Ink.dark); c.ellipse(x - 5, y - 5, 2.6, 2.6, 0xF2A3B8)
        c.rect(Int(x) - 4, Int(y) - 1, 2, 2, Ink.dark); c.rect(Int(x) - 8, Int(y), 2, 2, 0xE5566D); c.rect(Int(x) + 2, Int(y) + 3, 2, 1, 0xFFFFFF)
    }
    override func draw(_ c: PixelCanvas) {
        c.rect(0, 0, c.w, c.h, 0x2F3A5C); for i in 0..<7 { c.rect(i * 26, 0, 13, 84, 0x35416A) }
        c.rect(118, 18, 34, 28, Ink.dark); SceneArt.sky(c, 119, 19, 32, 26, hour: 21, weather: .clear, t: t); c.rect(134, 19, 1, 26, Ink.dark)
        // Glim peeks over the table edge.
        var p = Pose(t: t); p.lookY = 0.8; p.paws = .rest
        switch phase {
        case .show: p.eyes = .wide; p.perk = 1; p.lookX = (xs[slot[squeakCup]] - 84) / 50
        case .shuffle:
            if round < 3 { p.lookX = (cupX(squeakCup).x - 84) / 50; p.eyes = .wide } else if round < 6 { p.lookX = sin(t * 7) * 0.8; p.mark = .sweat } else { p.eyes = .dizzy; p.mouth = .wobble }
        case .pick: p.eyes = .squint; p.mouth = .small; p.lookX = sin(t * 1.5) * 0.6
        case .reveal: if right { p.eyes = .happy; p.mouth = .blep; p.paws = .cheer; p.blush = true } else { p.eyes = .teary; p.mouth = .frown }
        }
        drawGlim(c, p, 84, 92)
        c.rect(0, 84, c.w, 42, 0xA8754F); c.rect(0, 84, c.w, 2, 0xD9A374); c.rect(0, 118, c.w, 8, 0x7A5236)
        let lifted = phase == .show || phase == .reveal
        for cup in 0..<3 {
            let at = cupX(cup), raise = lifted && (phase == .show ? cup == squeakCup : cup == chosen || (!right && cup == squeakCup)) ? 18.0 : 0, base = 108 + at.y - raise
            if cup == squeakCup, raise > 0 { squeak(c, at.x, 104) }
            let col = cupColors[cup]
            c.ellipse(at.x, 109, 15, 3, 0x7A5236, raise > 0 ? 0.4 : 0.8)
            c.poly([(at.x - 15, base), (at.x + 15, base), (at.x + 10, base - 20), (at.x - 10, base - 20)], Ink.dark)
            c.poly([(at.x - 14, base - 1), (at.x + 14, base - 1), (at.x + 9, base - 19), (at.x - 9, base - 19)], col)
            c.rect(Int(at.x) - 9, Int(base) - 21, 18, 3, Ink.dark); c.rect(Int(at.x) - 8, Int(base) - 20, 16, 1, mix(col, 0xFFFFFF, 0.5))
            c.ellipse(at.x + 15, base - 10, 4, 5, Ink.dark); c.ellipse(at.x + 15, base - 10, 2, 3, 0x2F3A5C)
            c.rect(Int(at.x) - 12, Int(base) - 5, 24, 2, mix(col, 0xFFFFFF, 0.55)); c.ellipse(at.x, base - 11, 2, 2, 0xFFFFFF, 0.8)
        }
        if phase == .pick { for s in 0..<3 { c.text("\(s + 1)", Int(xs[s]) - 2, 112, Int(t * 3) % 2 == 0 ? Ink.cream : Ink.brassHi) } }
        words.draw(c); chat.draw(c, 84, 14)
        hud(c, String(repeating: "*", count: max(0, lives)) + (phase == .pick ? " WHICH ONE?" : phase == .shuffle ? " WATCH..." : ""))
    }
}
