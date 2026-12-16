import Foundation

/// Glim fishes for stars from the edge of a cloud. Hold to sink the hook.
final class StarFishing: MiniGame {
    private struct Swimmer { var x: Double, y: Double, v: Double, kind: Int } // 0 candy, 1 comet, 2 great star, 3 soot eel
    private var sea: [Swimmer] = [], depth = 24.0, caught: [Int] = [], next = 0.0, stun = 0.0, cheer = 0.0
    private let length = 50.0, worth = [1, 3, 5]
    override func update(_ dt: Double) {
        super.update(dt); stun -= dt; cheer -= dt; next -= dt
        let down = held.contains(.action) && stun <= 0
        depth = max(24, min(118, depth + (down ? 72 : -88) * dt))
        if next <= 0 {
            next = .random(in: 0.45...0.95)
            let roll = Double.random(in: 0...1), kind = roll < 0.48 ? 0 : roll < 0.7 ? 1 : roll < 0.8 ? 2 : 3, right = Bool.random()
            sea.append(Swimmer(x: right ? -12 : 180, y: [.random(in: 44...90), .random(in: 60...108), .random(in: 96...114), .random(in: 48...108)][kind], v: (right ? 1 : -1) * [.random(in: 18...30), .random(in: 44...62), .random(in: 14...20), .random(in: 24...38)][kind], kind: kind))
        }
        for i in sea.indices { sea[i].x += sea[i].v * dt }
        sea.removeAll { f in
            if abs(f.x - 92) < (f.kind == 2 ? 10 : 8), abs(f.y - depth) < (f.kind == 2 ? 9 : 7), stun <= 0 {
                if f.kind == 3 { caught = []; stun = 1; sound(.hurt); return true }
                if caught.count < 3 { caught.append(f.kind); sound(.jump); return true }
            }
            return f.x < -20 || f.x > 190
        }
        if depth <= 25, !caught.isEmpty { score += caught.reduce(0) { $0 + worth[$1] }; caught = []; cheer = 0.7; sound(.coin) }
        if t >= length { over = true }
    }
    private func star(_ c: PixelCanvas, _ k: Int, _ x: Double, _ y: Double, _ dir: Double) {
        switch k {
        case 0: c.blit(SceneArt.icon(.starcandy), Int(x) - 7, Int(y) - 7)
        case 1: for i in 1...5 { c.rect(Int(x - dir * Double(i) * 3), Int(y) - 1, 3, 2, 0x8FD3FF, 0.8 - Double(i) * 0.13) }; c.ellipse(x, y, 4, 4, 0xDFF6FF); c.ellipse(x, y, 2.4, 2.4, 0x8FD3FF)
        case 2: c.glow(x, y, 16, 0xFFD74F, 0.6); c.poly([(x, y - 9), (x + 3, y - 3), (x + 9, y - 2), (x + 4, y + 3), (x + 6, y + 9), (x, y + 5), (x - 6, y + 9), (x - 4, y + 3), (x - 9, y - 2), (x - 3, y - 3)], 0xFFE27A); c.rect(Int(x) - 3, Int(y) - 1, 2, 2, Ink.dark); c.rect(Int(x) + 1, Int(y) - 1, 2, 2, Ink.dark)
        default: for i in 0..<8 { c.ellipse(x - dir * Double(i) * 2.6, y + sin(t * 8 - Double(i) * 0.8) * 2, 3.2 - Double(i) * 0.25, 2.8 - Double(i) * 0.2, 0x0B0B20) }; c.rect(Int(x), Int(y) - 2, 2, 2, 0xFF8A4A)
        }
    }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: 23, weather: .clear, t: t)
        for (x, y, r) in [(20.0, 58.0, 24.0), (44, 56, 20), (4, 54, 16)] { c.ellipse(x, y, r, 8, 0xDCE3F5) }; c.ellipse(26, 62, 34, 6, 0xB4BEDF)
        for f in sea { star(c, f.kind, f.x, f.y, f.v < 0 ? -1 : 1) }
        var p = Pose(t: t); p.lookX = 1; p.lookY = min(1, (depth - 40) / 40); if stun > 0 { p.eyes = .dizzy; p.mouth = .frown } else if cheer > 0 { p.eyes = .happy; p.mouth = .grin; p.blush = true }
        c.blit(GlimArt.draw(form, save.coat, wear: save.worn, p, custom: custom), 34 - GlimArt.size / 2, 56 - GlimArt.footY)
        c.line(44, 46, 92, 20, 0xB98550, width: 2); c.line(92, 20, 92, depth, 0xF1E7CC)
        c.rect(91, Int(depth), 3, 4, stun > 0 ? 0x6B6880 : Ink.brassHi); c.rect(93, Int(depth) + 2, 3, 2, stun > 0 ? 0x6B6880 : Ink.brass)
        for (i, k) in caught.enumerated() { star(c, k, 92 + Double(i % 2 == 0 ? -4 : 5), depth + 7 + Double(i) * 4, 1) }
        hud(c, "\(max(0, Int((length - t).rounded(.up))))")
    }
}

