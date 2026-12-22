import AppKit

/// All 40 x 40, centred on (20, 20).
enum JokeArt {
    private static func spot(_ a: Double, _ x: Double, _ y: Double) -> (Double, Double) { (20 + x * cos(a) - y * sin(a), 20 + x * sin(a) + y * cos(a)) }

    /// `size` 1 is full, 0 is empty. `a` points the knot.
    static func whoopee(_ a: Double, size: Double, limp: Bool, blowing: Bool, t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        if limp { c.ellipse(20, 26, 7, 2.4, 0xE86A92); c.ellipse(16, 25, 3, 1, 0xFFA9C2); c.rect(26, 24, 4, 2, 0xB8406A); c.outline(Ink.dark); return c }
        let r = 4 + size * 5.5, k = spot(a, 0, r + 1.5)
        c.ellipse(k.0, k.1, 2.2, 2.2, 0xB8406A); c.ellipse(20, 20, r, r, 0xE86A92); c.ellipse(20 - r * 0.4, 20 - r * 0.45, r * 0.24, r * 0.2, 0xFFD0DE); c.outline(Ink.dark)
        if blowing { for i in 0..<4 { let d = r + 4 + (t * 40 + Double(i) * 3).truncatingRemainder(dividingBy: 9), p = spot(a, sin(Double(i) * 2.1 + t * 20) * 2.5, d); c.ellipse(p.0, p.1, 1.8, 1.8, i % 2 == 0 ? 0xC9D98A : 0xE6EDBC, 0.85) } }
        return c
    }
    static func bowling(_ a: Double, broken: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        func half(_ s: Double) { for y in 0..<40 { for x in 0..<40 { let dx = Double(x) + 0.5 - 20, dy = Double(y) + 0.5 - 20; guard dx * dx + dy * dy < 76, broken == 0 || (dx + sin(dy * 1.7) * 1.4 < 0) == (s < 0) else { continue }
            let deep = dy > 4 || dx > 5; c.set(x + Int(s * broken * 8), y + Int(broken * broken * 3), dx * dx + dy * dy > 58 && broken > 0 ? 0x2E2450 : deep ? 0x33285C : 0x4A3C82) } } }
        half(-1); if broken > 0 { half(1) }
        if broken == 0 { c.ellipse(16.5, 15.5, 2, 1.5, 0x9E90D8); for (x, y) in [(-2.0, -3.0), (2, -3), (0, 0.5)] { let p = spot(a, x, y); c.ellipse(p.0, p.1, 1.2, 1.2, 0x15102B) } }
        c.outline(Ink.dark); return c
    }
    static func egg(_ a: Double, cracks: Int, shake: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        for y in 8..<33 { for x in 8..<33 { let dx = Double(x) + 0.5 - 20 - shake, dy = Double(y) + 0.5 - 20, lx = dx * cos(a) + dy * sin(a), ly = -dx * sin(a) + dy * cos(a), w = ly < 0 ? 7.2 + ly * 0.12 : 7.4
            if lx * lx / (w * w) + ly * ly / 81 < 1 { c.set(x, y, dy + dx * 0.6 > 4 ? 0xE6D6B8 : 0xFFF6E2) } } }
        for (x, y) in [(-3.0, 4.0), (3, 1), (1, -5), (-4, -2)] { let p = spot(a, x, y); c.ellipse(p.0 + shake, p.1, 1.1, 1.1, 0xD9B88A) }
        c.outline(Ink.dark)
        // A zigzag that gets longer with every knock.
        let zig: [(Double, Double)] = [(-6.5, 0), (-4.4, -2.4), (-2.4, 1), (-0.4, -2.2), (1.6, 1.2), (3.6, -2), (6.5, 0.2)]
        for i in 0..<min(6, cracks * 2) { let p = spot(a, zig[i].0 + shake, zig[i].1), q = spot(a, zig[i + 1].0 + shake, zig[i + 1].1); c.line(p.0, p.1, q.0, q.1, Ink.dark) }
        return c
    }
    /// `flat` squashes it. Bites come off the top.
    static func jelly(flat: Double, bites: Int) -> PixelCanvas {
        let c = PixelCanvas(40, 40), w = 9 * (1 + flat * 0.5), h = 8.5 * (1 - flat * 0.45), cy = 28.5 - h
        c.ellipse(20, cy, w, h, 0x4FC46A); c.ellipse(20, cy + h * 0.35, w * 0.8, h * 0.5, 0x3BA558); c.ellipse(20 - w * 0.4, cy - h * 0.4, 2, 1.4, 0xC7F7C9); c.ellipse(20 + w * 0.3, cy + h * 0.2, 1, 1, 0xA8EBB0); c.ellipse(20 - w * 0.2, cy + h * 0.4, 1, 1, 0xA8EBB0)
        c.outline(0x1D5B36)
        for i in 0..<min(3, bites) { let (bx, by) = [(20 + w * 0.8, cy - h * 0.6), (20 - w * 0.1, cy - h * 0.8), (20 - w * 0.8, cy - h * 0.1)][i]; for y in 0..<40 { for x in 0..<40 where hypot(Double(x) + 0.5 - bx, Double(y) + 0.5 - by) < 5.4 { c.px[y * 40 + x] = 0 } } }
        return c
    }
    /// The ordinary ball, until it grows legs. `run` is its stride.
    static func runner(_ a: Double, legs: Bool, run: Double, tired: Bool, glad: Bool, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), up = legs ? -5 : 0
        if legs { for s in [-1.0, 1.0] { let q = tired || glad ? 0 : sin(run + (s > 0 ? .pi : 0)), x = 20 + s * 3 + q * 4; c.line(20 + s * 3, 22, x, 28 - abs(q) * 2, 0xF1C9A0, width: 2); c.rect(Int(x) - (left ? 3 : 1), 28 - Int(abs(q) * 2), 4, 2, 0xE5483A) } }
        c.blit(LifeArt.ball(a), 9, 9 + up)
        if legs {
            let k = left ? -2.0 : 2.0
            for s in [-1.0, 1.0] { let x = 20 + k + s * 3.2
                if glad || tired { c.rect(Int(x) - 1, 14, 3, 1, Ink.dark); if glad { c.set(Int(x) - 2, 15, Ink.dark); c.set(Int(x) + 2, 15, Ink.dark) } } else { c.ellipse(x, 14, 2.2, 2.6, 0xFFFFFF); c.set(Int(x + k * 0.4), 14, Ink.dark) } }
            let mx = Int(20 + k); if glad { c.rect(mx - 2, 18, 4, 1, Ink.dark); c.rect(mx - 1, 19, 2, 1, Ink.dark) } else { c.ellipse(Double(mx), 19, 1.8, tired ? 1.2 : 2.2, Ink.dark) }
            if tired { c.ellipse(28, 9 + sin(run) * 1.5, 1.4, 1.9, 0x8FD3FF) }
        }
        return c
    }
    static func magnet(_ a: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, 8.5, 8.5, 0x8E99A8); c.ellipse(20, 20, 7.5, 7.5, 0xC4CCD6); c.ellipse(16.5, 16, 2, 1.5, 0xF2F5F8)
        // A horseshoe magnet painted on, red with silver tips.
        for i in 0...12 { let q = Double(i) / 12 * .pi, p = spot(a, cos(q) * 3.6, 1 + sin(q) * 3.6); c.rect(Int(p.0) - 1, Int(p.1) - 1, 2, 2, 0xD8402F) }
        for s in [-1.0, 1.0] { for k in 0...5 { let p = spot(a, s * 3.6, 1 - Double(k)); c.rect(Int(p.0) - 1, Int(p.1) - 1, 2, 2, k > 3 ? 0xF2F5F8 : 0xD8402F) } }
        c.outline(Ink.dark); return c
    }
    static func paint(_ a: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, 8.5, 8.5, 0xFFFDF4)
        for (k, col) in ([0xE5483A, 0x3E7CC9, 0xFFD74F, 0x66B155, 0xE86A92] as [RGB]).enumerated() { let p = spot(a + Double(k) * 1.26, 4.6, 0); c.ellipse(p.0, p.1, 2.6, 2.2, col) }
        c.outline(Ink.dark); return c
    }
    static func shrink(_ a: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, 8.5, 8.5, 0xD3A046); c.ellipse(20, 20, 6.4, 6.4, 0xFFF8E6)
        for k in 0..<4 { let p = spot(Double(k) * 1.5708, 0, -5); c.set(Int(p.0), Int(p.1), Ink.dark) }
        let h = spot(a, 0, -4), m = spot(a * 4, 0, -5.5); c.line(20, 20, h.0, h.1, Ink.dark); c.line(20, 20, m.0, m.1, 0xD8402F); c.outline(Ink.dark); return c
    }
    static func ice(_ a: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, 8.5, 8.5, 0x9FDDF2); c.ellipse(21, 22, 6, 5.5, 0x7FC6E6); c.ellipse(16, 15.5, 2.6, 2, 0xF2FCFF)
        for k in 0..<3 { let p = spot(a + Double(k) * 2.1, 5.5, 0); c.set(Int(p.0), Int(p.1), 0xFFFFFF); c.set(Int(p.0) + 1, Int(p.1), 0xD8F3FF) }
        c.outline(0x2F5E7A); return c
    }
    static func gum(_ a: Double, stretch: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20 + stretch * 3, 8.5 + stretch * 2, 8.5 - stretch * 3, 0xF58BB4); c.ellipse(16.5, 16 + stretch * 3, 2.4, 1.8, 0xFFD3E4)
        let p = spot(a, 3, 3); c.ellipse(p.0, p.1, 1, 1, 0xD9608E); c.outline(0x8E2F57); return c
    }
    /// A paper plane, nose to the right.
    static func plane(_ tilt: Double, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), ca = cos(tilt), sa = sin(tilt)
        func p(_ x: Double, _ y: Double) -> (Double, Double) { (20 + x * ca - y * sa, 20 + x * sa + y * ca) }
        c.poly([p(11, 0), p(-10, -6), p(-6, 0)], 0xFFFDF4); c.poly([p(11, 0), p(-6, 0), p(-10, 5)], 0xD9D2C6); c.poly([p(11, 0), p(-8, 1), p(-9, 3)], 0xBFB6A6); c.outline(Ink.dark)
        guard left else { return c }; let o = PixelCanvas(40, 40); o.blit(c, 0, 0, flip: true); return o
    }
    static let hues: [RGB] = [0x2F8F9A, 0xE5483A, 0xF2A24B, 0x7A5FC0, 0x66B155, 0xE86A92, 0x3E7CC9, 0xD3A046]
    static func mini(_ a: Double, _ hue: Int) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, 6.5, 6.5, hues[hue % hues.count])
        for k in 0..<3 { let q = a + Double(k) * 2.094; c.ellipse(20 + cos(q) * 3.8, 20 + sin(q) * 3.8, 1.8, 1.8, 0xFFF1C4) }
        c.ellipse(17.5, 17, 1.3, 1, 0xFFFFFF); c.outline(Ink.dark); return c
    }
    static func disco(_ t: Double, on: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40); if on { c.rect(20, 0, 1, 12, 0x8B93A8) }
        for y in 11..<29 { for x in 11..<29 { let dx = Double(x) + 0.5 - 20, dy = Double(y) + 0.5 - 20; guard dx * dx + dy * dy < 76 else { continue }
            let lon = asin(max(-1, min(1, dx / max(0.5, (76 - dy * dy).squareRoot())))) + t * (on ? 1.6 : 0), gx = Int(floor(lon * 3.2)), gy = y / 3
            let n = SceneArt.noise(abs(gx * 7 + gy * 13) % 97); c.set(x, y, n > 0.8 ? 0xFFFFFF : n > 0.5 ? 0xC9D3E6 : n > 0.25 ? 0x95A2C0 : on ? hues[(gx &+ gy &+ 64) % hues.count] : 0x6C7896) } }
        c.outline(Ink.dark); return c
    }
    /// Slow coloured beams, 170 x 170, with the ball at (85, 40). Nothing flashes.
    static func lights(_ t: Double, _ length: Double) -> PixelCanvas {
        let c = PixelCanvas(170, 170), a = min(1, t * 1.5, (length - t) * 1.5) * 0.3
        for k in 0..<5 { let q = sin(t * 0.9) * 0.16 + Double(k - 2) * (0.2 + sin(t * 0.6) * 0.05), col = hues[(k * 3 + 1) % hues.count], x = 85 + tan(q) * 128
            c.poly([(84, 48), (86, 48), (x + 13, 168), (x - 13, 168)], col, a) }
        return c
    }
    /// A small puff of smoke, for anything that has to vanish politely.
    static func puff(_ t: Double, _ length: Double) -> PixelCanvas {
        let c = PixelCanvas(170, 170), q = t / length, l = PixelCanvas(170, 170)
        for k in 0..<8 { let a = Double(k) * 0.785, d = 4 + q * 20, r = 8 * (1 - q); if r > 1.5 { l.ellipse(85 + cos(a) * d, 112 + sin(a) * d * 0.8 - q * 8, r, r, k % 2 == 0 ? 0xF7F1E2 : 0xD9D2C6) } }
        l.outline(Ink.dark); c.blit(l, 0, 0); return c
    }
    /// Small, and furious about it. Feet at y 30.
    static func chicken(_ run: Double, left: Bool, angry: Bool, peck: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), bob = angry ? abs(sin(run)) * 1.5 : 0, y = 21 - bob, lean = peck ? 3.0 : 0
        for s in [-1.0, 1.0] { let q = angry ? sin(run + (s > 0 ? .pi : 0)) * 3 : 0; c.line(20 + s * 2, 25, 20 + s * 2 + q, 29, 0xF29A2E); c.rect(Int(20 + s * 2 + q), 29, 3, 1, 0xF29A2E) }
        c.poly([(12, y + 1), (8, y - 5), (13, y - 4)], 0xFFE27A)
        c.ellipse(19, y, 7.5, 5.8, 0xFFD94F); c.ellipse(24 + lean, y - 6 + lean * 0.6, 4.8, 4.8, 0xFFE27A)
        let flap = angry ? sin(run * 2) * 2.5 : 0; c.ellipse(16, y - flap, 4, 2.6, 0xF2B93A)
        for (x, h) in [(22.0, 11.5), (24, 12.5), (26, 11.5)] { c.ellipse(x + lean, y - h + 1 + lean * 0.6, 1.4, 1.8, 0xE5483A) }
        c.poly([(28 + lean, y - 7 + lean), (33 + lean, y - 5 + lean), (28 + lean, y - 3.5 + lean)], 0xF29A2E)
        c.outline(Ink.dark)
        let ex = Int(25 + lean), ey = Int(y - 7 + lean * 0.6); c.rect(ex, ey, 2, 2, Ink.dark); if angry { c.line(Double(ex) - 2, Double(ey) - 3, Double(ex) + 2, Double(ey) - 1, Ink.dark) }
        guard left else { return c }; let o = PixelCanvas(40, 40); o.blit(c, 0, 0, flip: true); return o
    }
}

