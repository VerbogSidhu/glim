import AppKit

/// One ball in a hundred isn't a ball.
enum BombArt {
    /// 40 x 40, centred, with room for the fuse to swing round. `left` is how much fuse remains, 1 to 0.
    static func bomb(_ a: Double, left: Double, lit: Bool, hot: Bool, t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), ca = cos(a), sa = sin(a)
        // Local coordinates with the fuse at the top, turned as it rolls.
        func at(_ x: Double, _ y: Double) -> (Double, Double) { (20 + x * ca - y * sa, 20 + x * sa + y * ca) }
        let body: RGB = hot ? 0xD8402F : 0x34364F, cap = at(0, -9)
        c.ellipse(cap.0, cap.1, 2.8, 2.8, hot ? 0xF08A6A : 0x6C7190)
        c.ellipse(20, 20, 8.5, 8.5, body)
        c.ellipse(16.5, 16, 2, 1.6, hot ? 0xFFC2A0 : 0x8E95BD)
        c.outline(Ink.dark)
        // A pleasant face, for a bomb.
        for s in [-1.0, 1.0] { let e = at(s * 3, -0.5); c.ellipse(e.0, e.1, 1.5, 1.8, 0xFFF8E6); c.set(Int(e.0), Int(e.1), Ink.dark) }
        for (x, y) in [(-2.0, 3.6), (-1.0, 4.4), (0.0, 4.6), (1.0, 4.4), (2.0, 3.6)] { let m = at(x, y); c.set(Int(m.0), Int(m.1), 0xFFF8E6) }
        // Fuse, burning down to the cap.
        let n = max(1, Int((left * 7).rounded(.up))); var tip = cap
        for i in 0..<n { let p = at(sin(Double(i) * 0.7) * 1.4, -11 - Double(i) * 0.8); c.rect(Int(p.0), Int(p.1), 2, 1, 0xE3C79A); tip = p }
        if lit { let f = Int(t * 18) % 2; c.ellipse(tip.0, tip.1, f == 0 ? 2.4 : 1.6, f == 0 ? 2.4 : 1.6, 0xFF9A2E); c.ellipse(tip.0, tip.1, 1.1, 1.1, 0xFFF3B0); for k in 0..<4 { let q = t * 21 + Double(k) * 1.57; c.set(Int(tip.0 + cos(q) * 4), Int(tip.1 + sin(q) * 4), 0xFFE27A) } }
        return c
    }

    static let side = 170, cx = 85.0, cy = 112.0, length = 3.0
    /// One frame of the explosion. All cartoon, no shrapnel.
    static func boom(_ t: Double, seed: Int, grounded: Bool) -> PixelCanvas {
        let c = PixelCanvas(side, side)
        func rnd(_ i: Int) -> Double { SceneArt.noise(i + seed * 97) }
        if grounded, t > 0.05 { let a = min(0.75, (length - t) * 0.9); for k in 0..<5 { c.ellipse(cx + Double(k - 2) * 9, cy + 8, 11 - abs(Double(k - 2)) * 2, 2.2, 0x1E1A28, a * 0.6) } }
        // Smoke, climbing and thinning out.
        if t > 0.22 {
            let l = PixelCanvas(side, side), q = (t - 0.22) / 2.4
            if q < 0.86 {
                for k in 0..<13 { let a = rnd(k) * 6.283, d = 14 + rnd(k + 20) * 22, r = (9 + rnd(k + 40) * 6) * (1 - q * q), rise = q * (34 + rnd(k + 60) * 44)
                    l.ellipse(cx + cos(a) * d * (1 + q * 0.4), cy - 10 + sin(a) * d * 0.55 - rise, r, r, [0x57536B, 0x6F6B85, 0x8A86A0][k % 3]) }
                for k in 0..<6 { let r = 5 * (1 - q); l.ellipse(cx - 24 + rnd(k + 80) * 44, cy - 18 - rnd(k + 90) * 16 - q * 62, r, r, 0xA9A5BD) }
                l.outline(Ink.dark); c.blit(l, 0, 0, alpha: min(1, (1 - q) * 2.2))
            }
        }
        // Fireball.
        if t < 0.62 {
            let l = PixelCanvas(side, side), q = t / 0.62, grow = 1 - pow(1 - min(1, q * 2.2), 3), fade = q < 0.5 ? 1 : 1 - (q - 0.5) * 2
            for (i, col) in ([0xE5483A, 0xF2832E, 0xFFC93F, 0xFFF6CF] as [RGB]).enumerated() {
                let k = 1 - Double(i) * 0.23
                l.ellipse(cx, cy - 8, 26 * grow * k * fade, 26 * grow * k * fade, col)
                for j in 0..<10 { let a = Double(j) * 0.628 + rnd(j) * 0.4, d = (20 + rnd(j + 10) * 12) * grow * (i == 0 ? 1 : k); l.ellipse(cx + cos(a) * d, cy - 8 + sin(a) * d * 0.85, 12 * k * fade * grow, 12 * k * fade * grow, col) }
            }
            l.outline(Ink.dark); c.blit(l, 0, 0)
        }
        // Stars and crumbs thrown outward.
        for k in 0..<22 {
            let a = -0.2 - rnd(k + 100) * 2.75, v = 60 + rnd(k + 130) * 105, life = 0.7 + rnd(k + 160) * 0.8; guard t < life else { continue }
            let x = cx + cos(a) * v * t, y = min(grounded ? cy + 7 : 999, cy - 6 + sin(a) * v * t + 110 * t * t), col: RGB = [0xFFE27A, 0xFF9A2E, 0x3A3650, 0xFFF8E6][k % 4]
            if k % 3 == 0 { c.rect(Int(x) - 2, Int(y), 5, 1, col); c.rect(Int(x), Int(y) - 2, 1, 5, col) } else { c.rect(Int(x), Int(y), 3, 3, Ink.dark); c.rect(Int(x), Int(y), 2, 2, col) }
        }
        // The word.
        if t > 0.06, t < 1.25 {
            let pop = min(1, (t - 0.06) / 0.1), big = pop < 1 ? 0.5 + pop * 0.7 : 1 + 0.06 * sin(t * 30) * max(0, 1 - t), y0 = 46.0 - max(0, t - 0.9) * 30, l = PixelCanvas(side, side)
            func burst(_ k: Double, _ col: RGB) { l.poly((0..<28).map { i in let a = Double(i) / 28 * 6.283, r = (i % 2 == 0 ? 1.0 : 0.74) * k * big; return (cx + cos(a) * 68 * r, y0 + sin(a) * 34 * r) }, col) }
            burst(1, 0xE5483A); burst(0.84, 0xFFD74F); l.outline(Ink.dark)
            if pop >= 1 { let w = l.textWidth("BOOM!", scale: 3), x = side / 2 - w / 2 + 1, y = Int(y0) - 10; for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1), (2, 2), (1, 2), (2, 1)] { l.text("BOOM!", x + dx, y + dy, Ink.dark, scale: 3) }; l.text("BOOM!", x, y, 0xFFF8E6, scale: 3) }
            c.blit(l, 0, 0, alpha: min(1, (1.25 - t) * 5))
        }
        return c
    }
}

