import Foundation

enum GameKey { case left, right, action, n1, n2, n3, n4 }

/// Three small original games, all drawn on the handheld's screen.
class MiniGame {
    let kind: GameKind
    let save: Save, custom: PixelCanvas?
    var t = 0.0, score = 0, over = false
    var held: Set<GameKey> = []
    var sound: (Sound.Cue) -> Void = { _ in }
    init(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) { kind = k; save = s; custom = c }
    func update(_ dt: Double) { t += dt }
    func draw(_ c: PixelCanvas) {}
    func press(_ k: GameKey) {}
    func click(_ x: Double, _ y: Double) {}
    func point(_ x: Double) {}

    var form: Form { save.form == .egg ? .spark : save.form }
    func hud(_ c: PixelCanvas, _ right: String) {
        c.rect(0, 0, c.w, 11, 0x1B1533, 0.65)
        c.text("\(score)", 4, 2, 0xFFE27A); c.text(right, c.w - c.textWidth(right) - 4, 2, 0xFFFFFF)
    }
    static func make(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) -> MiniGame {
        switch k { case .crumbRain: CrumbRain(k, s, c); case .echoLanterns: EchoLanterns(k, s, c); case .rolyHill: RolyHill(k, s, c); case .starFishing: StarFishing(k, s, c); case .snackTower: SnackTower(k, s, c); default: makeArcade(k, s, c) }
    }
}

final class CrumbRain: MiniGame {
    private struct Drop { var x: Double, y: Double, v: Double, food: Food? }
    private var drops: [Drop] = [], x = 84.0, goal = 84.0, next = 0.4, lives = 3, hurt = 0.0, happy = 0.0, flip = false, stride = 0.0
    private let length = 45.0

    override func update(_ dt: Double) {
        super.update(dt)
        if held.contains(.left) { goal = x - 12 }; if held.contains(.right) { goal = x + 12 }
        let dx = max(-130 * dt, min(130 * dt, goal - x))
        if abs(dx) > 0.2 { flip = dx < 0; stride += dt * 14 } else { stride = 0 }
        x = max(12, min(156, x + dx)); hurt -= dt; happy -= dt; next -= dt
        if next <= 0 {
            next = max(0.32, 0.85 - t * 0.012)
            let soot = Double.random(in: 0...1) < 0.24 + t * 0.004
            drops.append(Drop(x: .random(in: 10...158), y: 4, v: .random(in: 34...52) + t * 0.9, food: soot ? nil : Food.basics.randomElement()!))
        }
        for i in drops.indices { drops[i].y += drops[i].v * dt }
        drops.removeAll { d in
            if abs(d.x - x) < 13, d.y > 82, d.y < 108 {
                if let f = d.food { score += f == .starcandy ? 3 : 1; happy = 0.35; sound(.coin) } else { lives -= 1; hurt = 0.7; sound(.hurt) }
                return true
            }
            return d.y > 122
        }
        if lives <= 0 || t >= length { over = true }
    }
    override func point(_ px: Double) { goal = px }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 17.6, weather: .cloudy, t: t)
        for i in 0..<9 { c.ellipse(Double(i) * 22, 116, 18, 12 + SceneArt.noise(i) * 10, 0x4A4380) }
        c.rect(0, 112, c.w, 14, 0x3A3468); c.rect(0, 112, c.w, 1, 0x7C6FD6)
        for d in drops {
            if let f = d.food { c.blit(SceneArt.icon(f), Int(d.x) - 7, Int(d.y) - 7) } else {
                c.ellipse(d.x, d.y, 6, 6, 0x1B1533); c.ellipse(d.x - 4, d.y + 3, 3, 3, 0x1B1533); c.ellipse(d.x + 4, d.y - 3, 3, 3, 0x1B1533)
                c.rect(Int(d.x) - 3, Int(d.y) - 1, 2, 2, 0xFF8A4A); c.rect(Int(d.x) + 2, Int(d.y) - 1, 2, 2, 0xFF8A4A)
            }
        }
        var p = Pose(t: t); p.walking = stride > 0; p.stride = stride; p.flip = flip; p.lookY = -1
        if hurt > 0 { p.eyes = .dizzy; p.mouth = .frown; p.squash = 0.3 } else if happy > 0 { p.eyes = .happy; p.mouth = .grin }
        if hurt <= 0 || Int(t * 14) % 2 == 0 { c.blit(GlimArt.draw(form, save.coat, wear: save.worn, p, custom: custom), Int(x) - GlimArt.size / 2, 118 - GlimArt.footY) }
        hud(c, String(repeating: "*", count: max(0, lives)) + " \(max(0, Int((length - t).rounded(.up))))")
    }
}