/// Snacks slide past; drop each one onto the last. Overhang gets nibbled off.
final class SnackTower: MiniGame {
    private struct Slab { var x: Double, w: Double, look: Int }
    private var stack = [Slab(x: 56, w: 60, look: 0)], x = 0.0, dir = 1.0, view = 0.0, perfect = 0.0, bits: [(x: Double, y: Double, w: Double, v: Double, look: Int)] = []
    private let looks: [(RGB, RGB)] = [(0xC98645, 0xF3CF8E), (0xE5566D, 0xFFB3C2), (0x5FA98A, 0xC4F0D8), (0xE9A23A, 0xFFE27A), (0x8A5436, 0xC98A55), (0x7C6FD6, 0xC9C6F2)]
    private var speed: Double { 48 + min(75, Double(stack.count) * 3.2) }
    private func top(_ i: Int) -> Double { 110 - Double(i) * 9 + view }
    override func update(_ dt: Double) {
        super.update(dt); perfect -= dt
        x += dir * speed * dt
        if x > 168 - stack.last!.w * 0.4 { dir = -1 }; if x < -stack.last!.w * 0.6 { dir = 1 }
        view += (max(0, Double(stack.count - 6) * 9) - view) * min(1, dt * 6)
        for i in bits.indices { bits[i].v += 260 * dt; bits[i].y += bits[i].v * dt }; bits.removeAll { $0.y > 140 }
    }
    private func drop() {
        guard !over else { return }
        let last = stack.last!, y = top(stack.count), look = stack.count % looks.count
        if abs(x - last.x) < 2.5 { stack.append(Slab(x: last.x, w: min(64, last.w + 2), look: look)); perfect = 0.5; sound(.coin) } else {
            let l = max(x, last.x), r = min(x + last.w, last.x + last.w)
            guard r - l > 2 else { bits.append((x, y, last.w, 0, look)); over = true; sound(.hurt); return }
            stack.append(Slab(x: l, w: r - l, look: look)); bits.append((x < last.x ? x : r, y, last.w - (r - l), 0, look)); sound(.boing)
        }
        score = stack.count - 1; dir = Bool.random() ? 1 : -1; x = dir > 0 ? -stack.last!.w * 0.6 : 168 - stack.last!.w * 0.4
    }
    override func press(_ k: GameKey) { if k == .action { drop() } }
    override func click(_ x: Double, _ y: Double) { drop() }
    private func slab(_ c: PixelCanvas, _ x: Double, _ y: Double, _ w: Double, _ look: Int) {
        let (a, b) = looks[look], X = Int(x.rounded()), Y = Int(y), W = max(2, Int(w.rounded()))
        c.rect(X, Y, W, 9, Ink.dark); c.rect(X + 1, Y + 1, W - 2, 7, a); c.rect(X + 1, Y + 1, W - 2, 3, b)
        for k in stride(from: 4, to: W - 3, by: 7) { c.rect(X + k, Y + 4, 2, 1 + k % 2, b) }
    }
    override func draw(_ c: PixelCanvas) {
        SceneArt.sky(c, 0, 0, c.w, c.h, hour: max(0, 15 + Double(stack.count) * 0.28).truncatingRemainder(dividingBy: 24), weather: .clear, t: t)
        let g = 119 + view; if g < 126 { c.rect(0, Int(g), 168, 10, Ink.wood); c.rect(0, Int(g), 168, 1, 0x8A6142) }
        for (i, s) in stack.enumerated() { let y = top(i); if y < 126, y > -10 { slab(c, s.x, y, s.w, s.look) } }
        if !over { slab(c, x, top(stack.count), stack.last!.w, stack.count % looks.count) }
        for b in bits { slab(c, b.x, b.y, b.w, b.look) }
        var p = Pose(t: t); p.lookX = 0.8; p.lookY = -0.6; if perfect > 0 { p.eyes = .happy; p.mouth = .grin; p.blush = true; p.lift = sin(perfect * 6.28) * 5 }
        c.blit(GlimArt.draw(form, save.coat, wear: save.worn, p, custom: custom), 24 - GlimArt.size / 2, 124 - GlimArt.footY)
        hud(c, perfect > 0 ? "PERFECT!" : "BEST \(max(score, save.best[kind.rawValue] ?? 0))")
    }
}