/// A picture loose on the desktop that clicks pass through.
@MainActor final class Sprite {
    private let panel: NSPanel, view = NSView(), half: Double
    private var last: PixelCanvas?
    init(_ points: Double = 80) {
        half = points / 2
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: points, height: points), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.level = .floating; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; panel.isReleasedWhenClosed = false
        view.wantsLayer = true; view.layer?.magnificationFilter = .nearest; view.layer?.actions = ["contents": NSNull()]; panel.contentView = view
        if DesktopPet.trace { panel.alphaValue = 0 }
    }
    func draw(_ c: PixelCanvas, at p: CGPoint) {
        if !c.same(as: last) { last = c; view.layer?.contents = c.image() }
        let o = CGPoint(x: (p.x - half).rounded(), y: (p.y - half).rounded()); if panel.frame.origin != o { panel.setFrameOrigin(o) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
    func hide() { panel.orderOut(nil) }
}

/// What was in the egg.
@MainActor final class Chicken {
    private(set) var pos = CGPoint.zero
    private let sprite = Sprite()
    private var age: Double?, run = 0.0, left = false, rest = 0.0, vy = 0.0
    private(set) var pecks = 0
    var out: Bool { age != nil }
    /// Cross for nine seconds, then satisfied.
    var hunting: Bool { !friendly && (age.map { $0 > 0.9 && $0 < 10 } ?? false) }
    /// A sweet one that follows him about instead.
    private(set) var friendly = false
    var onPeck: () -> Void = {}, onDone: (CGPoint) -> Void = { _ in }

    func hatch(at p: CGPoint, friendly f: Bool = false) { friendly = f; pos = p; age = 0; rest = 0; vy = 420; pecks = 0; Sound.shared.play(f ? .chirp : .cluck) }
    func update(_ dt: Double, prey: CGPoint?) {
        guard let a = age else { return }
        age = a + dt; rest -= dt
        let f = (NSScreen.screens.first { $0.frame.insetBy(dx: -2, dy: -80).contains(pos) } ?? NSScreen.main)?.visibleFrame ?? .zero
        vy -= 1500 * dt; pos.y += vy * dt; if pos.y < f.minY + 20 { pos.y = f.minY + 20; vy = 0 }
        var pecking = false
        if hunting {
            let goal = prey ?? CGPoint(x: pos.x + (left ? -200 : 200), y: pos.y), d = goal.x - pos.x
            if abs(d) > 6 { left = d < 0 }
            if rest <= 0 { pos.x = max(f.minX + 20, min(f.maxX - 20, pos.x + (left ? -1 : 1) * min(abs(d), 340 * dt))); run += dt * 24 } else { pecking = rest > 0.35 }
            if prey == nil, pos.x <= f.minX + 22 || pos.x >= f.maxX - 22 { left.toggle() }
            if rest <= 0, let p = prey, abs(p.x - pos.x) < 30, abs(p.y + 20 - pos.y) < 46 { rest = 0.65; pecks += 1; Sound.shared.play(.cluck); onPeck() }
        }
        if friendly, a > 0.9, a < 16, let p = prey { // tags along behind him
            let spot = p.x + (p.x > pos.x ? -46 : 46), d = spot - pos.x
            if abs(d) > 8 { left = d < 0; pos.x += (d < 0 ? -1 : 1) * min(abs(d), 190 * dt); run += dt * 18 } else { left = p.x < pos.x }
            if Int(a / 2.6) != Int((a - dt) / 2.6) { Sound.shared.play(.chirp); vy = 160 }
        }
        let stay = friendly ? 16.0 : 10
        if a > stay, a - dt <= stay { vy = 380; Sound.shared.play(friendly ? .chirp : .cluck) }
        if a > stay + 2 { age = nil; sprite.hide(); onDone(pos); return }
        sprite.draw(JokeArt.chicken(run, left: left, angry: hunting || a <= 0.9, peck: pecking), at: pos)
    }
}
