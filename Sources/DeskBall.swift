import AppKit

/// A ball loose on the desktop. Throw it, and Glim will chase it down.
/// Now and then it turns out to be something else.
@MainActor final class DeskBall {
    enum News { case boom(CGPoint, Bool), dud(CGPoint), hatched(CGPoint), gone }
    private(set) var pos = CGPoint.zero, vel = CGVector.zero, kind = BallKind.ball
    /// How far the joke has got: 0 is an innocent ball, and later numbers depend on the kind.
    private(set) var phase = 0, kicks = 0, fuse: Double?
    var out: Bool { panel.isVisible }
    var bomb: Bool { kind == .bomb }
    var tell: (News) -> Void = { _ in }
    var bombChance = 1
    /// Where Glim is, if he's in a fit state to be run away from.
    var threat: CGPoint?
    /// This one has a surprise in it: a dud bomb, a friendly chick, spicy jelly and so on.
    var twist = false
    /// Where it's stuck to him, while it is.
    var anchor: CGPoint?
    /// The next ball is only a ball, for fetch.
    var plain = false
    /// Where he's holding it while he brings it back.
    var carried: CGPoint?
    /// Goes up by one with every proper throw.
    private(set) var throwsSeen = 0
    var inHand: Bool { held }
    let effect = Effect()
    private let lights = Effect()
    private let panel: NSPanel, view: BallView, r = 17.0
    private var last: PixelCanvas?, spin = 0.0, held = false, trail: [(CGPoint, Double)] = [], clock = 0.0
    private static let burn = 11.0
    private static func centred(_ b: PixelCanvas) -> PixelCanvas { let c = PixelCanvas(40, 40); c.blit(b, 9, 9); return c }
    private var waited = 0.0, tick = 0.0, age = 0.0, heading = 0.0, flat = 0.0, flatV = 0.0, hopped = 0.0
    private struct Mini { var pos: CGPoint, vel: CGVector, spin = 0.0, hue: Int }
    private var minis: [Mini] = [], sprites: [Sprite] = []
    var crowd: Int { minis.count + 1 }