final class EchoLanterns: MiniGame {
    private var pattern: [Int] = [], step = 0, showing = true, clock = -0.8, lit: Int?, litFor = 0.0
    private let colors: [RGB] = [0xFF7A6B, 0xFFD257, 0x6FDDB8, 0xA79BF0]
    override init(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) { super.init(k, s, c); pattern = [Int.random(in: 0..<4), Int.random(in: 0..<4)] }

    private func light(_ i: Int) { lit = i; litFor = 0.32; sound(.tone(i)) }
    override func update(_ dt: Double) {
        super.update(dt); litFor -= dt; if litFor <= 0 { lit = nil }
        guard showing else { return }
        clock += dt
        let beat = max(0.36, 0.62 - Double(score) * 0.025)
        if clock >= beat {
            clock = 0
            if step < pattern.count { light(pattern[step]); step += 1 } else { showing = false; step = 0 }
        }
    }
    private func answer(_ i: Int) {
        guard !showing, !over else { return }
        light(i)
        guard pattern[step] == i else { sound(.hurt); over = true; return }
        step += 1
        if step == pattern.count { score += 1; pattern.append(Int.random(in: 0..<4)); showing = true; step = 0; clock = -0.7 }
    }
    override func press(_ k: GameKey) { switch k { case .n1: answer(0); case .n2: answer(1); case .n3: answer(2); case .n4: answer(3); default: break } }
    override func click(_ x: Double, _ y: Double) { if y > 14, y < 74 { answer(max(0, min(3, Int(x / 42)))) } }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 22.5, weather: .clear, t: t)
        c.line(0, 18, 84, 24, 0x8F6A52, width: 2); c.line(84, 24, 168, 18, 0x8F6A52, width: 2)
        for i in 0..<4 {
            let x = Double(21 + i * 42), y = 48 + sin(t * 1.3 + Double(i)) * 1.5, on = lit == i, col = colors[i]
            c.line(x, 22, x, y - 14, 0xC9A36B)
            if on { c.glow(x, y, 27, col, 0.75) }
            c.ellipse(x, y, 13, 14, 0x1B1533); c.ellipse(x, y, 12, 13, on ? mix(col, 0xFFFFFF, 0.35) : mix(col, 0x1B1533, 0.45))
            for k in [-5.0, 0, 5] { c.line(x + k, y - 10, x + k, y + 10, on ? col : mix(col, 0x1B1533, 0.62)) }
            c.rect(Int(x) - 6, Int(y) - 15, 12, 3, 0xE9B44C); c.rect(Int(x) - 6, Int(y) + 12, 12, 3, 0xE9B44C)
            c.text("\(i + 1)", Int(x) - 2, Int(y) - 3, on ? 0x1B1533 : 0xFFFFFF)
        }
        c.rect(0, 112, c.w, 14, 0x2B2759)
        var p = Pose(t: t); p.lookY = -1; if let lit { p.lookX = Double(lit) / 1.5 - 1; p.glow = colors[lit] }
        if litFor > 0, !showing { p.eyes = .happy; p.mouth = .grin }
        c.blit(GlimArt.draw(form, save.coat, wear: save.worn, p, custom: custom), 84 - GlimArt.size / 2, 120 - GlimArt.footY)
        hud(c, showing ? "WATCH" : "YOUR TURN")
    }
}