/// Where explosions, smoke and lights play. Clicks always pass through it.
@MainActor final class Effect {
    private let panel: NSPanel, view = NSView()
    private var age: Double?, length = 0.0, drawIn = 0.0, paint: (Double) -> PixelCanvas = { _ in PixelCanvas(1, 1) }

    init() {
        let s = Double(BombArt.side) * 2
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: s, height: s), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.level = .floating; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; panel.isReleasedWhenClosed = false
        view.wantsLayer = true; view.layer?.magnificationFilter = .nearest; view.layer?.actions = ["contents": NSNull()]; panel.contentView = view
        if DesktopPet.trace { panel.alphaValue = 0 }
    }
    func boom(at p: CGPoint, grounded: Bool) { let seed = Int.random(in: 0...999); go(at: p, BombArt.length) { BombArt.boom($0, seed: seed, grounded: grounded) } }
    func puff(at p: CGPoint) { go(at: p, 0.5) { JokeArt.puff($0, 0.5) } }
    /// Plays any 170 x 170 picture, with its point (85, cy) at p.
    func go(at p: CGPoint, _ length: Double, cy: Double = BombArt.cy, _ paint: @escaping (Double) -> PixelCanvas) {
        age = 0; self.length = length; self.paint = paint; drawIn = 0
        panel.setFrameOrigin(CGPoint(x: (p.x - BombArt.cx * 2).rounded(), y: (p.y - (Double(BombArt.side) - cy) * 2).rounded()))
        update(0); panel.orderFrontRegardless()
    }
    var on: Bool { age != nil }
    func stop() { age = nil; panel.orderOut(nil); view.layer?.contents = nil }
    func update(_ dt: Double) {
        guard let a = age else { return }
        if a > length { stop(); return }
        drawIn -= dt; if drawIn <= 0 { drawIn = 1 / 31.0; view.layer?.contents = paint(a).image() }
        age = a + dt
    }
}