    init() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 80, height: 80), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.level = .floating; panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; panel.isReleasedWhenClosed = false
        view = BallView(frame: NSRect(x: 0, y: 0, width: 80, height: 80)); panel.contentView = view; view.ball = self
        if DesktopPet.trace { panel.alphaValue = 0 } // test runs stay off the user's screen
    }
    func show(near p: CGPoint) {
        hide()
        pos = CGPoint(x: p.x + 60, y: p.y + 320); vel = CGVector(dx: .random(in: -260...260), dy: 200)
        if let env = ProcessInfo.processInfo.environment["GLIM_TRACE"] { kind = BallKind(rawValue: env) ?? .ball }
        else { kind = NSEvent.modifierFlags.contains(.option) ? .deal() : .roll(bomb: bombChance) }
        if plain { kind = .ball }
        twist = !plain && (DesktopPet.twisty || Double.random(in: 0...1) < (kind == .ball ? 0.06 : 0.18))
        plain = false; fuse = nil; waited = 0; tick = 0; held = false; spin = 0; kicks = 0; flat = 0; flatV = 0; hopped = 0; turn(0); panel.orderFrontRegardless()
    }
    func hide() { anchor = nil; carried = nil; panel.orderOut(nil); lights.stop(); sprites.forEach { $0.hide() }; minis = []; held = false }
    private func turn(_ p: Int) { phase = p; age = 0; tick = 0 }
    private func vanish(puff: Bool = true) { if puff { effect.puff(at: pos); Sound.shared.play(.pop) }; hide(); tell(.gone) }

    private func ground() -> CGRect { (NSScreen.screens.first { $0.frame.minX <= pos.x && pos.x <= $0.frame.maxX && $0.frame.insetBy(dx: 0, dy: -40).contains(pos) } ?? NSScreen.main)?.visibleFrame ?? .zero }

    func update(_ dt: Double) {
        effect.update(dt); lights.update(dt)
        guard out else { return }
        clock += dt; age += dt; tick += dt; waited += dt
        flatV += (-flat * 260 - flatV * 9) * dt; flat = max(-0.5, min(0.9, flat + flatV * dt))
        let f = ground()
        if let c = carried { pos = c; vel = .zero } else if !held { if !lead(dt, f) { fall(dt, f) } }
        guard out else { return }
        if bomb, smoulder(dt) { return }
        let c = picture(); if !c.same(as: last) { last = c; view.layer?.contents = c.image() }
        let o = CGPoint(x: (pos.x - 40).rounded(), y: (pos.y - 40).rounded()); if panel.frame.origin != o { panel.setFrameOrigin(o) }
        let m = NSEvent.mouseLocation; if !held { panel.ignoresMouseEvents = hypot(m.x - pos.x, m.y - pos.y) > r + 4 }
    }
    private func picture() -> PixelCanvas {
        switch kind {
        case .ball: Self.centred(LifeArt.ball(spin))
        case .bomb: BombArt.bomb(spin, left: (fuse ?? Self.burn) / Self.burn, lit: fuse != nil, hot: fuse != nil && tick < 0.07, t: clock)
        case .whoopee: JokeArt.whoopee(phase == 1 ? heading : spin, size: phase == 1 ? max(0, 1 - age / 4.4) : 1, limp: phase == 2, blowing: phase == 1, t: clock)
        case .bowling: JokeArt.bowling(spin, broken: phase == 1 ? min(1, age * 2) : 0)
        case .egg: JokeArt.egg(spin, cracks: min(3, kicks), shake: phase == 1 ? sin(age * 50) * 1.4 : 0)
        case .jelly: JokeArt.jelly(flat: flat, bites: max(0, kicks - 1))
        case .runner: JokeArt.runner(spin, legs: phase > 0, run: clock * (phase == 1 ? 26 : 6), tired: phase == 2, glad: phase == 3, left: vel.dx < 0)
        case .many: minis.isEmpty && phase == 0 ? Self.centred(LifeArt.ball(spin)) : JokeArt.mini(spin, 0)
        case .disco: JokeArt.disco(clock, on: phase == 1)
        case .magnet: JokeArt.magnet(phase == 1 ? 0 : spin)
        case .paint: JokeArt.paint(spin)
        case .shrink: JokeArt.shrink(spin + clock)
        case .ice: JokeArt.ice(spin)
        case .gum: JokeArt.gum(spin, stretch: phase == 1 ? 0.3 + sin(clock * 9) * 0.2 : 0)
        }
    }

    /// Ordinary falling and bouncing, with each kind's own weight and spring.
    private func fall(_ dt: Double, _ f: CGRect) {
        let (g, spring, roll): (Double, Double, Double) = switch kind { case .bowling: (2800, 0.14, 0.12); case .whoopee: (420, 0.6, 0.35); case .jelly: (1500, 0.5, 0.02); default: (1500, 0.68, 0.35) }
        vel.dy -= g * dt; pos.x += vel.dx * dt; pos.y += vel.dy * dt
        let lo = NSScreen.screens.map(\.frame.minX).min()! + r, hi = NSScreen.screens.map(\.frame.maxX).max()! - r
        if pos.x < lo { pos.x = lo; vel.dx = abs(vel.dx) * 0.75 }; if pos.x > hi { pos.x = hi; vel.dx = -abs(vel.dx) * 0.75 }
        if pos.y < f.minY + r {
            pos.y = f.minY + r
            if vel.dy < -160 { Sound.shared.play(kind == .bowling ? .thud : kind == .jelly ? .squelch : .tap); flatV += min(16, -vel.dy / 45) }
            vel.dy = vel.dy < -90 ? -vel.dy * spring : 0; vel.dx *= vel.dy == 0 ? pow(roll, dt) : 0.94
        }
        spin += kind == .jelly ? 0 : vel.dx * dt / r
        if let left = fuse, left < 1.3 { vel.dx *= pow(0.01, dt) } // comes to rest, right next to him
        jostle(dt)
    }

    /// Anything that moves under its own steam. True while it's in charge of where it goes.
    private func lead(_ dt: Double, _ f: CGRect) -> Bool {
        switch (kind, phase) {
        case (.whoopee, 1): // round and round, rudely
            heading += (sin(clock * 5.3) * 5 + .random(in: -14...14)) * dt
            let v = 640 * (1 - age / 8); pos.x += sin(heading) * v * dt; pos.y += cos(heading) * v * dt // the knot faces backwards
            if pos.x < f.minX + r || pos.x > f.maxX - r { pos.x = max(f.minX + r, min(f.maxX - r, pos.x)); heading = -heading }
            if pos.y < f.minY + r || pos.y > f.maxY - r { pos.y = max(f.minY + r, min(f.maxY - r, pos.y)); heading = .pi - heading }
            if tick > 0.34 { tick = 0; Sound.shared.play(.parp(Int.random(in: 0...3))) }
            if age > 4.2 { turn(2); vel = .zero; Sound.shared.play(.parp(4)) }
            return true
        case (.whoopee, 2): vel.dx = sin(clock * 5) * 50; if age > 5 { vanish() }; return false
        case (.bowling, 1): vel = .zero; if age > 2.6 { vanish() }; return true
        case (.egg, 1): if age > 0.9 { let p = pos; effect.puff(at: p); hide(); Sound.shared.play(.crack); tell(.hatched(p)) }; return false
        case (.jelly, _) where kicks >= 4: hide(); tell(.gone); return true
        case (.runner, 1): // it would rather not
            let g = f.minY + r, down = pos.y <= g + 1 && vel.dy <= 0
            if down {
                pos.y = g; vel.dy = 0
                let away = threat.map { $0.x < pos.x ? 1.0 : -1 } ?? (vel.dx < 0 ? -1 : 1), room = away > 0 ? f.maxX - 40 - pos.x : pos.x - f.minX - 40
                if room < 8 || (threat.map { abs($0.x - pos.x) < 44 } ?? false) && clock > hopped { hopped = clock + 1; vel = CGVector(dx: -away * 430, dy: 800); Sound.shared.play(.eek) } else { vel.dx = away * 235 }
            } else { vel.dy -= 1500 * dt }
            pos.x = max(f.minX + 30, min(f.maxX - 30, pos.x + vel.dx * dt)); pos.y = max(g, pos.y + vel.dy * dt)
            if age > 9, down { turn(2); vel = CGVector(dx: vel.dx < 0 ? -0.01 : 0.01, dy: 0) }
            return true
        case (.runner, 2): if age > 9 { vanish() }; return true
        case (.runner, 3): pos.y = f.minY + r + abs(sin(age * 9)) * 16; if age > 3 { vanish() }; return true
        case (.many, 1): // too many. They go one at a time.
            if age > 2.2, tick > 0.11 { tick = 0; if minis.isEmpty { vanish() } else { let m = minis.removeLast(); sprites[minis.count].hide(); effect.puff(at: m.pos); Sound.shared.play(.pop) } }
            return false
        case (.magnet, 1), (.gum, 1): if let a = anchor { pos = a; vel = .zero }; return true
        case (.gum, 2): if age > 0.25, pos.y <= f.minY + r + 1 || pos.x <= f.minX + r + 1 || pos.x >= f.maxX - r - 1 || pos.y >= f.maxY - r - 1 { vanish() }; return false
        case (.magnet, 2): if age > 3 { vanish() }; return false
        case (.disco, 1):
            let to = min(f.maxY - 60, f.minY + 270); pos.y += (to - pos.y) * min(1, dt * 2.4); pos.x = max(f.minX + 150, min(f.maxX - 150, pos.x))
            if age > 1, tick > 1.95, age < 8 { tick = 0; Sound.shared.play(.funk) }
            if age > 9.4 { vanish() }
            return true
        default: return false
        }
    }
    private func jostle(_ dt: Double) {
        for i in minis.indices {
            var m = minis[i]; let f = (NSScreen.screens.first { $0.frame.minX <= m.pos.x && m.pos.x <= $0.frame.maxX } ?? NSScreen.main)?.visibleFrame ?? .zero
            m.vel.dy -= 1500 * dt; m.pos.x += m.vel.dx * dt; m.pos.y += m.vel.dy * dt; m.spin += m.vel.dx * dt / 13
            if m.pos.x < f.minX + 13 { m.pos.x = f.minX + 13; m.vel.dx = abs(m.vel.dx) * 0.8 }; if m.pos.x > f.maxX - 13 { m.pos.x = f.maxX - 13; m.vel.dx = -abs(m.vel.dx) * 0.8 }
            if m.pos.y < f.minY + 13 { m.pos.y = f.minY + 13; m.vel.dy = m.vel.dy < -90 ? -m.vel.dy * 0.74 : 0; m.vel.dx *= m.vel.dy == 0 ? pow(0.4, dt) : 0.96 }
            minis[i] = m; sprites[i].draw(JokeArt.mini(m.spin, m.hue), at: m.pos)
        }
    }

    /// Glim gives it a whack. Some balls take that personally.
    func kick(_ dir: Double) {
        guard !held else { return }
        vel = switch kind {
        case .bomb: CGVector(dx: dir * .random(in: 150...340), dy: .random(in: 420...680))
        case .bowling: CGVector(dx: dir * 34, dy: 0)
        case .jelly: kicks == 0 ? CGVector(dx: dir * 260, dy: 560) : CGVector(dx: dir * 14, dy: 0)
        case .egg: CGVector(dx: dir * .random(in: 160...320), dy: .random(in: 320...560))
        default: CGVector(dx: dir * .random(in: 260...620), dy: .random(in: 420...860))
        }
        if kind == .jelly { flatV += 12; Sound.shared.play(.squelch) }
        stir(dir)
    }
    /// A kick from him or a throw from you moves the joke along.
    private func stir(_ dir: Double, thrown: Bool = false) {
        guard phase == 0 else { return }
        switch kind {
        case .bomb: light()
        case .whoopee: turn(1); heading = dir * 0.7; Sound.shared.play(.parp(0))
        case .egg: kicks += 1; Sound.shared.play(.crack); if kicks >= 3 { turn(1); vel = CGVector(dx: 0, dy: 200) }
        case .runner: turn(1); vel = CGVector(dx: dir * 235, dy: 500); hopped = clock + 1; Sound.shared.play(.eek)
        case .disco: turn(1); lights.go(at: CGPoint(x: max(ground().minX + 150, min(ground().maxX - 150, pos.x)), y: min(ground().maxY - 60, ground().minY + 270)), 9.4, cy: 40) { JokeArt.lights($0, 9.4) }
        case .many:
            let all = [(pos, vel)] + minis.map { ($0.pos, $0.vel) }
            for (p, _) in all where minis.count < 15 {
                if sprites.count <= minis.count { sprites.append(Sprite()) }
                minis.append(Mini(pos: p, vel: CGVector(dx: .random(in: -520...520), dy: .random(in: 420...900)), hue: minis.count + 1))
            }
            Sound.shared.play(.pop); if minis.count >= 15 { turn(1) }
        case .bowling, .jelly: if !thrown { kicks += 1 }
        case .magnet, .paint, .shrink, .ice, .gum: break // these only work on him
        case .ball: break
        }
    }
    /// Sent flying, for trick shots.
    func blast(_ v: CGVector) { held = false; vel = v }
    /// He lets go of it, with a little toss.
    func drop(_ v: CGVector) { carried = nil; vel = v }
    /// Thrown, by you or a test run.
    func pitch(_ v: CGVector) { carried = nil; vel = v; throwsSeen += 1 }
    /// Gone in a puff, for the balls that do their joke to him and leave.
    func burst() { vanish() }
    /// Sticks to him. He'll keep `anchor` up to date.
    func stick() { turn(1); held = false; Sound.shared.play(kind == .gum ? .squelch : .tick) }
    /// Comes off him, with a fling.
    func unstick(_ v: CGVector) { anchor = nil; turn(2); vel = v }
    /// The end of the bowling ball.
    func smash() { turn(1); Sound.shared.play(.crack) }
    /// The runner gives in.
    func hugged() { turn(3) }
    /// Whether there's any point running after it.
    var catchable: Bool {
        guard out, !held else { return false }
        switch (kind, phase) { case (.ball, _), (.bomb, _), (_, 0), (.runner, 1), (.runner, 2): return true; default: return false }
    }
    private func light() { if bomb, fuse == nil { fuse = Self.burn; tick = 0 } }
    /// Burns the fuse down, ticking faster and faster. True once it has gone off.
    private func smoulder(_ dt: Double) -> Bool {
        if waited > 14 { light() }
        guard let was = fuse else { return false }
        let left = was - dt; fuse = left
        if tick > (left > 3 ? 0.9 : left > 1 ? 0.35 : 0.14) { tick = 0; Sound.shared.play(.tick) }
        guard left <= 0 else { return false }
        let p = pos, low = pos.y < ground().minY + r + 12
        if twist { fuse = nil; kind = .ball; hide(); Sound.shared.play(.pop); effect.puff(at: p); tell(.dud(p)); return true } // a dud
        fuse = nil; kind = .ball; hide(); Sound.shared.play(.boom); effect.boom(at: p, grounded: low); tell(.boom(p, low)); return true
    }

    func grab() { guard kind == .ball || kind == .bomb || phase == 0 else { return }; held = true; carried = nil; trail = [] }
    func carry() { guard held else { return }; pos = NSEvent.mouseLocation; trail.append((pos, clock)); trail.removeAll { clock - $0.1 > 0.12 } }
    func release() {
        guard held else { return }
        held = false; vel = .zero
        if let a = trail.first, let b = trail.last, b.1 - a.1 > 0.02 { let k = 1 / (b.1 - a.1); vel = CGVector(dx: max(-2000, min(2000, (b.0.x - a.0.x) * k)), dy: max(-1200, min(1900, (b.0.y - a.0.y) * k))) }
        if hypot(vel.dx, vel.dy) > 150 { throwsSeen += 1 }
        if bomb || hypot(vel.dx, vel.dy) > 250 { stir(vel.dx < 0 ? -1 : 1, thrown: true) }
    }
}
final class BallView: NSView {
    weak var ball: DeskBall?
    override init(frame: NSRect) { super.init(frame: frame); wantsLayer = true; layer?.magnificationFilter = .nearest; layer?.actions = ["contents": NSNull()]; setAccessibilityElement(true); setAccessibilityLabel("Glim's ball") }
    required init?(coder: NSCoder) { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) { ball?.grab() }
    override func mouseDragged(with e: NSEvent) { ball?.carry() }
    override func mouseUp(with e: NSEvent) { ball?.release() }
}