final class RolyHill: MiniGame {
    private struct Thing { var x: Double, kind: Int, high: Double }
    private var things: [Thing] = [], y = 0.0, vy = 0.0, hops = 0, dist = 0.0, next = 90.0, bonus = 0
    private var speed: Double { 72 + min(90, t * 2) }
    override func update(_ dt: Double) {
        super.update(dt)
        dist += speed * dt; next -= speed * dt
        vy -= 430 * dt; y += vy * dt
        if y <= 0 { y = 0; vy = 0; hops = 0 }
        if next <= 0 {
            next = .random(in: 62...120) + speed * 0.25
            things.append(Thing(x: 180, kind: Int.random(in: 0...2), high: 0))
            if Bool.random() { for k in 0..<3 { things.append(Thing(x: 208 + Double(k) * 11, kind: 9, high: 16 + sin(Double(k) * 1.57) * 10)) } }
        }
        for i in things.indices { things[i].x -= speed * dt }
        things.removeAll { o in
            let dx = abs(o.x - 40)
            if o.kind == 9 { if dx < 12, abs(o.high - y - 8) < 14 { bonus += 2; sound(.coin); return true } } else if dx < [9.0, 8, 12][o.kind], y < [11.0, 17, 8][o.kind] { over = true; sound(.hurt) }
            return o.x < -20
        }
        score = Int(dist / 90) + bonus
    }
    override func press(_ k: GameKey) { if k == .action, hops < 2 { vy = hops == 0 ? 165 : 140; hops += 1; sound(.jump) } }
    override func click(_ x: Double, _ y: Double) { press(.action) }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 7.2, weather: .cloudy, t: t)
        for x in 0..<c.w {
            let a = Double(x) + dist * 0.12, b = Double(x) + dist * 0.35
            let ha = Int(70 + sin(a * 0.03) * 10 + sin(a * 0.071) * 5), hb = Int(88 + sin(b * 0.04) * 7)
            c.rect(x, ha, 1, c.h - ha, 0x9C8FD0); c.rect(x, hb, 1, c.h - hb, 0x6FA98A); c.rect(x, 106, 1, 20, 0x4F8A5B)
            let g = Int(Double(x) + dist); c.rect(x, 106, 1, g % 5 == 0 ? 4 : 2, 0x8FD07A); if g % 23 == 0 { c.rect(x, 115, 2, 2, 0x3D7049) }
        }
        for o in things {
            let x = o.x
            switch o.kind {
            case 0: c.ellipse(x, 103, 8, 6, 0x1B1533); c.ellipse(x, 103, 7, 5, 0x8B8FA8); c.ellipse(x - 2, 101, 3, 2, 0xB8BCD0)
            case 1: c.rect(Int(x) - 3, 94, 6, 13, 0x1B1533); c.rect(Int(x) - 2, 94, 4, 12, 0xFFF1DC); c.ellipse(x, 93, 8, 5.5, 0x1B1533); c.ellipse(x, 93, 7, 4.5, 0xE5566D); c.rect(Int(x) - 4, 91, 2, 2, 0xFFFFFF); c.rect(Int(x) + 2, 92, 2, 2, 0xFFFFFF)
            case 2: c.ellipse(x, 103, 11, 4.5, 0x1B1533); c.ellipse(x, 103, 10, 3.5, 0x9A6B48); c.ellipse(x + 7, 103, 3, 3.5, 0xE3C08D)
            default: let yy = 106 - o.high; c.glow(x, yy, 7, 0xFFE27A, 0.5); c.ellipse(x, yy, 2.4, 2.4, 0xFFF4C2)
            }
        }
        // Curled into a ball, tail light tucked around the outside.
        let r = save.coat.ramp, cy = 97 - y, a = dist / 9
        c.ellipse(40, 107, max(4, 10 - y * 0.08), 1.6, 0x2E5A3C, 0.6)
        c.ellipse(40, cy, 10.5, 10.5, save.coat.outline); c.ball(40, cy, 9.5, 9.5, r)
        func at(_ ang: Double, _ rad: Double) -> (Double, Double) { (40 + cos(a + ang) * rad, cy + sin(a + ang) * rad) }
        let belly = at(1.5, 4); c.ellipse(belly.0, belly.1, 4, 4, save.coat.belly)
        for s in [-0.45, 0.45] { let e = at(s - 0.4, 5.5); c.rect(Int(e.0) - 1, Int(e.1) - 1, 2, 2, 0x1B1533) }
        let ear = at(-1.6, 9); c.ellipse(ear.0, ear.1, 3, 3, r.mid)
        let bulb = at(3, 10); c.glow(bulb.0, bulb.1, 9, 0xFFC65C, 0.5); c.ellipse(bulb.0, bulb.1, 3, 3, 0xFFE9A0)
        hud(c, "BEST \(max(score, save.best[kind.rawValue] ?? 0))")
    }
}
